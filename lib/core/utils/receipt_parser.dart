import 'dart:math' as math;

import '../../models/category_model.dart';
import '../constants/default_categories.dart';
import '../constants/payment_methods.dart';

/// Tingkat keyakinan pembacaan struk untuk memberi sinyal visual ke pengguna.
enum ReceiptScanConfidence { high, medium, low }

/// Representasi satu potongan baris teks beserta koordinat kotak pembatas (bounding box)
/// dari ML Kit OCR agar kolom kiri & kanan struk bisa disatukan kembali secara akurat.
class ReceiptTextSpan {
  const ReceiptTextSpan({
    required this.text,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get centerY => (top + bottom) / 2;
  double get height => math.max(1.0, bottom - top);
}

/// Hasil pembacaan otomatis dari foto nota/struk belanja.
class ReceiptScanResult {
  const ReceiptScanResult({
    required this.rawText,
    this.totalAmount,
    this.merchantName,
    this.date,
    this.suggestedCategoryId,
    this.suggestedPaymentMethod,
    this.amountCandidates = const [],
    this.confidence = ReceiptScanConfidence.low,
    this.mathVerified = false,
  });

  final String rawText;
  final int? totalAmount;
  final String? merchantName;
  final DateTime? date;
  final String? suggestedCategoryId;
  final String? suggestedPaymentMethod;

  /// Daftar kandidat nominal unik yang terbaca di struk (paling relevan di awal)
  /// untuk pilihan cepat 1-ketuk di sheet review hasil scan.
  final List<int> amountCandidates;

  final ReceiptScanConfidence confidence;

  /// True jika total terverifikasi atau dipulihkan dari rumus `Tunai - Kembalian`.
  final bool mathVerified;

  bool get hasUsefulData =>
      (totalAmount != null && totalAmount! > 0) ||
      (merchantName != null && merchantName!.trim().isNotEmpty) ||
      amountCandidates.isNotEmpty;

  ReceiptScanResult copyWith({
    String? rawText,
    int? totalAmount,
    String? merchantName,
    DateTime? date,
    String? suggestedCategoryId,
    String? suggestedPaymentMethod,
    List<int>? amountCandidates,
    ReceiptScanConfidence? confidence,
    bool? mathVerified,
  }) {
    return ReceiptScanResult(
      rawText: rawText ?? this.rawText,
      totalAmount: totalAmount ?? this.totalAmount,
      merchantName: merchantName ?? this.merchantName,
      date: date ?? this.date,
      suggestedCategoryId: suggestedCategoryId ?? this.suggestedCategoryId,
      suggestedPaymentMethod:
          suggestedPaymentMethod ?? this.suggestedPaymentMethod,
      amountCandidates: amountCandidates ?? this.amountCandidates,
      confidence: confidence ?? this.confidence,
      mathVerified: mathVerified ?? this.mathVerified,
    );
  }
}

class _VisualRow {
  _VisualRow(ReceiptTextSpan first)
      : spans = [first],
        _sumCenterY = first.centerY,
        _sumHeight = first.height,
        top = first.top,
        bottom = first.bottom;

  final List<ReceiptTextSpan> spans;
  double _sumCenterY;
  double _sumHeight;
  double top;
  double bottom;

  double get avgCenterY => _sumCenterY / spans.length;
  double get avgHeight => _sumHeight / spans.length;

  void add(ReceiptTextSpan span) {
    spans.add(span);
    _sumCenterY += span.centerY;
    _sumHeight += span.height;
    if (span.top < top) top = span.top;
    if (span.bottom > bottom) bottom = span.bottom;
  }
}

/// Parser teks struk belanja Indonesia v2 (murni Dart, 100% offline & mudah diuji).
class ReceiptParser {
  ReceiptParser._();

  static const _monthMap = <String, int>{
    'jan': 1,
    'januari': 1,
    'january': 1,
    'feb': 2,
    'februari': 2,
    'february': 2,
    'mar': 3,
    'maret': 3,
    'march': 3,
    'apr': 4,
    'april': 4,
    'mei': 5,
    'may': 5,
    'jun': 6,
    'juni': 6,
    'june': 6,
    'jul': 7,
    'juli': 7,
    'july': 7,
    'agu': 8,
    'ags': 8,
    'agustus': 8,
    'aug': 8,
    'august': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'okt': 10,
    'oktober': 10,
    'oct': 10,
    'october': 10,
    'nov': 11,
    'november': 11,
    'des': 12,
    'desember': 12,
    'dec': 12,
    'december': 12,
  };

  /// Pemetaan nama badan usaha di struk Indonesia menjadi nama toko yang akrab & rapi.
  static final List<(RegExp, String)> _knownLegalMerchantAliases = [
    (RegExp(r'\bindomarco\s+prismatama\b', caseSensitive: false), 'Indomaret'),
    (
      RegExp(r'\bsumber\s+alfaria\s+trijaya\b', caseSensitive: false),
      'Alfamart',
    ),
    (RegExp(r'\bmidi\s+utama\s+indonesia\b', caseSensitive: false), 'Alfamidi'),
    (RegExp(r'\blion\s+super\s+indo\b', caseSensitive: false), 'Super Indo'),
    (RegExp(r'\btrans\s+retail\s+indonesia\b', caseSensitive: false), 'Transmart'),
    (RegExp(r'\bmatahari\s+putra\s+prima\b', caseSensitive: false), 'Hypermart'),
    (RegExp(r'\bfast\s+food\s+indonesia\b', caseSensitive: false), 'KFC'),
    (RegExp(r'\brekso\s+nasional\s+food\b', caseSensitive: false), "McDonald's"),
    (RegExp(r'\beka\s+bogainti\b', caseSensitive: false), 'HokBen'),
    (RegExp(r'\bsari\s+coffee\s+indonesia\b', caseSensitive: false), 'Starbucks'),
    (
      RegExp(r'\bbumi\s+berkah\s+boga\b', caseSensitive: false),
      'Kopi Kenangan',
    ),
    (
      RegExp(r'\bpertamina\s+patra\s+niaga\b', caseSensitive: false),
      'SPBU Pertamina',
    ),
  ];

  /// Menggabungkan potongan baris ML Kit (yang sering terpecah antara kolom label kiri
  /// dan kolom angka kanan) menjadi baris visual sejajar berdasarkan koordinat 2D.
  static List<String> reconstructVisualLines(List<ReceiptTextSpan> spans) {
    final cleaned = spans
        .where((s) => s.text.trim().isNotEmpty)
        .toList(growable: false);
    if (cleaned.isEmpty) return const [];

    final sorted = List<ReceiptTextSpan>.from(cleaned)
      ..sort((a, b) {
        final yCmp = a.centerY.compareTo(b.centerY);
        if (yCmp != 0) return yCmp;
        return a.left.compareTo(b.left);
      });

    final rows = <_VisualRow>[];
    for (final span in sorted) {
      _VisualRow? bestRow;
      var bestDelta = double.infinity;

      for (final row in rows) {
        final deltaY = (span.centerY - row.avgCenterY).abs();
        final maxH = math.max(row.avgHeight, span.height);
        final minH = math.min(row.avgHeight, span.height);
        final overlap =
            math.min(span.bottom, row.bottom) - math.max(span.top, row.top);
        final overlapRatio = minH > 0 ? overlap / minH : 0.0;

        final sameRow = deltaY <= maxH * 0.58 || overlapRatio >= 0.45;
        if (sameRow && deltaY < bestDelta) {
          bestDelta = deltaY;
          bestRow = row;
        }
      }

      if (bestRow != null) {
        bestRow.add(span);
      } else {
        rows.add(_VisualRow(span));
      }
    }

    rows.sort((a, b) => a.avgCenterY.compareTo(b.avgCenterY));

    final result = <String>[];
    for (final row in rows) {
      row.spans.sort((a, b) => a.left.compareTo(b.left));
      final buffer = StringBuffer();
      for (var i = 0; i < row.spans.length; i++) {
        final piece = row.spans[i].text.trim();
        if (piece.isEmpty) continue;
        if (buffer.isNotEmpty) {
          final prev = row.spans[i - 1];
          final gap = row.spans[i].left - prev.right;
          buffer.write(gap > row.avgHeight * 0.8 ? '   ' : ' ');
        }
        buffer.write(piece);
      }
      final line = buffer.toString().trim();
      if (line.isNotEmpty) result.add(line);
    }
    return result;
  }

  /// Parsing langsung dari daftar `ReceiptTextSpan` berkoordinat 2D (rekomendasi utama untuk ML Kit).
  static ReceiptScanResult parseSpans(
    List<ReceiptTextSpan> spans, {
    String fallbackRawText = '',
    List<CategoryModel> activeExpenseCategories = const [],
    DateTime? referenceNow,
  }) {
    final visualLines = reconstructVisualLines(spans);
    if (visualLines.isEmpty) {
      return parse(
        fallbackRawText,
        activeExpenseCategories: activeExpenseCategories,
        referenceNow: referenceNow,
      );
    }
    return parse(
      visualLines.join('\n'),
      activeExpenseCategories: activeExpenseCategories,
      referenceNow: referenceNow,
    );
  }

  static ReceiptScanResult parse(
    String rawText, {
    List<CategoryModel> activeExpenseCategories = const [],
    DateTime? referenceNow,
  }) {
    final normalized = rawText.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) {
      return const ReceiptScanResult(rawText: '');
    }

    final lines = normalized
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList(growable: false);

    final totalAnalysis = _analyzeTotals(lines);
    final merchant = _extractMerchant(lines);
    final date = _extractDate(normalized, referenceNow: referenceNow);
    final paymentMethod = _extractPaymentMethod(normalized);
    final categoryId = _suggestCategoryId(
      fullText: normalized,
      merchant: merchant,
      categories: activeExpenseCategories,
    );

    final confidence = _computeConfidence(
      matchedTier: totalAnalysis.matchedTier,
      mathVerified: totalAnalysis.mathVerified,
      hasMerchant: merchant != null && merchant.isNotEmpty,
      hasDate: date != null,
    );

    return ReceiptScanResult(
      rawText: normalized,
      totalAmount: totalAnalysis.total,
      merchantName: merchant,
      date: date,
      suggestedCategoryId: categoryId,
      suggestedPaymentMethod: paymentMethod,
      amountCandidates: totalAnalysis.candidates,
      confidence: confidence,
      mathVerified: totalAnalysis.mathVerified,
    );
  }

  static ReceiptScanConfidence _computeConfidence({
    required int matchedTier,
    required bool mathVerified,
    required bool hasMerchant,
    required bool hasDate,
  }) {
    if (mathVerified || (matchedTier == 1) || (matchedTier == 2 && (hasMerchant || hasDate))) {
      return ReceiptScanConfidence.high;
    }
    if (matchedTier == 2 || matchedTier == 3 || matchedTier == 4) {
      return ReceiptScanConfidence.medium;
    }
    return ReceiptScanConfidence.low;
  }

  static ({
    int? total,
    int matchedTier,
    bool mathVerified,
    List<int> candidates,
  }) _analyzeTotals(List<String> lines) {
    final tier1Keywords = RegExp(
      r'\b(grand\s*total|total\s*bayar|total\s*belanja|total\s*tagihan|total\s*pembayaran|total\s*harga|total\s*akhir|total\s*bersih|total\s*dibayar|total\s*transaksi|total\s*keseluruhan|jumlah\s*bayar|net\s*total|amount\s*due|harga\s*jual|nominal\s*transaksi|nominal\s*pembayaran)\b',
      caseSensitive: false,
    );
    final tier2Keywords = RegExp(
      r'\b(total|ttl|jumlah|jml|tagihan|harus\s*dibayar|nominal)\b',
      caseSensitive: false,
    );
    final nonTotalTotalLine = RegExp(
      r'\b(total\s*(item|qty|pcs|barang|diskon|discount|hemat|potongan|poin|point|ppn|pajak|kembali|kembalian)|sub\s*total|subtotal)\b',
      caseSensitive: false,
    );
    final cashTenderedKeywords = RegExp(
      r'\b(uang\s*tunai|bayar\s*tunai|tunai|cash|dibayar)\b',
      caseSensitive: false,
    );
    final changeKeywords = RegExp(
      r'\b(kembalian|kembali|change|susuk)\b',
      caseSensitive: false,
    );
    // Pembayaran non-tunai selalu persis sebesar total transaksi
    final digitalPaymentKeywords = RegExp(
      r'\b(qris|gopay|ovo|dana|shopeepay|linkaja|debit|kredit|transfer|edc|bca|bri|bni|mandiri|non\s*tunai)\b',
      caseSensitive: false,
    );
    final excludeLine = RegExp(
      r'\b(sub\s*total|subtotal|kembali|kembalian|change|diskon|discount|hemat|potongan|ppn|dpp|tax|pajak|service|qty|item|pcs|poin|point|saldo|telp|tlp|phone|hp|wa|npwp|no\.?\s*struk|ref|invoice|kode|id\s*transaksi|kasir|member)\b',
      caseSensitive: false,
    );

    int? findBestInTier(
      RegExp keywordPattern, {
      bool allowNextLine = true,
      bool skipCashLines = true,
    }) {
      int? best;
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!keywordPattern.hasMatch(line)) continue;
        if (nonTotalTotalLine.hasMatch(line)) continue;
        if (excludeLine.hasMatch(line)) continue;
        if (skipCashLines && cashTenderedKeywords.hasMatch(line)) continue;

        final sameLineAmounts = _extractMoneyValues(
          line,
          allowPlainLargeDigits: true,
        );
        if (sameLineAmounts.isNotEmpty) {
          best = sameLineAmounts.last;
          continue;
        }
        if (allowNextLine && i + 1 < lines.length) {
          final nextLine = lines[i + 1];
          if (!excludeLine.hasMatch(nextLine) &&
              !nonTotalTotalLine.hasMatch(nextLine) &&
              !(skipCashLines && cashTenderedKeywords.hasMatch(nextLine))) {
            final nextAmounts = _extractMoneyValues(
              nextLine,
              allowPlainLargeDigits: true,
            );
            if (nextAmounts.isNotEmpty) {
              best = nextAmounts.last;
            }
          }
        }
      }
      return best;
    }

