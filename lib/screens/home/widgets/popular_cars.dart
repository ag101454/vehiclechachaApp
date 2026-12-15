import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../theme/app_theme.dart';

class PopularCars extends StatelessWidget {
  final List<dynamic> cars;
  final void Function(dynamic car)? onTap;
  const PopularCars({super.key, required this.cars, this.onTap});

  @override
  Widget build(BuildContext context) {
    if (cars.isEmpty) {
      return const SizedBox(
        height: 100,
        child: Center(
          child: Text('No popular cars yet.', style: TextStyle(color: AppColors.textMuted)),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final cardWidth = c.maxWidth < 360 ? c.maxWidth * 0.75 : 180.0;
        final cardHeight = cardWidth * 1.15;

        return SizedBox(
          height: cardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: cars.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) => SizedBox(
              width: cardWidth,
              child: _ModernCarCard(
                car: cars[i],
                onTap: onTap == null ? null : () => onTap!(cars[i]),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ModernCarCard extends StatelessWidget {
  final dynamic car;
  final VoidCallback? onTap;
  const _ModernCarCard({required this.car, this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = (car['name'] ?? 'Unknown').toString();
    final price = car['price'];
    final img = car['imageUrl']?.toString() ?? '';
    final formattedPrice = price is num
        ? 'PKR ${NumberFormat('#,##0').format(price)}'
        : 'PKR $price';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  img.isNotEmpty
                      ? CachedNetworkImage(imageUrl: img, fit: BoxFit.cover)
                      : Container(
                    color: AppColors.background,
                    child: const Icon(Icons.directions_car, size: 40, color: AppColors.textMuted),
                  ),
                  // Gradient overlay for better text readability if we put text on image
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.black.withValues(alpha: 0.6), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formattedPrice,
                        style: const TextStyle(
                          color: AppColors.yellow,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.yellow.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_forward_ios, size: 10, color: AppColors.yellow),
                      )
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}