import 'dart:io';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/app_logger.dart';
import '../supabase_client.dart';

/// Service for managing file uploads and downloads to Supabase Storage
/// Handles profile pictures, product images, review photos, etc.
class SupabaseStorageService {
  final _clientManager = SupabaseClientManager();

  // Storage bucket names (must match your Supabase setup)
  static const String _profileImagesBucket = 'profile-images';
  static const String _productImagesBucket = 'product-images';
  static const String _storeImagesBucket = 'store-images';
  static const String _reviewImagesBucket = 'review-images';

  /// Upload a user's profile image (supports both File and Bytes for Web)
  Future<String> uploadProfileImage({
    required String userId,
    File? imageFile,
    Uint8List? imageBytes,
    String? extension,
  }) async {
    try {
      AppLogger.info('Uploading profile image for user: $userId');

      final baseFileName =
          '${DateTime.now().millisecondsSinceEpoch}.${extension ?? 'jpg'}';
      final fileName = _sanitizeFileName(baseFileName);
      final path = '$userId/$fileName';

      if (imageBytes != null) {
        await _clientManager.storage.from(_profileImagesBucket).uploadBinary(path, imageBytes);
      } else if (imageFile != null) {
        await _clientManager.storage.from(_profileImagesBucket).upload(path, imageFile);
      } else {
        throw Exception('Either imageFile or imageBytes must be provided');
      }

      final publicUrl = _clientManager.storage.from(_profileImagesBucket).getPublicUrl(path);
      AppLogger.info('Profile image uploaded successfully: $publicUrl');
      return publicUrl;
    } catch (e) {
      String errorMsg = 'Profile image upload failed: $e';
      if (e.toString().contains('bucket_not_found') || e.toString().contains('Bucket not found')) {
        errorMsg = 'Storage Bucket "$_profileImagesBucket" not found. Check your Supabase Dashboard.';
      }
      AppLogger.error(errorMsg);
      throw Exception(errorMsg);
    }
  }

  /// Upload a product image
  Future<String> uploadProductImage({
    required String storeId,
    required String productId,
    required File imageFile,
  }) async {
    try {
      AppLogger.info('Uploading product image for product: $productId');

      final baseFileName =
          '${DateTime.now().millisecondsSinceEpoch}_${imageFile.path.split('/').last}';
      final fileName = _sanitizeFileName(baseFileName);
      final path = '$storeId/$productId/$fileName';

      await _clientManager.storage
          .from(_productImagesBucket)
          .upload(path, imageFile);

      final publicUrl =
          _clientManager.storage.from(_productImagesBucket).getPublicUrl(path);

      AppLogger.info('Product image uploaded successfully: $publicUrl');
      return publicUrl;
    } catch (e) {
      String errorMsg = 'Product image upload failed: $e';
      if (e.toString().contains('bucket_not_found') || e.toString().contains('Bucket not found')) {
        errorMsg = 'Storage Bucket "$_productImagesBucket" not found. '
            'Please run "supabase/migrations/20260314_init_schema.sql" in your Supabase SQL Editor.';
      }
      AppLogger.error(errorMsg);
      throw Exception(errorMsg);
    }
  }

  /// Upload a store image
  Future<String> uploadStoreImage({
    required String storeId,
    required File imageFile,
  }) async {
    try {
      AppLogger.info('Uploading store image for store: $storeId');

      final baseFileName =
          '${DateTime.now().millisecondsSinceEpoch}_${imageFile.path.split('/').last}';
      final fileName = _sanitizeFileName(baseFileName);
      final path = '$storeId/$fileName';

      await _clientManager.storage.from(_storeImagesBucket).update(
          path, imageFile,
          fileOptions: const FileOptions(upsert: true));

      final publicUrl =
          _clientManager.storage.from(_storeImagesBucket).getPublicUrl(path);

      AppLogger.info('Store image uploaded successfully: $publicUrl');
      return publicUrl;
    } catch (e) {
      String errorMsg = 'Store image upload failed: $e';
      if (e.toString().contains('bucket_not_found') || e.toString().contains('Bucket not found')) {
        errorMsg = 'Storage Bucket "$_storeImagesBucket" not found. '
            'Please run "supabase/migrations/20260314_init_schema.sql" in your Supabase SQL Editor.';
      }
      AppLogger.error(errorMsg);
      throw Exception(errorMsg);
    }
  }

