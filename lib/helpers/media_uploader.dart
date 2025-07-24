import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cache_manager/cache_manager.dart';
import 'package:clowdstores/Widgets/text-styles.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:video_compress/video_compress.dart';

class MediaUploader extends StatefulWidget {
  final dynamic updateUpload;
  final String storageFolder;
  final Function(String downloadUrl) onUploadSuccess;
  final Function(String localPath, String fileName, bool isVideo)
      onMediaSelected;
  final double? maxFileSizeMB;
  final List<String> allowedExtensions;
  final bool enableVideoUpload;

  const MediaUploader({
    super.key,
    required this.storageFolder,
    required this.onUploadSuccess,
    required this.onMediaSelected,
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
  bool _isProcessing = false;
  bool _isCompressing = false;
  String? _errorMessage;
  String? _selectedMediaPath;
  String? _selectedFileName;
  bool _isVideo = false;
  String _currentOperation = '';

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _pickAndCacheFile() async {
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
        _isProcessing = true;
        _errorMessage = null;
        _currentOperation =
            isVideo ? 'Processing video...' : 'Processing image...';
      });

      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';

      if (isVideo) {
        await _handleVideoProcessing(file, fileName);
      } else {
        await _handleImageProcessing(file, fileName);
      }
    } catch (e) {
      _showError('Error processing file: $e');
    }
  }

  Future<void> _handleVideoProcessing(
      PlatformFile file, String fileName) async {
    try {
      if (kIsWeb) {
        await _processWebVideo(file.bytes!, fileName);
      } else {
        await _processMobileVideo(file.path!, fileName);
      }
    } catch (e) {
      _showError('Error processing video: $e');
    }
  }

  Future<void> _processWebVideo(Uint8List videoBytes, String fileName) async {
    try {
      setState(() {
        _currentOperation = 'Caching video...';
      });

      // For web, store in memory (temporary solution)
      // In production, you might want to use IndexedDB or localStorage
      final cacheKey = 'media_$fileName';
      // Store the bytes as base64 string for web compatibility
      final base64String = base64Encode(videoBytes);
      await WriteCache.setString(key: cacheKey, value: base64String);

      setState(() {
        _selectedMediaPath = cacheKey;
        _selectedFileName = fileName;
        _isVideo = true;
        _isProcessing = false;
        _currentOperation = '';
        _progress = 100;
      });

      // Notify parent about selected media
      widget.onMediaSelected(cacheKey, fileName, true);

      _showSuccess('Video cached successfully! Ready to post.');
      // No upload here
    } catch (e) {
      _showError('Error caching video: $e');
    }
  }

  Future<void> _processMobileVideo(String videoPath, String fileName) async {
    try {
      // Request storage permission
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        _showError('Storage permission is required to process video');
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
        _currentOperation = 'Caching compressed video...';
      });

      // Cache compressed video
      final compressedFile = File(mediaInfo.file?.path ?? '');
      if (!await compressedFile.exists()) {
        _showError('Compressed video file not found');
        return;
      }

      // Store in app's cache directory
      final cacheDir = await getTemporaryDirectory();
      final cachedPath = '${cacheDir.path}/$fileName';
      await compressedFile.copy(cachedPath);

      setState(() {
        _selectedMediaPath = cachedPath;
        _selectedFileName = fileName;
        _isVideo = true;
        _isProcessing = false;
        _currentOperation = '';
        _progress = 100;
      });

      // Notify parent about selected media
      widget.onMediaSelected(cachedPath, fileName, true);

      _showSuccess('Video cached successfully! Ready to post.');
      // No upload here

      // Clean up compressed file after caching
      await VideoCompress.deleteAllCache();
    } catch (e) {
      _showError('Error processing video: $e');
    }
  }

  Future<void> _handleImageProcessing(
      PlatformFile file, String fileName) async {
    try {
      if (kIsWeb) {
        await _processWebImage(file.bytes!, fileName);
      } else {
        await _processMobileImage(file.path!, fileName);
      }
    } catch (e) {
      _showError('Error processing image: $e');
    }
  }

  Future<void> _processWebImage(Uint8List imageBytes, String fileName) async {
    try {
      setState(() {
        _currentOperation = 'Caching image...';
      });

      // For web, store in cache manager as base64 string
      final cacheKey = 'media_$fileName';
      final base64String = base64Encode(imageBytes);
      await WriteCache.setString(key: cacheKey, value: base64String);

      setState(() {
        _selectedMediaPath = cacheKey;
        _selectedFileName = fileName;
        _isVideo = false;
        _isProcessing = false;
        _currentOperation = '';
        _progress = 100;
      });

      // Notify parent about selected media
      widget.onMediaSelected(cacheKey, fileName, false);

      _showSuccess('Image cached successfully! Ready to post.');
      // No upload here
    } catch (e) {
      _showError('Error caching image: $e');
    }
  }

  Future<void> _processMobileImage(String imagePath, String fileName) async {
    try {
      final croppedFile = await _cropImage(imagePath);
      if (croppedFile == null) {
        _showError('Image cropping cancelled');
        return;
      }

      setState(() {
        _currentOperation = 'Caching image...';
      });

      // Store in app's cache directory
      final cacheDir = await getTemporaryDirectory();
      final cachedPath = '${cacheDir.path}/$fileName';
      await File(croppedFile.path).copy(cachedPath);

      setState(() {
        _selectedMediaPath = cachedPath;
        _selectedFileName = fileName;
        _isVideo = false;
        _isProcessing = false;
        _currentOperation = '';
        _progress = 100;
      });

      // Notify parent about selected media
      widget.onMediaSelected(cachedPath, fileName, false);

      _showSuccess('Image cached successfully! Ready to post.');
      // No upload here
    } catch (e) {
      _showError('Error processing image: $e');
    }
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
      _isProcessing = false;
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

  void _showSuccess(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _clearSelection() {
    setState(() {
      _selectedMediaPath = null;
      _selectedFileName = null;
      _isVideo = false;
      _progress = 0;
      _errorMessage = null;
    });
  }

  Future<void> _uploadSelectedMedia() async {
    if (_selectedMediaPath == null || _selectedFileName == null) return;
    setState(() {
      _currentOperation = 'Uploading to cloud...';
      _progress = 0;
    });
    try {
      final downloadUrl = await MediaUploaderHelper.uploadToFirebaseStorage(
        localPath: _selectedMediaPath!,
        fileName: _selectedFileName!,
        storageFolder: widget.storageFolder,
        isVideo: _isVideo,
        onProgress: (progress) {
          setState(() {
            _progress = progress;
          });
        },
      );
      setState(() {
        _currentOperation = '';
        _progress = 100;
      });
      widget.onUploadSuccess(downloadUrl);
      _showSuccess('Upload successful!');
    } catch (e) {
      _showError('Upload failed: $e');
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
        if (_progress > 0)
          LinearProgressIndicator(
            value: _progress / 100,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(
              _progress == 100 ? Colors.green : Colors.blue,
            ),
          ),
        const SizedBox(height: 16),
        if (_selectedMediaPath != null) ...[
          // Show selected media preview
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.green),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      _isVideo ? Icons.videocam : Icons.image,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Media ready for posting',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.clear, color: Colors.red),
                      onPressed: _clearSelection,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _selectedFileName ?? '',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isProcessing ? null : _pickAndCacheFile,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _selectedMediaPath != null ? Colors.green : primaryColor,
                ),
                icon: Icon(
                  _selectedMediaPath != null ? Icons.check : Icons.upload,
                  color: Colors.white,
                ),
                label: Text(
                  _selectedMediaPath != null
                      ? 'Media Selected'
                      : 'Select Media',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
            if (widget.enableVideoUpload) ...[
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _pickAndCacheVideo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _selectedMediaPath != null
                        ? Colors.green
                        : Colors.orange,
                  ),
                  icon: Icon(
                    _selectedMediaPath != null ? Icons.check : Icons.videocam,
                    color: Colors.white,
                  ),
                  label: Text(
                    _selectedMediaPath != null
                        ? 'Video Selected'
                        : 'Select Video',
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

  Future<void> _pickAndCacheVideo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.video,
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
        _isProcessing = true;
        _errorMessage = null;
        _currentOperation = 'Processing video...';
      });

      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';

      if (kIsWeb) {
        await _processWebVideo(file.bytes!, fileName);
      } else {
        await _processMobileVideo(file.path!, fileName);
      }
    } catch (e) {
      _showError('Error processing video: $e');
    }
  }
}

