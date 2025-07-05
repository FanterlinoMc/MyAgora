import 'dart:async';
import 'dart:io';

import 'package:clowdstores/Widgets/text-styles.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';

class MediaUploader extends StatefulWidget {
  final dynamic updateUpload;
  final String storageFolder;
  final Function(String downloadUrl) onUploadSuccess;
  final double? maxFileSizeMB;
  final List<String> allowedExtensions;

  const MediaUploader({
    super.key,
    required this.storageFolder,
    required this.onUploadSuccess,
    this.maxFileSizeMB = 5.0,
    this.allowedExtensions = const ['jpg', 'jpeg', 'png'],
    this.updateUpload,
  });

  @override
  State<MediaUploader> createState() => _MediaUploaderState();
}

class _MediaUploaderState extends State<MediaUploader> {
  double _progress = 0.0;
  bool _isUploading = false;
  String? _errorMessage;
  StreamSubscription? _uploadSubscription;

  @override
  void dispose() {
    _uploadSubscription?.cancel();
    super.dispose();
  }

  Future<void> _pickAndUploadFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: widget.allowedExtensions,
      );

      if (result == null) return;

      // Check file size
      final fileSize = result.files.first.size / (1024 * 1024); // Convert to MB
      if (fileSize > widget.maxFileSizeMB!) {
        _showError('File size must be less than ${widget.maxFileSizeMB}MB');
        return;
      }

      setState(() {
        _isUploading = true;
        _errorMessage = null;
      });

      final file = result.files.first;
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';

      if (kIsWeb) {
        await _uploadWebFile(file.bytes!, fileName);
      } else {
        await _uploadMobileFile(file.path!, fileName);
      }
    } catch (e) {
      _showError('Error uploading file: $e');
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
              _progress = 0;
            });
            // Show success feedback
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Upload successful!')),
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
            SnackBar(content: Text('Upload failed: $error')),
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
      _progress = 0;
    });
    // Show error feedback
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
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
        LinearProgressIndicator(
          value: _progress / 100,
          backgroundColor: Colors.grey[200],
          valueColor: AlwaysStoppedAnimation<Color>(
            _progress == 100 ? Colors.green : Colors.blue,
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _isUploading ? null : _pickAndUploadFile,
          style: ElevatedButton.styleFrom(
            backgroundColor: _progress == 100 ? Colors.green : primaryColor,
          ),
          child: Text(
            _progress == 100 ? 'Done' : 'Upload Media',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
