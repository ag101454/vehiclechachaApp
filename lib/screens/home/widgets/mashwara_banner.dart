import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../mashwara/mashwara_screen.dart'; // <-- Imported the new screen

class MashwaraBanner extends StatelessWidget {
  const MashwaraBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.yellow.withValues(alpha: 0.35)),
        gradient: LinearGradient(
          colors: [
            AppColors.yellow.withValues(alpha: 0.10),
            AppColors.yellow.withValues(alpha: 0.02),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chacha Ka Mashwara',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.yellow,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Confused between two cars? Get 1-on-1 personalised advice from Chacha himself.',
            style: TextStyle(
                color: AppColors.textMuted, height: 1.4, fontSize: 13),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () {
              // Navigate to the form screen instead of direct WhatsApp
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MashwaraScreen()),
              );
            },
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('Get Advice Now'),
          ),
        ],
      ),
    );
  }
}