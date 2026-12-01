import '../core/utils/formatters.dart';
import 'transaction_type.dart';

class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.categoryId,
    required this.type,
    required this.amount,
    required this.note,
    required this.paymentMethod,
    required this.date,
    this.recurringId,
    this.createdAt,
  });

  final String id;
  final String categoryId;
  final String? recurringId;
  final TransactionType type;
  final int amount;
  final String note;
  final String paymentMethod;
  final DateTime date;
  final DateTime? createdAt;

  bool get isExpense => type == TransactionType.expense;
  bool get isIncome => type == TransactionType.income;
  bool get isFromRecurring => recurringId != null;

  TransactionModel copyWith({
    String? id,
    String? categoryId,
    String? recurringId,
    TransactionType? type,
    int? amount,
    String? note,
    String? paymentMethod,
    DateTime? date,
    DateTime? createdAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      recurringId: recurringId ?? this.recurringId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      categoryId: json['category_id'] as String,
      recurringId: json['recurring_id'] as String?,
      type: TransactionType.fromDb(json['type'] as String?),
      amount: (json['amount'] as num).toInt(),
      note: json['note'] as String? ?? '',
      paymentMethod: json['payment_method'] as String? ?? 'Tunai',
      date: Formatters.parseDateOnly(json['date'] as String),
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
      'recurring_id': recurringId,
      'type': type.dbValue,
      'amount': amount,
      'note': note,
      'payment_method': paymentMethod,
      'date': Formatters.dateOnly(date),
    };
  }
}
