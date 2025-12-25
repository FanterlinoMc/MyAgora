import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

final qrCodeServiceProvider = Provider((ref) => QRCodeService());

class QRCodeService {
  /// Generate QR image bytes for given data.
  Future<Uint8List> generateQrPngBytes(String data, {int size = 400}) async {
    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      gapless: true,
      color: Colors.black,
      emptyColor: Colors.white,
    );
    final picData = await painter.toImageData(size.toDouble());
    if (picData == null) throw Exception('Failed to render QR image');
    return picData.buffer.asUint8List();
  }

  /// Save image bytes to temporary file and share using platform share sheet.
  Future<void> shareQr(String data, {String? subject}) async {
    final bytes = await generateQrPngBytes(data, size: 800);
    final tmp = await getTemporaryDirectory();
    final file =
        File('${tmp.path}/qr_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(file.path)],
        text: data, subject: subject ?? '');
  }

  /// Save QR code image to device storage.
  /// For web: triggers browser download
  /// For mobile: saves to Downloads/Pictures directory
  Future<String> saveQrCodeToDevice(
    Uint8List qrBytes,
    String fileName,
  ) async {
    if (kIsWeb) {
      // For web, trigger download using blob URL
      return _saveQrCodeWeb(qrBytes, fileName);
    } else {
      // For mobile, save to public directory
      return await _saveQrCodeMobile(qrBytes, fileName);
    }
  }

  Future<String> _saveQrCodeWeb(Uint8List bytes, String fileName) async {
    // For web, create a blob URL and trigger download
    try {
      // Create a temporary file
      final tmp = await getTemporaryDirectory();
      final file = File('${tmp.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);
      
      // Use share_plus which will trigger browser download on web
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: 'QR Code: $fileName',
      );
      
      return file.path;
    } catch (e) {
      // If share fails, try alternative approach
      try {
        // Alternative: use html package for direct download (if available)
        // For now, just throw the original error
        throw Exception('Failed to save QR code on web: $e');
      } catch (e2) {
        throw Exception('Failed to save QR code on web: $e');
      }
    }
  }

  Future<String> _saveQrCodeMobile(Uint8List bytes, String fileName) async {
    try {
      Directory? directory;
      
      // Try to get external storage directory (Downloads or Pictures)
      if (Platform.isAndroid) {
        // For Android, try to get external storage
        try {
          directory = Directory('/storage/emulated/0/Download');
          if (!await directory.exists()) {
            // Fallback to app documents directory
            directory = await getApplicationDocumentsDirectory();
          }
        } catch (e) {
          // Fallback to app documents directory
          directory = await getApplicationDocumentsDirectory();
        }
      } else if (Platform.isIOS) {
        // For iOS, use app documents directory
        directory = await getApplicationDocumentsDirectory();
      } else {
        // For other platforms, use documents directory
        directory = await getApplicationDocumentsDirectory();
      }

      // Ensure directory exists
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      // Create file path
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      
      // Write bytes to file
      await file.writeAsBytes(bytes, flush: true);

      // Also try to save to gallery using share_plus
      // This will give user option to save to gallery
      try {
        await Share.shareXFiles(
          [XFile(file.path)],
          text: 'QR Code saved',
        );
      } catch (e) {
        // If share fails, at least the file is saved
        // Continue without throwing
      }

      return filePath;
    } catch (e) {
      throw Exception('Failed to save QR code: $e');
    }
  }
}
