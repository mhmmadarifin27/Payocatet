import '../core/utils/formatters.dart';
import 'transaction_type.dart';

class RecurringTransaction {
  const RecurringTransaction({
    required this.id,
    required this.categoryId,
    required this.type,
    required this.amount,
    required this.note,
    required this.paymentMethod,
    required this.frequency,
    required this.startDate,
    required this.nextRunDate,
    this.isActive = true,
    this.createdAt,
  });

  final String id;
  final String categoryId;
  final TransactionType type;
  final int amount;
  final String note;
  final String paymentMethod;
  final RecurringFrequency frequency;
  final DateTime startDate;
  final DateTime nextRunDate;
  final bool isActive;
  final DateTime? createdAt;

  RecurringTransaction copyWith({
    String? id,
    String? categoryId,
    TransactionType? type,
    int? amount,
    String? note,
    String? paymentMethod,
    RecurringFrequency? frequency,
    DateTime? startDate,
    DateTime? nextRunDate,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return RecurringTransaction(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      nextRunDate: nextRunDate ?? this.nextRunDate,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory RecurringTransaction.fromJson(Map<String, dynamic> json) {
    return RecurringTransaction(
      id: json['id'] as String,
      categoryId: json['category_id'] as String,
      type: TransactionType.fromDb(json['type'] as String?),
      amount: (json['amount'] as num).toInt(),
      note: json['note'] as String? ?? '',
      paymentMethod: json['payment_method'] as String? ?? 'Tunai',
      frequency: RecurringFrequency.fromDb(json['frequency'] as String?),
      startDate: Formatters.parseDateOnly(json['start_date'] as String),
      nextRunDate: Formatters.parseDateOnly(json['next_run_date'] as String),
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson({String? userId}) {
    return {
      'id': id,
      'user_id': ?userId,
      'category_id': categoryId,
      'type': type.dbValue,
      'amount': amount,
      'note': note,
      'payment_method': paymentMethod,
      'frequency': frequency.dbValue,
      'start_date': Formatters.dateOnly(startDate),
      'next_run_date': Formatters.dateOnly(nextRunDate),
      'is_active': isActive,
    };
  }
}
