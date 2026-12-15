import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_error_view.dart';
import 'car_detail_screen.dart';
import 'compare_screen.dart'; // <-- Added Import

class NewCarsScreen extends StatefulWidget {
  const NewCarsScreen({super.key});
  @override
  State<NewCarsScreen> createState() => _NewCarsScreenState();
}

class _NewCarsScreenState extends State<NewCarsScreen> {
  late Future<List<dynamic>> _future;
  String _searchQuery = '';
  String _selectedBrand = 'All';
  bool _sortLowToHigh = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<ApiService>().getVehicles();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore New Cars'),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(110),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search by model or brand...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                    filled: true,
                    fillColor: AppColors.card,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                ),
              ),
              SizedBox(
                height: 40,
                child: FutureBuilder<List<dynamic>>(
                  future: _future,
                  builder: (context, snap) {
                    if (!snap.hasData) return const SizedBox();

                    final vehicles = snap.data ?? [];
                    final brands = ['All', ...vehicles.map((v) => v['brand']?.toString() ?? 'Other').toSet()];

                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: brands.length + 1,
                      itemBuilder: (context, i) {
                        if (i == brands.length) {
                          return Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: ActionChip(
                              avatar: Icon(
                                _sortLowToHigh ? Icons.arrow_upward : Icons.arrow_downward,
                                size: 16,
                                color: AppColors.yellow,
                              ),
                              label: Text(_sortLowToHigh ? 'Price: Low to High' : 'Price: High to Low'),
                              labelStyle: const TextStyle(fontSize: 12, color: AppColors.yellow),
                              backgroundColor: AppColors.yellow.withValues(alpha: 0.1),
                              side: BorderSide.none,
                              onPressed: () => setState(() => _sortLowToHigh = !_sortLowToHigh),
                            ),
                          );
                        }

                        final brand = brands[i];
                        final isSelected = _selectedBrand == brand;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(brand),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              color: isSelected ? Colors.black : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            selected: isSelected,
                            onSelected: (val) => setState(() => _selectedBrand = brand),
                            backgroundColor: AppColors.card,
                            selectedColor: AppColors.yellow,
                            checkmarkColor: Colors.black,
                            side: BorderSide(color: isSelected ? Colors.transparent : AppColors.border),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),

      // <-- ADDED FLOATING ACTION BUTTON FOR COMPARE
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.yellow,
        foregroundColor: Colors.black,
        onPressed: () async {
          final allCars = await context.read<ApiService>().getVehicles();
          if (context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CompareScreen(allCars: allCars)),
            );
          }
        },
        icon: const Icon(Icons.compare_arrows),
        label: const Text('Compare Cars', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      // -----------------------------------------

      body: ResponsiveContent(
        child: FutureBuilder<List<dynamic>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.yellow));
            }
            if (snap.hasError) {
              return AppErrorView(error: snap.error, onRetry: () => setState(_load));
            }

            var vehicles = snap.data ?? [];

            if (_searchQuery.isNotEmpty) {
              vehicles = vehicles.where((v) =>
              (v['name'] ?? '').toString().toLowerCase().contains(_searchQuery) ||
                  (v['brand'] ?? '').toString().toLowerCase().contains(_searchQuery)
              ).toList();
            }

            if (_selectedBrand != 'All') {
              vehicles = vehicles.where((v) =>
              (v['brand']?.toString() ?? 'Other') == _selectedBrand
              ).toList();
            }

            vehicles.sort((a, b) {
              final priceA = (a['price'] is num) ? a['price'] : 0;
              final priceB = (b['price'] is num) ? b['price'] : 0;
              return _sortLowToHigh
                  ? priceA.compareTo(priceB)
                  : priceB.compareTo(priceA);
            });

            if (vehicles.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search_off, size: 60, color: AppColors.textMuted),
                    SizedBox(height: 16),
                    Text('No cars found matching your filters.', style: TextStyle(color: AppColors.textMuted)),
                  ],
                ),
              );
            }

            return GridView.builder(
              padding: context.pagePadding,
              itemCount: vehicles.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 240,
                childAspectRatio: 0.72,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemBuilder: (context, i) {
                return _ModernGridCard(car: vehicles[i]);
              },
            );
          },
        ),
      ),
    );
  }
}

class _ModernGridCard extends StatelessWidget {
  final dynamic car;
  const _ModernGridCard({required this.car});

  @override
  Widget build(BuildContext context) {
    final name = car['name'] ?? 'Unknown';
    final brand = car['brand'] ?? '';
    final price = car['price'];
    final img = car['imageUrl']?.toString() ?? '';

    final formattedPrice = price is num
        ? 'PKR ${NumberFormat('#,##0').format(price)}'
        : 'PKR $price';

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CarDetailScreen(car: car)),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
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
                      ? CachedNetworkImage(
                    imageUrl: img,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: AppColors.background),
                    errorWidget: (_, __, ___) => Container(
                      color: AppColors.background,
                      child: const Icon(Icons.directions_car, size: 40, color: AppColors.textMuted),
                    ),
                  )
                      : Container(
                      color: AppColors.background,
                      child: const Icon(Icons.directions_car, size: 40, color: AppColors.textMuted)
                  ),

                  Positioned(
                    top: 10, left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        brand.toString().toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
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
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          formattedPrice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.yellow,
                              fontWeight: FontWeight.w800,
                              fontSize: 14
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 20),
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