    int? extractSingleKeywordAmount(RegExp keywordPattern) {
      int? found;
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!keywordPattern.hasMatch(line)) continue;
        final vals = _extractMoneyValues(line, allowPlainLargeDigits: true);
        if (vals.isNotEmpty) {
          found = vals.last;
        } else if (i + 1 < lines.length) {
          final nextVals =
              _extractMoneyValues(lines[i + 1], allowPlainLargeDigits: true);
          if (nextVals.isNotEmpty) found = nextVals.last;
        }
      }
      return found;
    }

    // 1. Cek pasangan TUNAI & KEMBALI untuk validasi/pemulihan matematika
    final cashTendered = extractSingleKeywordAmount(cashTenderedKeywords);
    final changeAmount = extractSingleKeywordAmount(changeKeywords);
    int? mathTotal;
    if (cashTendered != null &&
        changeAmount != null &&
        cashTendered > changeAmount) {
      final diff = cashTendered - changeAmount;
      if (diff >= 500 && diff <= 100000000) {
        mathTotal = diff;
      }
    }

    final tier1 = findBestInTier(tier1Keywords);
    final tier2 = findBestInTier(tier2Keywords);
    final tier4Digital = findBestInTier(
      digitalPaymentKeywords,
      allowNextLine: false,
      skipCashLines: true,
    );

    // Kumpulkan semua kandidat angka mata uang dari seluruh struk
    final strictCurrencyAmounts = <int>[];
    final formattedAmounts = <int>[];
    for (final line in lines) {
      if (excludeLine.hasMatch(line)) continue;
      if (cashTenderedKeywords.hasMatch(line)) continue;
      strictCurrencyAmounts.addAll(
        _extractMoneyValues(line, strictCurrency: true),
      );
      formattedAmounts.addAll(_extractMoneyValues(line));
    }

    int? chosen;
    var matchedTier = 0;
    var mathVerified = false;

    if (tier1 != null) {
      chosen = tier1;
      matchedTier = 1;
      if (mathTotal != null && mathTotal == tier1) {
        mathVerified = true;
      }
    } else if (tier2 != null) {
      // Jika tier2 kebetulan cocok dengan mathTotal, tandai terverifikasi.
      // Jika tier2 justru sama dengan uang tunai (salah baca), utamakan mathTotal.
      if (mathTotal != null && cashTendered != null && tier2 == cashTendered) {
        chosen = mathTotal;
        matchedTier = 2;
        mathVerified = true;
      } else {
        chosen = tier2;
        matchedTier = 2;
        if (mathTotal != null && mathTotal == tier2) {
          mathVerified = true;
        }
      }
    } else if (mathTotal != null) {
      // Pemulihan otomatis saat tulisan TOTAL buram/hilang!
      chosen = mathTotal;
      matchedTier = 3;
      mathVerified = true;
    } else if (tier4Digital != null) {
      chosen = tier4Digital;
      matchedTier = 4;
    } else {
      final pool = strictCurrencyAmounts.isNotEmpty
          ? strictCurrencyAmounts
          : formattedAmounts;
      if (pool.isNotEmpty) {
        final sortedPool = List<int>.from(pool)..sort();
        chosen = sortedPool.last;
        matchedTier = strictCurrencyAmounts.isNotEmpty ? 4 : 5;
      }
    }

    // Susun daftar kandidat unik (maks. 6) untuk pilihan cepat 1-ketuk
    final candidates = <int>[];
    void addCandidate(int? v) {
      if (v == null || v < 500 || v > 100000000) return;
      if (!candidates.contains(v)) candidates.add(v);
    }

    addCandidate(chosen);
    addCandidate(mathTotal);
    addCandidate(tier1);
    addCandidate(tier2);
    addCandidate(tier4Digital);

    final others = <int>{...strictCurrencyAmounts, ...formattedAmounts}.toList()
      ..sort((a, b) => b.compareTo(a));
    for (final v in others) {
      if (candidates.length >= 6) break;
      if (changeAmount != null && v == changeAmount && others.length > 2) {
        continue;
      }
      addCandidate(v);
    }

    return (
      total: chosen,
      matchedTier: matchedTier,
      mathVerified: mathVerified,
      candidates: candidates,
    );
  }

  /// Memperbaiki typo OCR khusus di dalam token nominal (mis. `47.5OO,-` -> `47.500`).
  static String _normalizeOcrNumbersInLine(String line) {
    // Ganti O/o yang menempel dengan angka/titik/koma menjadi 0 (termasuk beruntun seperti 5OO / 5OOO)
    var s = line;
    for (var pass = 0; pass < 3; pass++) {
      s = s.replaceAllMapped(
        RegExp(r'(?<=[0-9.,])[Oo](?=[0-9Oo.,\s\-]|$)'),
        (_) => '0',
      );
      s = s.replaceAllMapped(
        RegExp(r'(?<=\bRp\.?\s*|[0-9.,])[lI](?=[0-9Oo.,])'),
        (_) => '1',
      );
    }
    // Hapus akhiran ",-" atau ".-" khas nota Indonesia (mis. Rp 47.500,-)
    s = s.replaceAll(RegExp(r'[.,]-+(?=\s|$)'), '');
    return s;
  }

  static List<int> _extractMoneyValues(
    String line, {
    bool strictCurrency = false,
    bool allowPlainLargeDigits = false,
  }) {
    final normalizedLine = _normalizeOcrNumbersInLine(line);

    // Hindari angka tanggal, jam, dan kode/barcode panjang (9+ digit tanpa pemisah)
    final cleaned = normalizedLine
        .replaceAll(RegExp(r'\b\d{1,2}[:/.-]\d{1,2}[:/.-]\d{2,4}\b'), ' ')
        .replaceAll(RegExp(r'\b\d{1,2}:\d{2}(:\d{2})?\b'), ' ')
        .replaceAll(RegExp(r'\b\d{9,}\b'), ' ');

    final pattern = strictCurrency
        ? RegExp(
            r'(?:rp\.?|idr)\s*([0-9]{1,3}(?:[.,\s][0-9]{3})+(?:[.,][0-9]{2})?|[0-9]{3,8})',
            caseSensitive: false,
          )
        : allowPlainLargeDigits
            ? RegExp(
                r'(?:(?:rp\.?|idr)\s*)?([0-9]{1,3}(?:[.,\s][0-9]{3})+(?:[.,][0-9]{2})?|[0-9]{4,8})',
                caseSensitive: false,
              )
            : RegExp(
                r'(?:(?:rp\.?|idr)\s*)([0-9]{1,3}(?:[.,\s][0-9]{3})+(?:[.,][0-9]{2})?|[0-9]{3,8})|(?<![0-9])([0-9]{1,3}(?:[.,][0-9]{3})+(?:[.,][0-9]{2})?)(?![0-9])',
                caseSensitive: false,
              );

    final results = <int>[];
    for (final match in pattern.allMatches(cleaned)) {
      var rawNum = (match.group(1) ??
              (match.groupCount >= 2 ? match.group(2) : null) ??
              '')
          .trim();
      if (rawNum.isEmpty) continue;

      // Buang desimal sen di akhir seperti ",00" atau ".00"
      if (RegExp(r'[.,]00$').hasMatch(rawNum) && rawNum.length > 4) {
        rawNum = rawNum.substring(0, rawNum.length - 3);
      }

      final digits = rawNum.replaceAll(RegExp(r'[^0-9]'), '');
      final value = int.tryParse(digits);
      if (value == null) continue;

      // Abaikan tahun (2015..2035) bila tidak diawali Rp/IDR atau pemisah ribuan
      final hasSeparator =
          rawNum.contains('.') || rawNum.contains(',') || rawNum.contains(' ');
      final fullMatch = match.group(0) ?? '';
      final hasCurrencyPrefix =
          RegExp(r'rp|idr', caseSensitive: false).hasMatch(fullMatch);
      if (!hasSeparator &&
          !hasCurrencyPrefix &&
          value >= 2015 &&
          value <= 2035) {
        continue;
      }

      if (value >= 500 && value <= 100000000) {
        results.add(value);
      }
    }
    return results;
  }

  static String? _extractMerchant(List<String> lines) {
    final skipPattern = RegExp(
      r'^(struk|nota|e-?receipt|receipt|bukti|transaksi|pembayaran|berhasil|sukses|selamat\s*datang|terima\s*kasih|jl\.?(?=\s)|jln\.?(?=\s)|jalan|kota|kab\.?(?=\s)|kec\.?(?=\s)|kel\.?(?=\s)|rt\.?(?=\s)|rw\.?(?=\s)|cabang|outlet|kode\s*toko|telp|tlp|hp|wa|npwp|pkp|tanggal|tgl|waktu|kasir|operator|shift|pos\s*\d|no\.?(?=\s|:|\d)|ref|invoice|id|www\.|http|@)\b',
      caseSensitive: false,
    );

    final maxLinesToCheck = lines.length < 8 ? lines.length : 8;

    // 1. Cek pemetaan nama badan usaha populer di bagian atas struk
    for (var i = 0; i < maxLinesToCheck; i++) {
      final line = lines[i].replaceAll(RegExp(r'\s+'), ' ').trim();
      for (final (pattern, friendlyName) in _knownLegalMerchantAliases) {
        if (pattern.hasMatch(line)) {
          return friendlyName;
        }
      }
    }

    // 2. Pilih baris nama toko paling bersih dari 8 baris teratas
    for (var i = 0; i < maxLinesToCheck; i++) {
      final line = lines[i].replaceAll(RegExp(r'\s+'), ' ').trim();
      if (line.length < 3 || line.length > 44) continue;
      // Hindari baris pemisah seperti "=========" atau "--------"
      if (!RegExp(r'[A-Za-z]{3,}').hasMatch(line)) continue;
      if (skipPattern.hasMatch(line)) continue;
      // Hindari baris yang sudah berupa nominal belanja
      if (RegExp(r'\b(rp\.?|idr)\s*[0-9]', caseSensitive: false)
          .hasMatch(line)) {
        continue;
      }
      // Hindari baris yang isinya sebagian besar angka
      final digitCount = RegExp(r'[0-9]').allMatches(line).length;
      if (digitCount > line.length * 0.4) continue;

      return _toReadableTitle(line);
    }
    return null;
  }

  static String _toReadableTitle(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length > 40) {
      return trimmed.substring(0, 40).trim();
    }
    final isAllUpper =
        trimmed == trimmed.toUpperCase() && trimmed != trimmed.toLowerCase();
    if (!isAllUpper) return trimmed;

    return trimmed.split(' ').map((word) {
      if (word.isEmpty) return word;
      if (word == 'PT' || word == 'CV' || word == 'SPBU' || word == 'KFC') {
        return word;
      }
      if (word.length == 1) return word;
      return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
    }).join(' ');
  }

  static DateTime? _extractDate(
    String text, {
    DateTime? referenceNow,
  }) {
    final now = referenceNow ?? DateTime.now();
    final maxAllowed = now.add(const Duration(days: 1));
    final minAllowed = DateTime(2020, 1, 1);

    DateTime? validate(int y, int m, int d) {
      if (y < 100) y += 2000;
      if (m < 1 || m > 12 || d < 1 || d > 31) return null;
      final candidate = DateTime(y, m, d);
      if (candidate.year != y || candidate.month != m || candidate.day != d) {
        return null;
      }
      if (candidate.isBefore(minAllowed) || candidate.isAfter(maxAllowed)) {
        return null;
      }
      return candidate;
    }

    // 1. Format ISO YYYY-MM-DD atau YYYY/MM/DD
    for (final isoMatch
        in RegExp(r'\b(20\d{2})[-/.](\d{1,2})[-/.](\d{1,2})\b')
            .allMatches(text)) {
      final parsed = validate(
        int.parse(isoMatch.group(1)!),
        int.parse(isoMatch.group(2)!),
        int.parse(isoMatch.group(3)!),
      );
      if (parsed != null) return parsed;
    }

    // 2. Format Indonesia DD/MM/YYYY, DD-MM-YYYY, DD.MM.YY
    for (final dmyMatch in RegExp(
      r'\b(\d{1,2})[-/.](\d{1,2})[-/.](\d{2,4})\b',
    ).allMatches(text)) {
      final parsed = validate(
        int.parse(dmyMatch.group(3)!),
        int.parse(dmyMatch.group(2)!),
        int.parse(dmyMatch.group(1)!),
      );
      if (parsed != null) return parsed;
    }

    // 3. Format teks: "03 Des 2026" / "3 Desember 2026"
    for (final textDateMatch in RegExp(
      r'\b(\d{1,2})\s+([A-Za-z]{3,9})\s+(20\d{2})\b',
    ).allMatches(text)) {
      final month = _monthMap[textDateMatch.group(2)!.toLowerCase()];
      if (month != null) {
        final parsed = validate(
          int.parse(textDateMatch.group(3)!),
          month,
          int.parse(textDateMatch.group(1)!),
        );
        if (parsed != null) return parsed;
      }
    }

    return null;
  }

  static String? _extractPaymentMethod(String text) {
    final lower = text.toLowerCase();
    if (RegExp(r'\b(qris|gopay|ovo|dana|shopeepay|linkaja|e-?wallet)\b')
        .hasMatch(lower)) {
      return PaymentMethods.qris;
    }
    if (RegExp(
      r'\b(transfer|virtual\s*account|va|m-?banking|debit|edc|bca|bri|bni|mandiri)\b',
    ).hasMatch(lower)) {
      return PaymentMethods.transfer;
    }
    if (RegExp(r'\b(tunai|cash)\b').hasMatch(lower)) {
      return PaymentMethods.cash;
    }
    return null;
  }

  static String? _suggestCategoryId({
    required String fullText,
    required String? merchant,
    required List<CategoryModel> categories,
  }) {
    final merchantText = (merchant ?? '').toLowerCase();
    final fullLower = fullText.toLowerCase();

    final rules = <(RegExp, String, List<String>)>[
      (
        RegExp(
          r'\b(kopi|coffee|starbucks|kenangan|janji\s*jiwa|fore|tuku|chatime|mixue|cafe|kafe|bakery|roti|donut|jco|boba)\b',
        ),
        DefaultCategories.expCoffeeId,
        ['ngopi', 'jajan', 'kopi'],
      ),
      (
        RegExp(
          r'\b(pertamina|spbu|shell|pertalite|pertamax|solar|bensin|parkir|parking|e-?toll|tol)\b',
        ),
        DefaultCategories.expFuelId,
        ['bensin', 'parkir'],
      ),
      (
        RegExp(
          r'\b(gojek|grab|maxim|bluebird|kai|kereta|tiket|lrt|mrt|transjakarta|busway|ojek)\b',
        ),
        DefaultCategories.expTransportId,
        ['transport'],
      ),
      (
        RegExp(
          r'\b(pln|listrik|pdam|indihome|telkomsel|indosat|xl\b|axis|by\.u|pulsa|kuota|wifi|internet|biznet|tagihan)\b',
        ),
        DefaultCategories.expBillsId,
        ['tagihan', 'pulsa'],
      ),
      (
        RegExp(
          r'\b(apotek|apotik|kimia\s*farma|k24|guardian|century|klinik|rumah\s*sakit|dokter|obat|vitamin)\b',
        ),
        DefaultCategories.expHealthId,
        ['kesehatan', 'obat'],
      ),
      (
        RegExp(
          r'\b(indomaret|alfamart|alfamidi|super\s*indo|superindo|hypermart|transmart|lottemart|uniqlo|miniso|mr\.?\s*diy|shopee|tokopedia|lazada|mart)\b',
        ),
        DefaultCategories.expShoppingId,
        ['belanja'],
      ),
      (
        RegExp(
          r'\b(resto|warung|rumah\s*makan|mie|bakso|sate|ayam|geprek|kfc|mcd|mcdonald|hokben|gacoan|pizza|burger|sushi|nasi|soto|martabak|solaria|richees)\b',
        ),
        DefaultCategories.expFoodId,
        ['makan', 'minum'],
      ),
    ];

    String? matchIn(String haystack) {
      if (haystack.isEmpty) return null;
      for (final (pattern, defaultId, nameHints) in rules) {
        if (!pattern.hasMatch(haystack)) continue;
        if (categories.isEmpty) return defaultId;
        for (final cat in categories) {
          if (cat.id == defaultId) return cat.id;
        }
        for (final cat in categories) {
          final lowerName = cat.name.toLowerCase();
          if (nameHints.any((h) => lowerName.contains(h))) {
            return cat.id;
          }
        }
      }
      return null;
    }

    // Prioritaskan nama merchant dulu (mis. Indomaret beli roti tetap masuk Belanja)
    return matchIn(merchantText) ?? matchIn(fullLower);
  }
}
