import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../core/utils/receipt_parser.dart';
import '../models/category_model.dart';

/// Layanan Scan Nota on-device (100% gratis & offline menggunakan Google ML Kit OCR).
class ReceiptScannerService {
  ReceiptScannerService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Mengambil gambar struk dari [source] (kamera/galeri) lalu membaca teksnya via ML Kit.
  /// Mengembalikan `null` jika pengguna membatalkan pemilihan gambar.
  Future<ReceiptScanResult?> scanFromSource({
    required ImageSource source,
    required List<CategoryModel> activeExpenseCategories,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1800,
      imageQuality: 90,
    );
    if (picked == null) return null;

    if (!isSupported) {
      return const ReceiptScanResult(rawText: '');
    }

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(picked.path);
      final recognized = await recognizer.processImage(inputImage);
      return ReceiptParser.parse(
        recognized.text,
        activeExpenseCategories: activeExpenseCategories,
      );
    } finally {
      await recognizer.close();
    }
  }
}
