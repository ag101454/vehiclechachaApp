import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';

class BrandGrid extends StatelessWidget {
  final List<dynamic> brands;
  const BrandGrid({super.key, required this.brands});

  @override
  Widget build(BuildContext context) {
    if (brands.isEmpty) {
      return const SizedBox(
        height: 80,
        child: Center(
          child: Text(
            'No brands found yet.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
      );
    }

    final visible = brands.length > 12 ? brands.sublist(0, 12) : brands;

    return LayoutBuilder(
      builder: (context, c) {
        // Auto-columns based on screen width
        final cols = (c.maxWidth / 110).floor().clamp(2, 4);

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visible.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 2.5, // Rectangular shape for text-only pills
          ),
          itemBuilder: (_, i) {
            final b = visible[i];
            final name = (b['name'] ?? 'Brand').toString().toUpperCase();

            return Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppColors.card,
                    AppColors.background,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.yellow.withValues(alpha: 0.05), // Subtle yellow glow
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900, // Extra bold
                    letterSpacing: 1.2, // Spread out text for premium feel
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}