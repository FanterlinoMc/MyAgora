import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:myagoraz/Widgets/text_styles.dart';
import 'package:cache_manager/cache_manager.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_compress/video_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import '../l10n/app_localizations.dart';
import '../services/supabase/supabase_client.dart';
import 'app_logger.dart';
import 'image_resize.dart';

class MediaUploader extends StatefulWidget {
  final dynamic updateUpload;
  final String storageFolder;
  final Function(String downloadUrl) onUploadSuccess;
  final Function(String localPath, String fileName, bool isVideo)
      onMediaSelected;
  final double? maxFileSizeMB;
  final List<String> allowedExtensions;
  final bool enableVideoUpload;

  /// Called when the reader removes the selection with this widget's own
  /// Remove button.
  ///
  /// Added for the business-setup step. Without it a host has no way to learn
  /// that a file it was told about is gone: [onMediaSelected] takes
  /// non-nullable arguments, so clearing cannot be reported through it. A form
  /// that tracks "has media" from [onMediaSelected] alone therefore goes on
  /// believing a removed file is still there and submits a cache path that has
  /// been cleared. Null at every other call site, which keeps their behaviour
  /// exactly as it was.
  final VoidCallback? onCleared;

  /// Labels for this control, so a host can localise it. Each falls back to
  /// the English literal that shipped, so a call site that passes none renders
  /// byte-identically to before.
  final String? pickLabel;
  final String? changeLabel;
  final String? selectedLabel;
  final String? removeTooltip;

  /// Longest edge, in pixels, a picked photo is scaled down to before it is
  /// cached for upload (`image_resize_rules.dart`). Smaller photos are left
  /// as they are and nothing is upscaled; videos and GIFs are never touched.
  /// The default suits store covers, product and post photos; a logo or
  /// avatar host would pass [kUploadMaxEdgeLogo].
  final int maxImageEdge;

