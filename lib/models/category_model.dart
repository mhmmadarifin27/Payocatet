import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_icons.dart';
import 'transaction_type.dart';

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorHex,
    this.isArchived = false,
    this.createdAt,
  });

  final String id;
  final String name;
  final TransactionType type;
  final String iconKey;
  final String colorHex;
  final bool isArchived;
  final DateTime? createdAt;

  IconData get icon => AppIcons.resolve(iconKey);
  Color get color => AppColors.fromHex(colorHex);

  CategoryModel copyWith({
    String? id,
    String? name,
    TransactionType? type,
    String? iconKey,
    String? colorHex,
    bool? isArchived,
    DateTime? createdAt,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      type: TransactionType.fromDb(json['type'] as String?),
      iconKey: json['icon_key'] as String? ?? 'more_horiz',
      colorHex: json['color_hex'] as String? ?? '#64748B',
      isArchived: json['is_archived'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson({String? userId}) {
    return {
      'id': id,
      'user_id': ?userId,
      'name': name,
      'type': type.dbValue,
      'icon_key': iconKey,
      'color_hex': colorHex,
      'is_archived': isArchived,
    };
  }
}
