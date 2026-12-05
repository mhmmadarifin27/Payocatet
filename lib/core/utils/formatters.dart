import 'package:flutter/services.dart';

class Formatters {
  Formatters._();

  static const List<String> _monthsFull = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _daysFull = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static String formatNumber(int value) {
    final isNegative = value < 0;
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    return isNegative ? '-${buffer.toString()}' : buffer.toString();
  }

  static String rupiah(
    int amount, {
    bool showSign = false,
  }) {
    final absFormatted = formatNumber(amount.abs());
    if (amount < 0) {
      return '-Rp $absFormatted';
    }
    if (showSign && amount > 0) {
      return '+Rp $absFormatted';
    }
    return 'Rp $absFormatted';
  }

  static int parseAmount(String input) {
    final digitsOnly = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return 0;
    return int.tryParse(digitsOnly) ?? 0;
  }

  static String dateOnly(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime parseDateOnly(String value) {
    final parts = value.split('T').first.split('-');
    if (parts.length == 3) {
      final y = int.tryParse(parts[0]) ?? DateTime.now().year;
      final m = int.tryParse(parts[1]) ?? 1;
      final d = int.tryParse(parts[2]) ?? 1;
      return DateTime(y, m, d);
    }
    final parsed = DateTime.tryParse(value) ?? DateTime.now();
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static DateTime stripTime(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static String monthYearId(DateTime date) {
    return '${_monthsFull[date.month - 1]} ${date.year}';
  }

  static String monthShortYearId(DateTime date) {
    return '${_monthsShort[date.month - 1]} ${date.year}';
  }

  static String compactRupiah(int amount) {
    final abs = amount.abs();
    final prefix = amount < 0 ? '-Rp ' : 'Rp ';
    if (abs >= 1000000000) {
      final val = (abs / 1000000000).toStringAsFixed(2).replaceAll('.', ',');
      return '$prefix$val M';
    }
    if (abs >= 1000000) {
      final val = (abs / 1000000).toStringAsFixed(2).replaceAll('.', ',');
      return '$prefix${val.replaceFirst(RegExp(r',?0+$'), '')} Jt';
    }
    if (abs >= 100000) {
      final val = (abs / 1000).round();
      return '$prefix$val Rb';
    }
    return rupiah(amount);
  }

  static String shortDateId(DateTime date) {
    return '${date.day} ${_monthsShort[date.month - 1]} ${date.year}';
  }

  static String shortDatePaddedId(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    return '$day ${_monthsShort[date.month - 1]} ${date.year}';
  }

  static String time24(DateTime dateTime) {
    final local = dateTime.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Format tanggal + jam pengisian otomatis seperti "03 Des 2026 • 19:09".
  static String transactionTimestampId(DateTime date, DateTime? createdAt) {
    final datePart = shortDatePaddedId(date);
    final timeSource = createdAt ??
        ((date.hour != 0 || date.minute != 0) ? date : null);
    if (timeSource == null) return datePart;
    return '$datePart • ${time24(timeSource)}';
  }

  /// Format lengkap untuk halaman Detail Transaksi, mis. "Kamis, 03 Des 2026 • 19:09".
  static String fullDateTimeId(DateTime date, DateTime? createdAt) {
    final weekday = _daysFull[date.weekday - 1];
    return '$weekday, ${transactionTimestampId(date, createdAt)}';
  }

  static String groupDateHeader(DateTime date, {DateTime? referenceNow}) {
    final now = stripTime(referenceNow ?? DateTime.now());
    final target = stripTime(date);
    final diff = now.difference(target).inDays;

    if (diff == 0) {
      return 'Hari Ini • ${shortDateId(target)}';
    }
    if (diff == 1) {
      return 'Kemarin • ${shortDateId(target)}';
    }
    final weekday = _daysFull[target.weekday - 1];
    return '$weekday, ${shortDateId(target)}';
  }
}

class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue();
    }

    // Clamp length so int parsing never overflows on 64-bit platforms
    final trimmed = digits.length > 13 ? digits.substring(0, 13) : digits;
    final parsed = int.tryParse(trimmed) ?? 0;
    final formatted = Formatters.formatNumber(parsed);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
