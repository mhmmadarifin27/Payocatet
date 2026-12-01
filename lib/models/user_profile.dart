import 'package:material_ui/material_ui.dart';

class UserProfile {
  const UserProfile({
    required this.name,
    required this.username,
    required this.email,
    required this.phone,
    required this.bio,
    required this.location,
    required this.avatarColor,
    this.isVerified = true,
    this.membershipTier = 'Member Plus',
    this.points = 1250,
    this.ordersCount = 24,
    this.savedCount = 128,
    this.rating = 4.9,
  });

  final String name;
  final String username;
  final String email;
  final String phone;
  final String bio;
  final String location;
  final Color avatarColor;
  final bool isVerified;
  final String membershipTier;
  final int points;
  final int ordersCount;
  final int savedCount;
  final double rating;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? name,
    String? username,
    String? email,
    String? phone,
    String? bio,
    String? location,
    Color? avatarColor,
    bool? isVerified,
    String? membershipTier,
    int? points,
    int? ordersCount,
    int? savedCount,
    double? rating,
  }) {
    return UserProfile(
      name: name ?? this.name,
      username: username ?? this.username,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      bio: bio ?? this.bio,
      location: location ?? this.location,
      avatarColor: avatarColor ?? this.avatarColor,
      isVerified: isVerified ?? this.isVerified,
      membershipTier: membershipTier ?? this.membershipTier,
      points: points ?? this.points,
      ordersCount: ordersCount ?? this.ordersCount,
      savedCount: savedCount ?? this.savedCount,
      rating: rating ?? this.rating,
    );
  }
}
