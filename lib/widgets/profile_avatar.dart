import 'package:flutter/material.dart';

/// The user's initial in a circle - the way into the profile.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.user, this.radius = 16});

  final String user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initial = user.trim().isEmpty
        ? '?'
        : user.trim().characters.first.toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
      child: Text(initial, style: TextStyle(fontSize: radius * 0.9)),
    );
  }
}
