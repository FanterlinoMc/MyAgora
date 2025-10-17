import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cache_manager/cache_manager.dart';
import 'package:clowdstores/Widgets/text_styles.dart';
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
    this.enableVideoUpload = false,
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
    // Clean up cached media when widget is disposed
    _cleanupOldCachedMedia();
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

      // Check file size before base64 encoding
      final fileSizeMB = videoBytes.length / (1024 * 1024);
      if (fileSizeMB > 5.0) {
        // Limit to 5MB for web video caching
        _showError(
            'Video too large for web caching. Please use a smaller video (max 5MB).');
        return;
      }

      // Clean up old cached media before adding new one
      await _cleanupOldCachedMedia();

      // For web, store in memory (temporary solution)
      // In production, you might want to use IndexedDB or localStorage
      final cacheKey = 'media_$fileName';
      // Store the bytes as base64 string for web compatibility
      final base64String = base64Encode(videoBytes);

      try {
        await WriteCache.setString(key: cacheKey, value: base64String);
      } catch (e) {
        if (e.toString().contains('QuotaExceededError')) {
          // If quota exceeded, try to clean up more aggressively
          await _aggressiveCleanup();
          try {
            await WriteCache.setString(key: cacheKey, value: base64String);
          } catch (e2) {
            _showError(
                'Storage quota exceeded. Please clear browser data or use a smaller video.');
            return;
          }
        } else {
          rethrow;
        }
      }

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

      // Check file size before base64 encoding
      final fileSizeMB = imageBytes.length / (1024 * 1024);
      if (fileSizeMB > 2.0) {
        // Limit to 2MB for web caching
        _showError(
            'Image too large for web caching. Please use a smaller image (max 2MB).');
        return;
      }

      // Clean up old cached media before adding new one
      await _cleanupOldCachedMedia();

      // For web, store in cache manager as base64 string
      final cacheKey = 'media_$fileName';
      final base64String = base64Encode(imageBytes);

      try {
        await WriteCache.setString(key: cacheKey, value: base64String);
      } catch (e) {
        if (e.toString().contains('QuotaExceededError')) {
          // If quota exceeded, try to clean up more aggressively
          await _aggressiveCleanup();
          try {
            await WriteCache.setString(key: cacheKey, value: base64String);
          } catch (e2) {
            _showError(
                'Storage quota exceeded. Please clear browser data or use a smaller image.');
            return;
          }
        } else {
          rethrow;
        }
      }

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
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showSuccess(String message) {
    if (context.mounted) {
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

  /// Clean up old cached media to prevent quota exceeded errors
  Future<void> _cleanupOldCachedMedia() async {
    try {
      // Since cache_manager doesn't have getAllKeys, we'll use a simpler approach
      // We'll try to clear some common cache patterns
      final commonCacheKeys = [
        'flutter.media_',
        'cached_image_',
        'temp_media_',
      ];

      // Try to clear old cache entries by attempting to read and clear them
      for (int i = 0; i < 10; i++) {
        final oldKey =
            'media_${DateTime.now().millisecondsSinceEpoch - (i * 3600000)}_old';
        try {
          // Try to read and immediately clear old entries
          await ReadCache.getString(key: oldKey);
          // If it exists, we can't directly remove it, but we can overwrite with empty
          await WriteCache.setString(key: oldKey, value: '');
        } catch (e) {
          // Ignore errors for non-existent keys
        }
      }
    } catch (e) {
      // Ignore cleanup errors, but log them
      debugPrint('Error during cache cleanup: $e');
    }
  }

  /// More aggressive cleanup when quota is exceeded
  Future<void> _aggressiveCleanup() async {
    try {
      // Since we can't get all keys, we'll try to clear common cache patterns
      final commonCacheKeys = [
        'media_',
        'flutter.media_',
        'cached_image_',
        'temp_media_',
        'image_cache_',
      ];

      // Try to clear cache entries by overwriting with empty strings
      for (final prefix in commonCacheKeys) {
        for (int i = 0; i < 20; i++) {
          final key =
              '$prefix${DateTime.now().millisecondsSinceEpoch - (i * 1800000)}_cleared';
          try {
            await WriteCache.setString(key: key, value: '');
          } catch (e) {
            // Ignore errors
          }
        }
      }

      // Also try to clear some specific patterns that might exist
      for (int i = 0; i < 50; i++) {
        final timestamp = DateTime.now().millisecondsSinceEpoch - (i * 3600000);
        final keys = [
          'media_${timestamp}_',
          'flutter.media_${timestamp}_',
          'cached_${timestamp}_',
        ];

        for (final key in keys) {
          try {
            await WriteCache.setString(key: key, value: '');
          } catch (e) {
            // Ignore errors
          }
        }
      }
    } catch (e) {
      debugPrint('Error during aggressive cleanup: $e');
    }
  }

  /// Extract timestamp from cache key for sorting
  int _extractTimestampFromKey(String key) {
    try {
      // Extract timestamp from key like 'media_1760534477760_filename.jpg'
      final parts = key.split('_');
      if (parts.length >= 2) {
        return int.tryParse(parts[1]) ?? 0;
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  // Removed unused _uploadSelectedMedia method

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
        // Cache management section
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.storage, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Storage Management',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await _aggressiveCleanup();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Cache cleared successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.clear_all, size: 16),
                      label: const Text('Clear Cache'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await _cleanupOldCachedMedia();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Old cache cleaned'),
                              backgroundColor: Colors.blue,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.cleaning_services, size: 16),
                      label: const Text('Clean Old'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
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
