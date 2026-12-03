import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_icons.dart';
import '../core/utils/formatters.dart';

class SavingsGoalModel {
  const SavingsGoalModel({
    required this.id,
    required this.name,
    required this.targetAmount,
    this.currentAmount = 0,
    this.iconKey = 'savings',
    this.colorHex = '#10B981',
    this.deadline,
    this.isCompleted = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final int targetAmount;
  final int currentAmount;
  final String iconKey;
  final String colorHex;
  final DateTime? deadline;
  final bool isCompleted;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Color get color => AppColors.fromHex(colorHex);
  IconData get icon => AppIcons.resolve(iconKey);

  double get rawRatio => targetAmount <= 0 ? 0.0 : currentAmount / targetAmount;

  double get progressRatio => rawRatio.clamp(0.0, 1.0);

  int get progressPercent => (rawRatio * 100).round().clamp(0, 999);

  int get remainingAmount {
    final rem = targetAmount - currentAmount;
    return rem > 0 ? rem : 0;
  }

  /// Estimasi nominal harian yang perlu disisihkan agar target tercapai pada [deadline].
  /// Mengembalikan `null` jika tidak ada deadline atau target sudah tercapai.
  int? recommendedDailyDeposit({DateTime? referenceNow}) {
    final due = deadline;
    if (due == null || remainingAmount <= 0) return null;
    final today = Formatters.stripTime(referenceNow ?? DateTime.now());
    final targetDay = Formatters.stripTime(due);
    final daysLeft = targetDay.difference(today).inDays + 1;
    if (daysLeft <= 1) return remainingAmount;
    return (remainingAmount / daysLeft).ceil();
  }

  int? daysRemaining({DateTime? referenceNow}) {
    final due = deadline;
    if (due == null) return null;
    final today = Formatters.stripTime(referenceNow ?? DateTime.now());
    final targetDay = Formatters.stripTime(due);
    return targetDay.difference(today).inDays;
  }

  SavingsGoalModel copyWith({
    String? id,
    String? name,
    int? targetAmount,
    int? currentAmount,
    String? iconKey,
    String? colorHex,
    DateTime? deadline,
    bool clearDeadline = false,
    bool? isCompleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SavingsGoalModel(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory SavingsGoalModel.fromJson(Map<String, dynamic> json) {
    final target = (json['target_amount'] as num?)?.toInt() ?? 1;
    final current = (json['current_amount'] as num?)?.toInt() ?? 0;
    final rawDeadline = json['deadline']?.toString();
    return SavingsGoalModel(
      id: json['id'].toString(),
      name: (json['name'] ?? '').toString(),
      targetAmount: target,
      currentAmount: current,
      iconKey: (json['icon_key'] ?? 'savings').toString(),
      colorHex: (json['color_hex'] ?? '#10B981').toString(),
      deadline: rawDeadline != null && rawDeadline.isNotEmpty
          ? Formatters.parseDateOnly(rawDeadline)
          : null,
      isCompleted: (json['is_completed'] as bool?) ?? (current >= target),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }
}
