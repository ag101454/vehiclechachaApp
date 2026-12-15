import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../providers/user_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import 'compare_screen.dart';

class CarDetailScreen extends StatefulWidget {
  final Map<String, dynamic> car;
  const CarDetailScreen({super.key, required this.car});

  @override
  State<CarDetailScreen> createState() => _CarDetailScreenState();
}

class _CarDetailScreenState extends State<CarDetailScreen> {
  final PageController _pageController = PageController();
  int _currentImageIndex = 0;
  bool _isDescriptionExpanded = false;

  late Future<List<dynamic>> _reviewsFuture;
  late Future<List<dynamic>> _allCarsFuture;

  @override
  void initState() {
    super.initState();
    _reviewsFuture = context.read<ApiService>().getCarReviews(widget.car['id']);
    _allCarsFuture = context.read<ApiService>().getVehicles();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final car = widget.car;
    final name = car['name'] ?? 'Unknown Car';
    final brand = car['brand'] ?? '';
    final price = car['price'];
    final oldPrice = car['oldPrice'];

    final images = car['imageUrls'] != null
        ? List<String>.from(car['imageUrls'])
        : (car['imageUrl'] != null && car['imageUrl'].toString().isNotEmpty
        ? [car['imageUrl'].toString()]
        : <String>[]);

    final formattedPrice = price is num ? 'PKR ${NumberFormat('#,##0').format(price)}' : 'PKR $price';
    final formattedOldPrice = oldPrice is num ? 'PKR ${NumberFormat('#,##0').format(oldPrice)}' : null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: Colors.black.withValues(alpha: 0.5),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: CircleAvatar(
              backgroundColor: Colors.black.withValues(alpha: 0.5),
              child: IconButton(
                icon: const Icon(Icons.share, color: Colors.white),
                onPressed: () {
                  const String appDownloadLink = 'https://drive.google.com/file/d/17laysWsXdh-C4UiEyxcumssJEfgWHL7Z/view?usp=drive_link';

                  Share.share(
                      'Check out the $name on VehicleChacha! 🚗\n'
                          'Price: $formattedPrice\n\n'
                          'Download the VehicleChacha app here to explore more cars, read reviews, and get live fuel prices:\n'
                          '$appDownloadLink'
                  );
                },
              ),
            ),
          ),
        ],
      ),
      body: ResponsiveContent(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _buildImageGallery(images),
            _buildTitleCard(name, brand, formattedPrice, formattedOldPrice),
            _buildActionButtons(context),
            _buildSpecsGrid(car),

            if (car['description'] != null && car['description'].toString().isNotEmpty)
              _buildDescription(car['description']),

            _buildProsAndCons(car),
            _buildReviewsSection(),

            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  Widget _buildImageGallery(List<String> images) {
    return SizedBox(
      height: 320,
      child: Stack(
        children: [
          if (images.isNotEmpty)
            PageView.builder(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _currentImageIndex = index),
              itemCount: images.length,
              itemBuilder: (context, i) => CachedNetworkImage(
                imageUrl: images[i],
                fit: BoxFit.cover,
                width: double.infinity,
                placeholder: (_, __) => Container(color: AppColors.background),
                errorWidget: (_, __, ___) => Container(
                  color: AppColors.background,
                  child: const Icon(Icons.broken_image, size: 50, color: AppColors.textMuted),
                ),
              ),
            )
          else
            Container(
              color: AppColors.card,
              child: const Center(child: Icon(Icons.directions_car, size: 80, color: AppColors.textMuted)),
            ),
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [AppColors.background, AppColors.background.withValues(alpha: 0.0)],
                ),
              ),
            ),
          ),
          if (images.length > 1)
            Positioned(
              bottom: 40, left: 0, right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(images.length, (index) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 6,
                    width: _currentImageIndex == index ? 24 : 6,
                    decoration: BoxDecoration(
                      color: _currentImageIndex == index ? AppColors.yellow : Colors.white54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTitleCard(String name, String brand, String price, String? oldPrice) {
    return Transform.translate(
      offset: const Offset(0, -40),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 20, offset: const Offset(0, 10))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                brand.toString().toUpperCase(),
                style: const TextStyle(color: AppColors.yellow, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.5),
              ),
              const SizedBox(height: 4),
              Text(name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(price, style: const TextStyle(fontSize: 22, color: AppColors.yellow, fontWeight: FontWeight.bold)),
                  if (oldPrice != null) ...[
                    const SizedBox(width: 12),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        oldPrice,
                        style: const TextStyle(fontSize: 14, color: AppColors.textMuted, decoration: TextDecoration.lineThrough),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final allCars = await _allCarsFuture;
                  if (context.mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CompareScreen(
                          allCars: allCars,
                          initialCar1: widget.car,
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.compare_arrows, size: 18),
                label: const Text('Compare'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _showReviewBottomSheet(context),
                icon: const Icon(Icons.star, size: 18),
                label: const Text('Add Review'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.yellow,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewsSection() {
    return FutureBuilder<List<dynamic>>(
      future: _reviewsFuture,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16.0),
            child: Center(child: CircularProgressIndicator(color: AppColors.yellow)),
          );
        }
        final reviews = snap.data ?? [];

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(),
              const SizedBox(height: 16),
              Text('User Reviews (${reviews.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              if (reviews.isEmpty)
                const Text('No reviews yet. Be the first to review!', style: TextStyle(color: AppColors.textMuted)),
              ...reviews.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(r['userName'] ?? 'Anonymous', style: const TextStyle(fontWeight: FontWeight.bold)),
                          Row(
                            children: List.generate(5, (i) => Icon(
                              i < (r['rating'] ?? 0) ? Icons.star : Icons.star_border,
                              size: 14, color: AppColors.yellow,
                            )),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(r['text'] ?? '', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    ],
                  ),
                ),
              )),
            ],
          ),
        );
      },
    );
  }

  void _showReviewBottomSheet(BuildContext context) {
    int selectedRating = 5;
    final textCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return StatefulBuilder(
            builder: (context, setModalState) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                  left: 20, right: 20, top: 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Rate this car', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('How would you rate your experience?', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return GestureDetector(
                          onTap: () => setModalState(() => selectedRating = index + 1),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              index < selectedRating ? Icons.star : Icons.star_border,
                              color: AppColors.yellow, size: 40,
                            ),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 16),
                    TextField(
                      controller: textCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Write your thoughts (optional)...',
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          final user = context.read<UserProvider>();

                          if (!user.isLoggedIn) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please login to write a review!')),
                            );
                            return;
                          }

                          await context.read<ApiService>().submitReview(
                            carId: widget.car['id'],
                            userName: user.displayName!,
                            rating: selectedRating,
                            text: textCtrl.text.trim(),
                          );

                          await user.addPoints(10);

                          if (context.mounted) {
                            Navigator.pop(context);
                            setState(() {
                              _reviewsFuture = context.read<ApiService>().getCarReviews(widget.car['id']);
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Review submitted! +10 Points!'), backgroundColor: AppColors.success)
                            );
                          }
                        },
                        child: const Text('Submit Review'),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              );
            }
        );
      },
    );
  }

  Widget _buildSpecsGrid(Map<String, dynamic> car) {
    final specs = [
      {'icon': Icons.settings, 'label': 'Engine', 'value': car['engine']},
      {'icon': Icons.speed, 'label': 'Transmission', 'value': car['transmission']},
      {'icon': Icons.local_gas_station, 'label': 'Fuel', 'value': car['fuelType']},
      {'icon': Icons.eco, 'label': 'Mileage', 'value': car['fuelEconomy']},
      {'icon': Icons.chair, 'label': 'Seats', 'value': car['seats']?.toString()},
      {'icon': Icons.bolt, 'label': 'Power', 'value': car['horsepower'] != null ? '${car['horsepower']} HP' : null},
    ].where((s) => s['value'] != null && s['value'].toString().isNotEmpty).toList();

    if (specs.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Specifications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: specs.map((s) => Container(
              width: (MediaQuery.sizeOf(context).width - 44) / 2,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppColors.yellow.withValues(alpha: 0.1), shape: BoxShape.circle),
                    child: Icon(s['icon'] as IconData, color: AppColors.yellow, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s['label'].toString(), style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        Text(s['value'].toString(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  )
                ],
              ),
            )).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDescription(String description) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('About this car', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          AnimatedCrossFade(
            firstChild: Text(description, style: const TextStyle(color: AppColors.textMuted, height: 1.5), maxLines: 3, overflow: TextOverflow.ellipsis),
            secondChild: Text(description, style: const TextStyle(color: AppColors.textMuted, height: 1.5)),
            crossFadeState: _isDescriptionExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
          ),
          if (description.length > 100)
            GestureDetector(
              onTap: () => setState(() => _isDescriptionExpanded = !_isDescriptionExpanded),
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_isDescriptionExpanded ? 'Read Less' : 'Read More', style: const TextStyle(color: AppColors.yellow, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProsAndCons(Map<String, dynamic> car) {
    final pros = (car['pros'] as List?) ?? [];
    final cons = (car['cons'] as List?) ?? [];

    if (pros.isEmpty && cons.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pros.isNotEmpty) ...[
            const Text('What we like', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.success)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: pros.map((p) => _buildChip(p.toString(), true)).toList()),
            const SizedBox(height: 20),
          ],
          if (cons.isNotEmpty) ...[
            const Text('What could be better', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.danger)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: cons.map((c) => _buildChip(c.toString(), false)).toList()),
          ],
        ],
      ),
    );
  }

  Widget _buildChip(String text, bool isPro) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isPro ? AppColors.success.withValues(alpha: 0.1) : AppColors.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isPro ? AppColors.success.withValues(alpha: 0.3) : AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isPro ? Icons.check : Icons.close, size: 14, color: isPro ? AppColors.success : AppColors.danger),
          const SizedBox(width: 6),
          Flexible(child: Text(text, style: TextStyle(color: isPro ? AppColors.success : AppColors.danger, fontSize: 13))),
        ],
      ),
    );
  }
}