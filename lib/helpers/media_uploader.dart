import 'dart:async';
import 'dart:io';

import 'package:clowdstores/Widgets/text-styles.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:video_compress/video_compress.dart';

class MediaUploader extends StatefulWidget {
  final dynamic updateUpload;
  final String storageFolder;
  final Function(String downloadUrl) onUploadSuccess;
  final double? maxFileSizeMB;
  final List<String> allowedExtensions;
  final bool enableVideoUpload;

  const MediaUploader({
    super.key,
    required this.storageFolder,
    required this.onUploadSuccess,
    this.maxFileSizeMB = 5.0,
    this.allowedExtensions = const ['jpg', 'jpeg', 'png'],
    this.updateUpload,
    this.enableVideoUpload = true,
  });

  @override
  State<MediaUploader> createState() => _MediaUploaderState();
}

class _MediaUploaderState extends State<MediaUploader> {
  double _progress = 0.0;
  bool _isUploading = false;
  bool _isCompressing = false;
  String? _errorMessage;
  StreamSubscription? _uploadSubscription;
  StreamSubscription? _compressionSubscription;
  String _currentOperation = '';

  @override
  void dispose() {
    _uploadSubscription?.cancel();
    _compressionSubscription?.cancel();
    super.dispose();
  }

  Future<void> _pickAndUploadFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: widget.enableVideoUpload
            ? [...widget.allowedExtensions, 'mp4', 'mov', 'avi', 'mkv']
            : widget.allowedExtensions,
      );

      if (result == null) return;

      final file = result.files.first;
      final fileExtension = file.extension?.toLowerCase() ?? '';
      final isVideo = ['mp4', 'mov', 'avi', 'mkv'].contains(fileExtension);

      // Check file size
      final fileSize = file.size / (1024 * 1024); // Convert to MB
      if (fileSize > widget.maxFileSizeMB!) {
        _showError('File size must be less than ${widget.maxFileSizeMB}MB');
        return;
      }

      setState(() {
        _isUploading = true;
        _errorMessage = null;
        _currentOperation = isVideo ? 'Compressing video...' : 'Uploading...';
      });

      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';

      if (isVideo) {
        await _handleVideoUpload(file, fileName);
      } else {
        if (kIsWeb) {
          await _uploadWebFile(file.bytes!, fileName);
        } else {
          await _uploadMobileFile(file.path!, fileName);
        }
      }
    } catch (e) {
      _showError('Error uploading file: $e');
    }
  }

  Future<void> _handleVideoUpload(PlatformFile file, String fileName) async {
    try {
      if (kIsWeb) {
        // For web, compress video using browser APIs
        await _compressAndUploadWebVideo(file.bytes!, fileName);
      } else {
        // For mobile, use video_compress package
        await _compressAndUploadMobileVideo(file.path!, fileName);
      }
    } catch (e) {
      _showError('Error processing video: $e');
    }
  }

  Future<void> _compressAndUploadWebVideo(
      Uint8List videoBytes, String fileName) async {
    try {
      // For web, we'll use a simple approach without compression
      // In a production app, you might want to use a web-based video compression library
      setState(() {
        _currentOperation = 'Uploading video...';
      });

      final task = FirebaseStorage.instance
          .ref()
          .child('${widget.storageFolder}/$fileName')
          .putData(videoBytes);

      _listenToUploadTask(task);
    } catch (e) {
      _showError('Error uploading video: $e');
    }
  }

  Future<void> _compressAndUploadMobileVideo(
      String videoPath, String fileName) async {
    try {
      // Request storage permission
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        _showError('Storage permission is required to compress video');
        return;
      }

      setState(() {
        _isCompressing = true;
        _currentOperation = 'Compressing video...';
      });

      // Compress video to HD quality
      final MediaInfo? mediaInfo = await VideoCompress.compressVideo(
        videoPath,
        quality: VideoQuality.HighestQuality,
        deleteOrigin: false,
        includeAudio: true,
      );

      if (mediaInfo == null) {
        _showError('Failed to compress video');
        return;
      }

      setState(() {
        _isCompressing = false;
        _currentOperation = 'Uploading compressed video...';
      });

      // Upload compressed video
      final compressedFile = File(mediaInfo.file?.path ?? '');
      if (!await compressedFile.exists()) {
        _showError('Compressed video file not found');
        return;
      }

      final task = FirebaseStorage.instance
          .ref()
          .child('${widget.storageFolder}/$fileName')
          .putFile(compressedFile);

      _listenToUploadTask(task);

      // Clean up compressed file after upload
      await VideoCompress.deleteAllCache();
    } catch (e) {
      _showError('Error compressing video: $e');
    }
  }

  Future<void> _uploadWebFile(Uint8List fileBytes, String fileName) async {
    final task = FirebaseStorage.instance
        .ref()
        .child('${widget.storageFolder}/$fileName')
        .putData(fileBytes);

    _listenToUploadTask(task);
  }

  Future<void> _uploadMobileFile(String filePath, String fileName) async {
    final croppedFile = await _cropImage(filePath);
    if (croppedFile == null) {
      _showError('Image cropping cancelled');
      return;
    }

    final task = FirebaseStorage.instance
        .ref()
        .child('${widget.storageFolder}/$fileName')
        .putFile(File(croppedFile.path));

    _listenToUploadTask(task);
  }

  void _listenToUploadTask(UploadTask task) {
    _uploadSubscription = task.snapshotEvents.listen(
      (snapshot) {
        final progress =
            (snapshot.bytesTransferred / snapshot.totalBytes) * 100;
        setState(() => _progress = progress);

        if (snapshot.state == TaskState.success) {
          snapshot.ref.getDownloadURL().then((url) {
            widget.onUploadSuccess(url);
            setState(() {
              _isUploading = false;
              _isCompressing = false;
              _progress = 0;
              _currentOperation = '';
            });
            // Show success feedback
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Upload successful!'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          });
        }
      },
      onError: (error) {
        _showError('Upload failed: $error');
        // Show error feedback
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Upload failed: $error'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      cancelOnError: true,
    );
  }

  Future<CroppedFile?> _cropImage(String sourcePath) async {
    return await ImageCropper().cropImage(
      sourcePath: sourcePath,
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: 80,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Image',
          toolbarColor: primaryColor,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.original,
          lockAspectRatio: false,
        ),
      ],
    );
  }

  void _showError(String message) {
    setState(() {
      _errorMessage = message;
      _isUploading = false;
      _isCompressing = false;
      _progress = 0;
      _currentOperation = '';
    });
    // Show error feedback
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        if (_currentOperation.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              _currentOperation,
              style: const TextStyle(
                color: Colors.blue,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        if (_isCompressing)
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Text('Compressing video...'),
              ],
            ),
          ),
        LinearProgressIndicator(
          value: _progress / 100,
          backgroundColor: Colors.grey[200],
          valueColor: AlwaysStoppedAnimation<Color>(
            _progress == 100 ? Colors.green : Colors.blue,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isUploading ? null : _pickAndUploadFile,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _progress == 100 ? Colors.green : primaryColor,
                ),
                icon: const Icon(Icons.upload, color: Colors.white),
                label: Text(
                  _progress == 100 ? 'Done' : 'Upload Media',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
            if (widget.enableVideoUpload) ...[
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isUploading ? null : _pickAndUploadVideo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _progress == 100 ? Colors.green : Colors.orange,
                  ),
                  icon: const Icon(Icons.videocam, color: Colors.white),
                  label: Text(
                    _progress == 100 ? 'Done' : 'Upload Video',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Future<void> _pickAndUploadVideo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.video,
        //  allowedExtensions: ['mp4', 'mov', 'avi', 'mkv'],
      );

      if (result == null) return;

      final file = result.files.first;
      final fileSize = file.size / (1024 * 1024); // Convert to MB

      // Allow larger files for videos (up to 100MB)
      if (fileSize > 100) {
        _showError('Video file size must be less than 100MB');
        return;
      }

      setState(() {
        _isUploading = true;
        _errorMessage = null;
        _currentOperation = 'Processing video...';
      });

      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';

      if (kIsWeb) {
        await _compressAndUploadWebVideo(file.bytes!, fileName);
      } else {
        await _compressAndUploadMobileVideo(file.path!, fileName);
      }
    } catch (e) {
      _showError('Error uploading video: $e');
    }
  }
}
