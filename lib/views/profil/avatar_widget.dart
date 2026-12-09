import 'package:flutter/material.dart';

import '../../config/app_colors.dart';

// Helper tampilan avatar profil
Widget buildAvatarWidget(String avatarKey, {double radius = 38}) {
  final Map<String, Map<String, dynamic>> avatars = {
    'avatar_1': {'icon': Icons.person_rounded, 'bg': AppColors.babyBluePrimary},
    'avatar_2': {'icon': Icons.face_rounded, 'bg': const Color(0xFF4DB6AC)},
    'avatar_3': {'icon': Icons.sentiment_satisfied_alt_rounded, 'bg': const Color(0xFFFFB74D)},
    'avatar_4': {'icon': Icons.account_circle_rounded, 'bg': const Color(0xFFBA68C8)},
  };

  final selected = avatars[avatarKey] ?? avatars['avatar_1']!;
  return CircleAvatar(
    radius: radius,
    backgroundColor: selected['bg'] as Color,
    child: Icon(
      selected['icon'] as IconData,
      size: radius * 1.15,
      color: Colors.white,
    ),
  );
}
