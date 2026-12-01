class UserSettingsModel {
  const UserSettingsModel({
    required this.monthlyBudget,
    this.updatedAt,
  });

  final int monthlyBudget;
  final DateTime? updatedAt;

  UserSettingsModel copyWith({
    int? monthlyBudget,
    DateTime? updatedAt,
  }) {
    return UserSettingsModel(
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory UserSettingsModel.fromJson(Map<String, dynamic> json) {
    return UserSettingsModel(
      monthlyBudget: (json['monthly_budget'] as num?)?.toInt() ?? 0,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson({String? userId}) {
    return {
      'user_id': ?userId,
      'monthly_budget': monthlyBudget,
    };
  }
}
