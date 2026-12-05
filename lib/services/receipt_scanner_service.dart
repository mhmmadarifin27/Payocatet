import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../core/utils/receipt_parser.dart';
import '../models/category_model.dart';

/// Layanan Scan Nota on-device v2 (100% gratis & offline menggunakan Google ML Kit OCR
/// dengan rekonstruksi baris visual 2D berbasis bounding box).
class ReceiptScannerService {
  ReceiptScannerService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Mengambil gambar struk dari [source] (kamera/galeri) lalu membaca teks beserta
  /// posisi 2D tiap baris via ML Kit agar kolom label & angka tetap sejajar.
  /// Mengembalikan `null` jika pengguna membatalkan pemilihan gambar.
  Future<ReceiptScanResult?> scanFromSource({
    required ImageSource source,
    required List<CategoryModel> activeExpenseCategories,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 2400,
      imageQuality: 95,
    );
    if (picked == null) return null;

    if (!isSupported) {
      return const ReceiptScanResult(rawText: '');
    }

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(picked.path);
      final recognized = await recognizer.processImage(inputImage);

      final spans = <ReceiptTextSpan>[];
      for (final block in recognized.blocks) {
        for (final line in block.lines) {
          final text = line.text.trim();
          if (text.isEmpty) continue;
          final box = line.boundingBox;
          spans.add(
            ReceiptTextSpan(
              text: text,
              left: box.left,
              top: box.top,
              right: box.right,
              bottom: box.bottom,
            ),
          );
        }
      }

      return ReceiptParser.parseSpans(
        spans,
        fallbackRawText: recognized.text,
        activeExpenseCategories: activeExpenseCategories,
      );
    } finally {
      await recognizer.close();
    }
  }
}