  /// Upload a review image
  Future<String> uploadReviewImage({
    required String reviewId,
    required File imageFile,
  }) async {
    try {
      AppLogger.info('Uploading review image for review: $reviewId');

      final baseFileName =
          '${DateTime.now().millisecondsSinceEpoch}_${imageFile.path.split('/').last}';
      final fileName = _sanitizeFileName(baseFileName);
      final path = '$reviewId/$fileName';

      await _clientManager.storage
          .from(_reviewImagesBucket)
          .upload(path, imageFile);

      final publicUrl =
          _clientManager.storage.from(_reviewImagesBucket).getPublicUrl(path);

      AppLogger.info('Review image uploaded successfully: $publicUrl');
      return publicUrl;
    } catch (e) {
      String errorMsg = 'Review image upload failed: $e';
      if (e.toString().contains('bucket_not_found') || e.toString().contains('Bucket not found')) {
        errorMsg = 'Storage Bucket "$_reviewImagesBucket" not found. '
            'Please run "supabase/migrations/20260314_init_schema.sql" in your Supabase SQL Editor.';
      }
      AppLogger.error(errorMsg);
      throw Exception(errorMsg);
    }
  }

  /// Generic upload method for any bucket
  Future<String> uploadFile({
    required String bucket,
    required String path,
    required File file,
  }) async {
    try {
      AppLogger.info('Uploading file to $bucket/$path');

      await _clientManager.storage.from(bucket).upload(path, file);

      final publicUrl = _clientManager.storage.from(bucket).getPublicUrl(path);

      AppLogger.info('File uploaded successfully: $publicUrl');
      return publicUrl;
    } catch (e) {
      String errorMsg = 'File upload failed: $e';
      if (e.toString().contains('bucket_not_found') || e.toString().contains('Bucket not found')) {
        errorMsg = 'Storage Bucket "$bucket" not found. '
            'Please run "supabase/migrations/20260314_init_schema.sql" in your Supabase SQL Editor.';
      }
      AppLogger.error(errorMsg);
      throw Exception(errorMsg);
    }
  }

  /// Download a file
  Future<Uint8List> downloadFile({
    required String bucket,
    required String path,
  }) async {
    try {
      AppLogger.info('Downloading file from $bucket/$path');

      final data = await _clientManager.storage.from(bucket).download(path);

      AppLogger.info('File downloaded successfully');
      return data;
    } catch (e) {
      AppLogger.error('File download failed: $e');
      rethrow;
    }
  }

  /// Delete a file
  Future<void> deleteFile({
    required String bucket,
    required String path,
  }) async {
    try {
      AppLogger.info('Deleting file from $bucket/$path');

      await _clientManager.storage.from(bucket).remove([path]);

      AppLogger.info('File deleted successfully');
    } catch (e) {
      AppLogger.error('File deletion failed: $e');
      rethrow;
    }
  }

  /// List all files in a bucket path
  Future<List<FileObject>> listFiles({
    required String bucket,
    required String path,
  }) async {
    try {
      AppLogger.info('Listing files in $bucket/$path');

      final files = await _clientManager.storage.from(bucket).list(path: path);

      AppLogger.info('Found ${files.length} files');
      return files;
    } catch (e) {
      AppLogger.error('List files failed: $e');
      rethrow;
    }
  }

  /// Delete all files in a path (use with caution!)
  Future<void> deleteFolder({
    required String bucket,
    required String path,
  }) async {
    try {
      AppLogger.info('Deleting folder at $bucket/$path');

      final files = await listFiles(bucket: bucket, path: path);
      if (files.isEmpty) {
        AppLogger.info('No files to delete');
        return;
      }

      final filePaths = files.map((f) => '$path/${f.name}').toList();

      await _clientManager.storage.from(bucket).remove(filePaths);

      AppLogger.info('Folder deleted successfully');
    } catch (e) {
      AppLogger.error('Folder deletion failed: $e');
      rethrow;
    }
  }

  /// Get a public signed URL (for temporary access)
  String getPublicUrl({
    required String bucket,
    required String path,
  }) {
    try {
      final url = _clientManager.storage.from(bucket).getPublicUrl(path);
      return url;
    } catch (e) {
      AppLogger.error('Get public URL failed: $e');
      rethrow;
    }
  }

  /// Create a signed URL for temporary access
  Future<String> createSignedUrl({
    required String bucket,
    required String path,
    required int expiresIn, // in seconds
  }) async {
    try {
      AppLogger.info(
          'Creating signed URL for $bucket/$path (expires in $expiresIn seconds)');

      final url = await _clientManager.storage
          .from(bucket)
          .createSignedUrl(path, expiresIn);

      AppLogger.info('Signed URL created successfully');
      return url;
    } catch (e) {
      AppLogger.error('Create signed URL failed: $e');
      rethrow;
    }
  }

  String _sanitizeFileName(String fileName) {
    return fileName.replaceAll(RegExp(r'[^a-zA-Z0-9.\-_]'), '_');
  }
}

/// Extension to add convenience methods to File
extension FileUploadExtension on File {
  /// Get MIME type from file extension
  String getMimeType() {
    final ext = path.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg' || 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'svg':
        return 'image/svg+xml';
      case 'mp4':
        return 'video/mp4';
      case 'pdf':
        return 'application/pdf';
      default:
        return 'application/octet-stream';
    }
  }

  /// Get file size in MB
  double get fileSizeInMB {
    return lengthSync() / (1024 * 1024);
  }
}