// Extension class to handle Firebase Storage uploads
class MediaUploaderHelper {
  static Future<String> uploadToFirebaseStorage({
    required String localPath,
    required String fileName,
    required String storageFolder,
    required bool isVideo,
    Function(double)? onProgress,
  }) async {
    try {
      UploadTask task;

      if (kIsWeb) {
        // For web, read from cache as base64 string
        final base64String = await ReadCache.getString(key: localPath);
        if (base64String == null) {
          throw Exception('Cached media not found');
        }
        final bytes = base64Decode(base64String);
        task = FirebaseStorage.instance
            .ref()
            .child('$storageFolder/$fileName')
            .putData(bytes);
      } else {
        // For mobile, upload from file
        final file = File(localPath);
        if (!await file.exists()) {
          throw Exception('Local media file not found');
        }
        task = FirebaseStorage.instance
            .ref()
            .child('$storageFolder/$fileName')
            .putFile(file);
      }

      // Listen to upload progress
      task.snapshotEvents.listen(
        (snapshot) {
          final progress =
              (snapshot.bytesTransferred / snapshot.totalBytes) * 100;
          onProgress?.call(progress);
        },
        onError: (error) {
          throw Exception('Upload failed: $error');
        },
      );

      // Wait for upload to complete
      final snapshot = await task;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      return downloadUrl;
    } catch (e) {
      throw Exception('Error uploading to Firebase Storage: $e');
    }
  }
}
