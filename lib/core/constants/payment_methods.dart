import 'package:material_ui/material_ui.dart';

class PaymentMethods {
  PaymentMethods._();

  static const String cash = 'Tunai';
  static const String qris = 'QRIS / E-Wallet';
  static const String transfer = 'Transfer';

  static const List<String> all = [cash, qris, transfer];

  static IconData iconFor(String method) {
    return switch (method) {
      qris => Icons.qr_code_2_rounded,
      transfer => Icons.account_balance_rounded,
      _ => Icons.payments_outlined,
    };
  }
}
