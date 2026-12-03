import '../core/utils/formatters.dart';

enum SavingsEntryType {
  deposit,
  withdraw;

  String get dbValue => name;

  String get label => switch (this) {
        SavingsEntryType.deposit => 'Setor',
        SavingsEntryType.withdraw => 'Tarik',
      };

  static SavingsEntryType fromDb(String? value) {
    return value == 'withdraw'
        ? SavingsEntryType.withdraw
        : SavingsEntryType.deposit;
  }
}

class SavingsEntryModel {
  const SavingsEntryModel({
    required this.id,
    required this.goalId,
    required this.type,
    required this.amount,
    required this.date,
    this.note = '',
    this.linkedTransactionId,
    this.createdAt,
  });

  final String id;
  final String goalId;
  final SavingsEntryType type;
  final int amount;
  final DateTime date;
  final String note;
  final String? linkedTransactionId;
  final DateTime? createdAt;

  bool get isDeposit => type == SavingsEntryType.deposit;
  bool get isWithdraw => type == SavingsEntryType.withdraw;

  factory SavingsEntryModel.fromJson(Map<String, dynamic> json) {
    return SavingsEntryModel(
      id: json['id'].toString(),
      goalId: json['goal_id'].toString(),
      type: SavingsEntryType.fromDb(json['type']?.toString()),
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      note: (json['note'] ?? '').toString(),
      date: Formatters.parseDateOnly(json['date'].toString()),
      linkedTransactionId: json['linked_transaction_id']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
