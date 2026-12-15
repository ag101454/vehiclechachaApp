import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';

class QuickActions extends StatelessWidget {
  final VoidCallback onFindCar;
  final VoidCallback onGroupChat;
  const QuickActions({super.key, required this.onFindCar, required this.onGroupChat});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // Below 340px, stacking the two buttons is the only way to avoid overflow.
        final stack = c.maxWidth < 340;
        final a = _tile(Icons.search_rounded, 'Find My Car', onFindCar);
        final b = _tile(Icons.forum_rounded, 'Group Chat', onGroupChat);

        if (stack) {
          return Column(children: [a, const SizedBox(height: 10), b]);
        }
        return Row(
          children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ],
        );
      },
    );
  }

  Widget _tile(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.yellow, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}