import '../../models/category_model.dart';
import '../constants/default_categories.dart';
import '../constants/payment_methods.dart';

/// Hasil pembacaan otomatis dari foto nota/struk belanja.
class ReceiptScanResult {
  const ReceiptScanResult({
    required this.rawText,
    this.totalAmount,
    this.merchantName,
    this.date,
    this.suggestedCategoryId,
    this.suggestedPaymentMethod,
  });

  final String rawText;
  final int? totalAmount;
  final String? merchantName;
  final DateTime? date;
  final String? suggestedCategoryId;
  final String? suggestedPaymentMethod;

  bool get hasUsefulData =>
      (totalAmount != null && totalAmount! > 0) ||
      (merchantName != null && merchantName!.trim().isNotEmpty);
}

/// Parser teks struk belanja Indonesia (murni Dart, 100% offline & mudah diuji).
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

    final total = _extractTotal(lines);
    final merchant = _extractMerchant(lines);
    final date = _extractDate(normalized, referenceNow: referenceNow);
    final paymentMethod = _extractPaymentMethod(normalized);
    final categoryId = _suggestCategoryId(
      fullText: normalized,
      merchant: merchant,
      categories: activeExpenseCategories,
    );

    return ReceiptScanResult(
      rawText: normalized,
      totalAmount: total,
      merchantName: merchant,
      date: date,
      suggestedCategoryId: categoryId,
      suggestedPaymentMethod: paymentMethod,
    );
  }

  static int? _extractTotal(List<String> lines) {
    final tier1Keywords = RegExp(
      r'\b(grand\s*total|total\s*bayar|total\s*belanja|total\s*tagihan|total\s*pembayaran|total\s*harga|total\s*akhir|jumlah\s*bayar|net\s*total|amount\s*due|total\s*transaksi)\b',
      caseSensitive: false,
    );
    final tier2Keywords = RegExp(
      r'\b(total|jumlah|tagihan|harga\s*jual|harus\s*dibayar)\b',
      caseSensitive: false,
    );
    final tier3PaymentKeywords = RegExp(
      r'\b(qris|gopay|ovo|dana|shopeepay|debit|kredit|transfer|bayar|tunai|cash)\b',
      caseSensitive: false,
    );
    final excludeLine = RegExp(
      r'\b(sub\s*total|subtotal|kembali|kembalian|change|diskon|discount|hemat|potongan|ppn|tax|pajak|service|qty|item|pcs|poin|point|saldo|telp|phone|hp|wa|npwp|no\.?\s*struk|ref|invoice|kode|id\s*transaksi)\b',
      caseSensitive: false,
    );

    int? findBestInTier(RegExp keywordPattern, {bool allowNextLine = true}) {
      int? best;
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!keywordPattern.hasMatch(line)) continue;
        if (excludeLine.hasMatch(line)) continue;

        final sameLineAmounts = _extractMoneyValues(line);
        if (sameLineAmounts.isNotEmpty) {
          // Biasanya angka paling kanan di baris TOTAL adalah nominal akhirnya
          best = sameLineAmounts.last;
          continue;
        }
        if (allowNextLine && i + 1 < lines.length) {
          final nextLine = lines[i + 1];
          if (!excludeLine.hasMatch(nextLine)) {
            final nextAmounts = _extractMoneyValues(nextLine);
            if (nextAmounts.isNotEmpty) {
              best = nextAmounts.last;
            }
          }
        }
      }
      return best;
    }

    final tier1 = findBestInTier(tier1Keywords);
    if (tier1 != null) return tier1;

    final tier2 = findBestInTier(tier2Keywords);
    if (tier2 != null) return tier2;

    final tier3 = findBestInTier(tier3PaymentKeywords, allowNextLine: false);
    if (tier3 != null) return tier3;

    // Fallback: ambil angka mata uang terbesar yang masuk akal
    final allCandidates = <int>[];
    for (final line in lines) {
      if (excludeLine.hasMatch(line)) continue;
      allCandidates.addAll(_extractMoneyValues(line, strictCurrency: true));
    }
    if (allCandidates.isEmpty) {
      for (final line in lines) {
        if (excludeLine.hasMatch(line)) continue;
        allCandidates.addAll(_extractMoneyValues(line));
      }
    }
    if (allCandidates.isEmpty) return null;
    allCandidates.sort();
    return allCandidates.last;
  }

  static List<int> _extractMoneyValues(
    String line, {
    bool strictCurrency = false,
  }) {
    // Hindari angka tahun/tanggal/jam seperti 03/12/2026 atau 19:09
    final cleaned = line
        .replaceAll(RegExp(r'\b\d{1,2}[:/.-]\d{1,2}[:/.-]\d{2,4}\b'), ' ')
        .replaceAll(RegExp(r'\b\d{1,2}:\d{2}(:\d{2})?\b'), ' ');

    final pattern = strictCurrency
        ? RegExp(
            r'(?:rp\.?|idr)\s*([0-9]{1,3}(?:[.,][0-9]{3})+(?:[.,][0-9]{2})?|[0-9]{3,8})',
            caseSensitive: false,
          )
        : RegExp(
            r'(?:(?:rp\.?|idr)\s*)?([0-9]{1,3}(?:[.,][0-9]{3})+(?:[.,][0-9]{2})?|[0-9]{4,8})',
            caseSensitive: false,
          );

    final results = <int>[];
    for (final match in pattern.allMatches(cleaned)) {
      var rawNum = match.group(1) ?? '';
      if (rawNum.isEmpty) continue;

      // Buang desimal sen di akhir seperti ",00" atau ".00"
      if (RegExp(r'[.,]00$').hasMatch(rawNum) && rawNum.length > 4) {
        rawNum = rawNum.substring(0, rawNum.length - 3);
      }

      final digits = rawNum.replaceAll(RegExp(r'[^0-9]'), '');
      final value = int.tryParse(digits);
      if (value == null) continue;

      // Abaikan tahun (2020..2035) bila tidak diawali Rp/IDR atau pemisah ribuan
      final hasSeparator = rawNum.contains('.') || rawNum.contains(',');
      final fullMatch = match.group(0) ?? '';
      final hasCurrencyPrefix =
          RegExp(r'rp|idr', caseSensitive: false).hasMatch(fullMatch);
      if (!hasSeparator &&
          !hasCurrencyPrefix &&
          value >= 2015 &&
          value <= 2035) {
        continue;
      }

      if (value >= 500 && value <= 50000000) {
        results.add(value);
      }
    }
    return results;
  }

  static String? _extractMerchant(List<String> lines) {
    final skipPattern = RegExp(
      r'^(struk|nota|receipt|bukti|transaksi|pembayaran|selamat\s*datang|terima\s*kasih|jl\.?(?=\s)|jln\.?(?=\s)|jalan|telp|tlp|hp|wa|npwp|tanggal|tgl|waktu|kasir|no\.?(?=\s|:|\d)|ref|id|www\.|http|@)\b',
      caseSensitive: false,
    );

    final maxLinesToCheck = lines.length < 6 ? lines.length : 6;
    for (var i = 0; i < maxLinesToCheck; i++) {
      final line = lines[i].replaceAll(RegExp(r'\s+'), ' ').trim();
      if (line.length < 3 || line.length > 42) continue;
      if (!RegExp(r'[A-Za-z]{3,}').hasMatch(line)) continue;
      if (skipPattern.hasMatch(line)) continue;
      // Hindari baris yang isinya sebagian besar angka/nominal
      final digitCount = RegExp(r'[0-9]').allMatches(line).length;
      if (digitCount > line.length * 0.45) continue;

      return _toReadableTitle(line);
    }
    return null;
  }

  static String _toReadableTitle(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length > 40) {
      return trimmed.substring(0, 40).trim();
    }
    // Jika seluruhnya huruf besar (mis. "INDOMARET POINT"), rapikan menjadi Title Case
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
      r'\b(transfer|virtual\s*account|va|m-?banking|debit|bca|bri|bni|mandiri)\b',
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
          r'\b(indomaret|alfamart|alfamidi|superindo|hypermart|transmart|lottemart|uniqlo|miniso|mr\.?\s*diy|shopee|tokopedia|lazada|mart)\b',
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