  const MediaUploader({
    super.key,
    required this.storageFolder,
    required this.onUploadSuccess,
    required this.onMediaSelected,
    this.maxFileSizeMB = 30.0,
    this.allowedExtensions = const ['jpg', 'jpeg', 'png'],
    this.updateUpload,
    this.enableVideoUpload = false,
    this.onCleared,
    this.pickLabel,
    this.changeLabel,
    this.selectedLabel,
    this.removeTooltip,
    this.maxImageEdge = kUploadMaxEdge,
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

  // There is deliberately no cache cleanup on init, dispose or a timer. The
  // one that ran there (removed 2026-09-14) cleaned nothing: it invented ten
  // `media_<timestamp>_old` keys from the current clock and wrote each one to
  // SharedPreferences, so every run added ten new keys and none was ever
  // removed. Nothing stores media under such keys. Web picks live in
  // `MediaUploaderHelper._webMemoryCache` and mobile picks in the temp
  // directory, and both are released by `MediaUploaderHelper.clearCache`.

  AppLocalizations? get _l10n =>
      mounted ? AppLocalizations.of(context) : null;

  /// A size limit as the reader sees it: "30", not "30.0".
  static String _megabytes(double value) => value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(1);

  String _tooLarge(double maxMb) =>
      _l10n?.mediaUploaderFileTooLarge(_megabytes(maxMb)) ??
      'This file is over ${_megabytes(maxMb)} MB. Choose a smaller one.';

  Future<void> _pickAndCacheFile() async {
    try {
      // Use FilePicker on all platforms. On web we need the file bytes, so
      // request `withData: true` there.
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: widget.enableVideoUpload
            ? [...widget.allowedExtensions, 'mp4', 'mov', 'avi', 'mkv']
            : widget.allowedExtensions,
        withData: kIsWeb ? true : false,
      );

      if (result == null) return;

      final file = result.files.first;
      final fileExtension = file.extension?.toLowerCase() ?? '';
      final isVideo = ['mp4', 'mov', 'avi', 'mkv'].contains(fileExtension);

      // Check file size
      final fileSize = file.size / (1024 * 1024); // Convert to MB
      if (fileSize > widget.maxFileSizeMB!) {
        _showError(_tooLarge(widget.maxFileSizeMB!));
        return;
      }

      setState(() {
        _isProcessing = true;
        _errorMessage = null;
        _currentOperation = isVideo
            ? (_l10n?.mediaUploaderProcessingVideo ?? 'Preparing video...')
            : (_l10n?.mediaUploaderProcessingImage ?? 'Preparing image...');
      });

      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';

      if (isVideo) {
        await _handleVideoProcessing(file, fileName);
      } else {
        await _handleImageProcessing(file, fileName);
      }
    } catch (e, stackTrace) {
      AppLogger.error('MediaUploader: picking a file failed', e, stackTrace);
      _showError(_l10n?.mediaUploaderFileFailed ??
          "Couldn't open this file. Try another one.");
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
    } catch (e, stackTrace) {
      AppLogger.error('MediaUploader: video handling failed', e, stackTrace);
      _showError(_l10n?.mediaUploaderVideoFailed ??
          "Couldn't prepare this video. Try another one.");
    }
  }

  Future<void> _processWebVideo(Uint8List videoBytes, String fileName) async {
    try {
      // Check file size (no base64 encoding needed for in-memory)
      final fileSizeMB = videoBytes.length / (1024 * 1024);
      if (fileSizeMB > 100.0) {
        _showError(_tooLarge(100));
        return;
      }

      // Store in memory for web (no quota issues)
      final cacheKey = 'mem_media_$fileName';
      MediaUploaderHelper.storeWebMedia(cacheKey, videoBytes);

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

      _showSuccess(_l10n?.mediaUploaderVideoSelected ?? 'Video added.');
      // No upload here
    } catch (e, stackTrace) {
      AppLogger.error('MediaUploader: caching a web video failed', e,
          stackTrace);
      _showError(_l10n?.mediaUploaderVideoFailed ??
          "Couldn't prepare this video. Try another one.");
    }
  }

  Future<void> _processMobileVideo(String videoPath, String fileName) async {
    try {
      // No storage permission is requested here. A `Permission.storage` gate
      // used to open this method, but the manifest never declared
      // that permission and Android 13+ never grants it, so every video pick on
      // Android ended at "permission required". `file_picker` already hands us
      // a readable copy of the file, and `video_compress` writes to app
      // storage, so neither needs it. Needs a device test (2026-09-14).

      setState(() {
        _isCompressing = true;
        _currentOperation = _l10n?.arFixBCompressingVideo ?? 'Compressing video...';
      });

      // Check for web compatibility. Unreachable: this method runs only when
      // `kIsWeb` is false (see _handleVideoProcessing).
      if (kIsWeb) {
        _showError(_l10n?.mediaUploaderVideoFailed ??
            "Couldn't prepare this video. Try another one.");
        return;
      }

      // Compress video to HD quality
      final MediaInfo? mediaInfo = await VideoCompress.compressVideo(
        videoPath,
        quality: VideoQuality.HighestQuality,
        deleteOrigin: false,
        includeAudio: true,
      );

      if (mediaInfo == null) {
        _showError(_l10n?.mediaUploaderVideoFailed ??
            "Couldn't prepare this video. Try another one.");
        return;
      }

      setState(() {
        _isCompressing = false;
        _currentOperation =
            _l10n?.mediaUploaderProcessingVideo ?? 'Preparing video...';
      });

      // Cache compressed video
      final compressedFile = File(mediaInfo.file?.path ?? '');
      if (!await compressedFile.exists()) {
        _showError(_l10n?.mediaUploaderVideoFailed ??
            "Couldn't prepare this video. Try another one.");
        return;
      }

      // Store in app's cache directory
      Directory cacheDir;
      if (kIsWeb) {
        // For web, use a temporary directory approach
        cacheDir = Directory.systemTemp;
      } else {
        cacheDir = await getTemporaryDirectory();
      }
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

      _showSuccess(_l10n?.mediaUploaderVideoSelected ?? 'Video added.');
      // No upload here

      // Clean up compressed file after caching
      if (!kIsWeb) {
        await VideoCompress.deleteAllCache();
      }
    } catch (e, stackTrace) {
      AppLogger.error('MediaUploader: preparing a video failed', e, stackTrace);
      _showError(_l10n?.mediaUploaderVideoFailed ??
          "Couldn't prepare this video. Try another one.");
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
    } catch (e, stackTrace) {
      AppLogger.error('MediaUploader: image handling failed', e, stackTrace);
      _showError(_l10n?.mediaUploaderImageFailed ??
          "Couldn't prepare this image. Try another one.");
    }
  }

  Future<void> _processWebImage(Uint8List imageBytes, String fileName) async {
    try {
      // Check file size (in-memory handles larger files)
      final fileSizeMB = imageBytes.length / (1024 * 1024);
      if (fileSizeMB > 20.0) {
        _showError(_tooLarge(20));
        return;
      }

      // Scale a camera-size photo down before it is cached, so the upload
      // and every later decode of it are small. Null keeps the original.
      final resized = await _resizeForWebUpload(imageBytes, fileName);
      if (!mounted) return;
      final uploadBytes = resized?.bytes ?? imageBytes;
      // The name follows the bytes: an opaque PNG written as JPEG becomes
      // `.jpg`, because storage derives the content type from the extension.
      // Every host takes the name from `onMediaSelected`, not from the file.
      final uploadName = resized?.fileName ?? fileName;

      // Store in memory for web
      final cacheKey = 'mem_media_$uploadName';
      MediaUploaderHelper.storeWebMedia(cacheKey, uploadBytes);

      setState(() {
        _selectedMediaPath = cacheKey;
        _selectedFileName = uploadName;
        _isVideo = false;
        _isProcessing = false;
        _currentOperation = '';
        _progress = 100;
      });

      // Notify parent about selected media
      widget.onMediaSelected(cacheKey, uploadName, false);

      _showSuccess(_l10n?.mediaUploaderImageSelected ?? 'Image added.');
      // No upload here
    } catch (e, stackTrace) {
      AppLogger.error('MediaUploader: caching a web image failed', e,
          stackTrace);
      _showError(_l10n?.mediaUploaderImageFailed ??
          "Couldn't prepare this image. Try another one.");
    }
  }

  /// The browser resize, made safe: any failure or a stall past 20 seconds
  /// is logged and answers null, and the caller keeps the original bytes. A
  /// resize never costs the reader their photo.
  Future<ResizedUploadImage?> _resizeForWebUpload(
      Uint8List bytes, String fileName) async {
    try {
      final resized = await resizeImageForUpload(
        bytes,
        fileName,
        maxEdge: widget.maxImageEdge,
      ).timeout(const Duration(seconds: 20));
      if (resized != null) {
        AppLogger.debug('MediaUploader: resized $fileName from '
            '${bytes.length} B to ${resized.width}x${resized.height}, '
            '${resized.bytes.length} B (${resized.fileName})');
      }
      return resized;
    } catch (e, stackTrace) {
      AppLogger.warning(
          'MediaUploader: resizing $fileName failed; uploading the original',
          e,
          stackTrace);
      return null;
    }
  }

  Future<void> _processMobileImage(String imagePath, String fileName) async {
    try {
      // The cropper re-encodes, so the name's extension must match what it
      // writes: PNG stays PNG, anything else comes out as JPEG.
      final cropFormat = nativeCropFormat(fileName);
      final uploadName = uploadFileNameFor(fileName, cropFormat);
      final croppedFile = await _cropImage(imagePath, cropFormat);
      if (croppedFile == null) {
        _showError(_l10n?.mediaUploaderCropCancelled ??
            'Cropping cancelled. No image was added.');
        return;
      }

      setState(() {
        _currentOperation =
            _l10n?.mediaUploaderProcessingImage ?? 'Preparing image...';
      });

      // Store in app's cache directory
      Directory cacheDir;
      if (kIsWeb) {
        // For web, use a temporary directory approach
        cacheDir = Directory.systemTemp;
      } else {
        cacheDir = await getTemporaryDirectory();
      }
      final cachedPath = '${cacheDir.path}/$uploadName';
      await File(croppedFile.path).copy(cachedPath);

      setState(() {
        _selectedMediaPath = cachedPath;
        _selectedFileName = uploadName;
        _isVideo = false;
        _isProcessing = false;
        _currentOperation = '';
        _progress = 100;
      });

      // Notify parent about selected media
      widget.onMediaSelected(cachedPath, uploadName, false);

      _showSuccess(_l10n?.mediaUploaderImageSelected ?? 'Image added.');
      // No upload here
    } catch (e, stackTrace) {
      AppLogger.error('MediaUploader: preparing an image failed', e,
          stackTrace);
      _showError(_l10n?.mediaUploaderImageFailed ??
          "Couldn't prepare this image. Try another one.");
    }
  }

  /// Crops, and resizes in the same native pass: `maxWidth`/`maxHeight` reach
  /// uCrop's `withMaxResultSize` on Android (image_cropper 8.1.0,
  /// `ImageCropperDelegate.java`), which scales down only, keeps the aspect
  /// ratio, and decodes with the EXIF orientation applied. The platform codec
  /// does the work, so no Dart decode of a 12 MP photo runs.
  Future<CroppedFile?> _cropImage(
      String sourcePath, UploadImageFormat format) async {
    // Check for web compatibility. Unreachable: this method is called only
    // from _processMobileImage, which runs only when `kIsWeb` is false.
    if (kIsWeb) {
      _showError(_l10n?.mediaUploaderImageFailed ??
          "Couldn't prepare this image. Try another one.");
      return null;
    }

    return await ImageCropper().cropImage(
      sourcePath: sourcePath,
      maxWidth: widget.maxImageEdge,
      maxHeight: widget.maxImageEdge,
      // PNG output keeps transparency; it was written as JPEG before, which
      // turned transparent pixels black under a `.png` name.
      compressFormat: format == UploadImageFormat.png
          ? ImageCompressFormat.png
          : ImageCompressFormat.jpg,
      compressQuality: kUploadJpegQualityPercent,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: _l10n?.mediaUploaderCropTitle ?? 'Crop image',
          toolbarColor: primaryColor,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.original,
          lockAspectRatio: false,
        ),
      ],
    );
  }

  void _showError(String message) {
    // Every caller reaches here after an await (a picker, the cropper, a
    // compressor), and the form may have closed meanwhile: setState on an
    // unmounted State throws.
    if (!mounted) return;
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
          content: Text(
            message,
            style: TextStyle(color: Theme.of(context).colorScheme.onError),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _showSuccess(String message) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style:
                TextStyle(color: Theme.of(context).colorScheme.onSecondary),
          ),
          backgroundColor: Theme.of(context).colorScheme.secondary,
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
    widget.onCleared?.call();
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
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (_currentOperation.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              _currentOperation,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        if (_isCompressing)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(
                  AppLocalizations.of(context)?.arFixBCompressingVideo ??
                      'Compressing video...',
                ),
              ],
            ),
          ),
        if (_progress > 0)
          LinearProgressIndicator(
            value: _progress / 100,
            backgroundColor:
                Theme.of(context).colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(
              _progress == 100
                  ? Theme.of(context).colorScheme.secondary
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
        const SizedBox(height: 16),
        if (_selectedMediaPath != null) ...[
          // Show selected media preview with a more premium design
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .primaryContainer
                  .withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _isVideo ? Icons.videocam_rounded : Icons.image_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.selectedLabel ?? 'Media Selected',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _selectedFileName ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.6),
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.remove_circle_outline_rounded,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: _clearSelection,
                  tooltip: widget.removeTooltip ?? 'Remove',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        // Selection Button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isProcessing ? null : _pickAndCacheFile,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(
                color: _selectedMediaPath != null
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.outline.withOpacity(0.5),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: _selectedMediaPath != null
                  ? Theme.of(context).colorScheme.primary.withOpacity(0.05)
                  : Colors.transparent,
            ),
            icon: Icon(
              _selectedMediaPath != null
                  ? Icons.change_circle_outlined
                  : Icons.add_photo_alternate_outlined,
              size: 22,
            ),
            // Flexible, because `OutlinedButton.icon` lays its glyph and label
            // out in a plain Row: a label that runs longer than the button —
            // a two-word Arabic phrase at a raised text scale inside a 240px
            // column — overflowed it. Wrapping to a second line is the only
            // behaviour change here, and only in the case that used to break.
            label: Flexible(
              child: Text(
                _selectedMediaPath != null
                    ? (widget.changeLabel ?? 'Change Media')
                    : (widget.pickLabel ?? 'Add Product Media'),
                maxLines: 2,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Web picks held in memory, and the Supabase upload and delete calls.
class MediaUploaderHelper {
  // In-memory cache for web to handle large files and avoid localStorage limits
  static final Map<String, Uint8List> _webMemoryCache = {};

  static void storeWebMedia(String key, Uint8List data) {
    if (kIsWeb) {
      _webMemoryCache[key] = data;
    }
  }

  static String _sanitizeFileName(String fileName) {
    // Replace spaces and special characters with underscores, keeping dots, hyphens, and slashes for folders
    return fileName.replaceAll(RegExp(r'[^a-zA-Z0-9.\-_/]'), '_');
  }

  static Uint8List? getWebMedia(String key) {
    return _webMemoryCache[key];
  }

  static void removeWebMedia(String key) {
    _webMemoryCache.remove(key);
  }

  static Future<String> uploadToSupabaseStorage({
    required String localPath,
    required String fileName,
    required String bucketName,
    String? objectPath,
    bool upsert = false,
    Function(double)? onProgress,
  }) async {
    try {
      final sanitizedFileName = _sanitizeFileName(objectPath ?? fileName);
      final supabase = SupabaseClientManager().client;
      final file = File(localPath);
      onProgress?.call(5);

      if (kIsWeb) {
        Uint8List? bytes = getWebMedia(localPath);
        if (bytes == null) {
          final base64String = await ReadCache.getString(key: localPath);
          if (base64String == null) throw Exception('Cached media not found');
          bytes = base64Decode(base64String);
        }
        onProgress?.call(35);
        await supabase.storage.from(bucketName).uploadBinary(
              sanitizedFileName,
              bytes,
              fileOptions: sb.FileOptions(upsert: upsert),
            );
      } else {
        if (!await file.exists()) throw Exception('Local media file not found');
        onProgress?.call(35);
        await supabase.storage.from(bucketName).upload(
              sanitizedFileName,
              file,
              fileOptions: sb.FileOptions(upsert: upsert),
            );
      }

      onProgress?.call(100);
      final String publicUrl =
          supabase.storage.from(bucketName).getPublicUrl(sanitizedFileName);
      return publicUrl;
    } catch (e) {
      throw Exception('Supabase Upload failed: $e');
    }
  }

  static Future<void> deleteFromSupabaseStorage({
    required String bucketName,
    required String objectPath,
  }) async {
    final sanitizedPath = _sanitizeFileName(objectPath);
    final supabase = SupabaseClientManager().client;
    await supabase.storage.from(bucketName).remove([sanitizedPath]);
  }

  static Future<void> clearCache(String path) async {
    try {
      if (kIsWeb) {
        removeWebMedia(path);
        try {
          // Also clear from legacy localStorage if present
          await WriteCache.setString(key: path, value: '');
        } catch (e) {
          debugPrint('Error clearing legacy web cache: $e');
        }
      } else {
        final file = File(path);
        if (await file.exists()) {
          // Evict from ImageCache before deleting to free memory
          try {
            await FileImage(file).evict();
          } catch (e) {
            debugPrint('Error evicting image from cache: $e');
          }
          await file.delete();
        }
      }
    } catch (e) {
      debugPrint('Error clearing cache: $e');
    }
  }
}
