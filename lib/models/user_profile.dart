import 'dart:convert';
import 'dart:typed_data';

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
    this.photoBase64,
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
  final String? photoBase64;
  final bool isVerified;
  final String membershipTier;
  final int points;
  final int ordersCount;
  final int savedCount;
  final double rating;

  // Cache hasil base64Decode agar MemoryImage tidak melakukan decode ulang
  // setiap kali widget di-rebuild (mis. saat animasi keyboard sistem).
  static String? _lastDecodedSource;
  static Uint8List? _lastDecodedBytes;

  Uint8List? get photoBytes {
    final raw = photoBase64;
    if (raw == null || raw.isEmpty) return null;
    if (identical(raw, _lastDecodedSource) || raw == _lastDecodedSource) {
      return _lastDecodedBytes;
    }
    try {
      final decoded = base64Decode(raw);
      _lastDecodedSource = raw;
      _lastDecodedBytes = decoded;
      return decoded;
    } catch (_) {
      return null;
    }
  }

  bool get hasPhoto => photoBytes != null && photoBytes!.isNotEmpty;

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
    String? photoBase64,
    bool clearPhoto = false,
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
      photoBase64: clearPhoto ? null : (photoBase64 ?? this.photoBase64),
      isVerified: isVerified ?? this.isVerified,
      membershipTier: membershipTier ?? this.membershipTier,
      points: points ?? this.points,
      ordersCount: ordersCount ?? this.ordersCount,
      savedCount: savedCount ?? this.savedCount,
      rating: rating ?? this.rating,
    );
  }

  Map<String, dynamic> toStorageJson() => {
        'name': name,
        'username': username,
        'phone': phone,
        'bio': bio,
        'location': location,
        'avatar_color': avatarColor.toARGB32(),
        'photo_base64': photoBase64,
      };

  UserProfile mergeFromStorageJson(Map<String, dynamic> json) {
    final savedName = (json['name'] ?? '').toString().trim();
    final savedUsername = (json['username'] ?? '').toString().trim();
    final savedPhone = (json['phone'] ?? '').toString();
    final savedBio = (json['bio'] ?? '').toString();
    final savedLocation = (json['location'] ?? '').toString();
    final savedColorInt = (json['avatar_color'] as num?)?.toInt();
    final savedPhoto = json['photo_base64']?.toString();

    return copyWith(
      name: savedName.isNotEmpty ? savedName : name,
      username: savedUsername.isNotEmpty ? savedUsername : username,
      phone: savedPhone,
      bio: savedBio,
      location: savedLocation,
      avatarColor: savedColorInt != null ? Color(savedColorInt) : avatarColor,
      photoBase64:
          savedPhoto != null && savedPhoto.isNotEmpty ? savedPhoto : null,
      clearPhoto: savedPhoto == null || savedPhoto.isEmpty,
    );
  }
}
