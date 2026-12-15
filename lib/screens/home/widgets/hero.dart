import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/responsive.dart';
import '../../profile/profile_screen.dart';

class HomeHero extends StatelessWidget {
  const HomeHero({super.key});

  @override
  Widget build(BuildContext context) {
    final scale = context.headlineScale;
    final logoSize = context.isCompact ? 38.0 : 44.0;

    return Row(
      children: [
        // --- REPLACED THE "VC" BOX WITH YOUR LOGO IMAGE ---
        Container(
          width: logoSize,
          height: logoSize,
          decoration: BoxDecoration(
            color: AppColors.yellow, // Fallback color while loading
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/images/logo.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              // If the image fails to load, show the "VC" fallback
              return Center(
                child: Text(
                  'VC',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w900,
                    fontSize: 16 * scale,
                  ),
                ),
              );
            },
          ),
        ),
        // --------------------------------------------------
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'VehicleChacha',
                style: TextStyle(fontSize: 20 * scale, fontWeight: FontWeight.w800),
              ),
              Text(
                'Pakistan ki automotive guide',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12 * scale,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          },
          icon: const Icon(Icons.person_outline_rounded),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: 'Profile / Admin Login',
        ),
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.notifications_none_rounded),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        ),
      ],
    );
  }
}