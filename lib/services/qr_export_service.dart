import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class QrExportService {
  static const MethodChannel _mediaChannel = MethodChannel('com.example.spc_sosro/media_saver');

  /// Membersihkan label menjadi nama file PNG yang valid dan aman.
  static String buildFileName(String label) {
    final cleaned = label
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final base = cleaned.isEmpty ? 'SPC_Sosro' : cleaned;
    return 'QR_$base.png';
  }

  /// Menangkap widget [RepaintBoundary] dari [boundaryKey] menjadi byte PNG resolusi tinggi.
  static Future<Uint8List?> captureWidgetPng(GlobalKey boundaryKey) async {
    final renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      return null;
    }

    final ui.Image image = await renderObject.toImage(pixelRatio: 3.0);
    final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  /// Menyimpan foto QR PNG ke Galeri (Pictures/SPC_Sosro) di Android atau folder dokumen sebagai cadangan.
  static Future<String> saveQrImage(GlobalKey boundaryKey, String label) async {
    final bytes = await captureWidgetPng(boundaryKey);
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Gagal merender gambar QR Code.');
    }

    final fileName = buildFileName(label);

    if (!kIsWeb && Platform.isAndroid) {
      try {
        final savedPath = await _mediaChannel.invokeMethod<String>('saveImage', {
          'bytes': bytes,
          'fileName': fileName,
        });
        if (savedPath != null && savedPath.isNotEmpty) {
          return savedPath;
        }
      } catch (_) {
        // Lanjut ke penyimpanan fallback lokal jika channel gagal
      }
    }

    final docDir = await getApplicationDocumentsDirectory();
    final qrDir = Directory('${docDir.path}/SPC_Sosro_QR');
    if (!await qrDir.exists()) {
      await qrDir.create(recursive: true);
    }
    final file = File('${qrDir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  /// Membagikan QR Code sebagai file gambar PNG ke aplikasi lain (WhatsApp, Printer, dll.).
  static Future<void> shareQrImage(
    GlobalKey boundaryKey,
    String label,
    String rawData,
  ) async {
    final bytes = await captureWidgetPng(boundaryKey);
    if (bytes == null || bytes.isEmpty) {
      await Share.share('QR Code SPC Sosro: $label\nKode Data: $rawData');
      return;
    }

    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/${buildFileName(label)}');
    await file.writeAsBytes(bytes, flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'image/png')],
      text: 'QR Code SPC Sosro: $label\nKode: $rawData',
      subject: 'QR Code $label',
    );
  }
}
