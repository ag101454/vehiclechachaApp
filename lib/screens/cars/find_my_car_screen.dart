import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import 'car_detail_screen.dart';

class FindMyCarScreen extends StatefulWidget {
  const FindMyCarScreen({super.key});
  @override
  State<FindMyCarScreen> createState() => _FindMyCarScreenState();
}

class _FindMyCarScreenState extends State<FindMyCarScreen> {
  // Filter States
  RangeValues _priceRange = const RangeValues(2000000, 10000000); // 20 Lacs to 1 Crore
  String _selectedBodyType = 'Any';
  String _selectedTransmission = 'Any';

  // Results State
  bool _isSearching = false;
  List<dynamic> _results = [];
  bool _hasSearched = false;

  final List<String> _bodyTypes = ['Any', 'Sedan', 'SUV', 'Hatchback', 'Crossover', 'Pickup'];
  final List<String> _transmissions = ['Any', 'Automatic', 'Manual'];

  Future<void> _performSearch() async {
    setState(() {
      _isSearching = true;
      _hasSearched = true;
    });

    try {
      final api = context.read<ApiService>();
      final cars = await api.searchVehicles(
        minPrice: _priceRange.start.toInt(),
        maxPrice: _priceRange.end.toInt(),
        bodyType: _selectedBodyType,
        transmission: _selectedTransmission,
      );

      setState(() {
        _results = cars;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find My Car')),
      body: ResponsiveContent(
        child: Column(
          children: [
            // --- Filter Panel ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Budget Slider
                  const Text('Budget Range', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'PKR ${NumberFormat.compact().format(_priceRange.start)}',
                        style: const TextStyle(color: AppColors.yellow, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'PKR ${NumberFormat.compact().format(_priceRange.end)}',
                        style: const TextStyle(color: AppColors.yellow, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  RangeSlider(
                    values: _priceRange,
                    min: 1000000, // 10 Lacs
                    max: 20000000, // 2 Crore
                    divisions: 38, // Steps of 5 Lacs roughly
                    activeColor: AppColors.yellow,
                    inactiveColor: AppColors.background,
                    labels: RangeLabels(
                      '${(_priceRange.start / 100000).round()} Lacs',
                      '${(_priceRange.end / 100000).round()} Lacs',
                    ),
                    onChanged: (values) {
                      setState(() => _priceRange = values);
                    },
                  ),

                  const SizedBox(height: 12),

                  // 2. Body Type Chips
                  const Text('Body Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _bodyTypes.map((type) {
                      final isSelected = _selectedBodyType == type;
                      return ChoiceChip(
                        label: Text(type),
                        selected: isSelected,
                        onSelected: (val) => setState(() => _selectedBodyType = type),
                        selectedColor: AppColors.yellow,
                        backgroundColor: AppColors.background,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.black : AppColors.textPrimary,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSelected ? Colors.transparent : AppColors.border)),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 12),

                  // 3. Transmission Chips
                  const Text('Transmission', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _transmissions.map((trans) {
                      final isSelected = _selectedTransmission == trans;
                      return ChoiceChip(
                        label: Text(trans),
                        selected: isSelected,
                        onSelected: (val) => setState(() => _selectedTransmission = trans),
                        selectedColor: AppColors.yellow,
                        backgroundColor: AppColors.background,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.black : AppColors.textPrimary,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSelected ? Colors.transparent : AppColors.border)),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 20),

                  // 4. Search Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isSearching ? null : _performSearch,
                      icon: _isSearching
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                          : const Icon(Icons.search),
                      label: Text(_isSearching ? 'Searching...' : 'Show Results'),
                    ),
                  ),
                ],
              ),
            ),

            // --- Results Area ---
            Expanded(
              child: !_hasSearched
                  ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.directions_car, size: 60, color: AppColors.textMuted),
                    SizedBox(height: 16),
                    Text('Adjust the filters above and tap Search.', style: TextStyle(color: AppColors.textMuted)),
                  ],
                ),
              )
                  : _results.isEmpty
                  ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search_off, size: 60, color: AppColors.textMuted),
                    SizedBox(height: 16),
                    Text('No cars match your criteria.', style: TextStyle(color: AppColors.textMuted)),
                    Text('Try increasing your budget or changing filters.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
              )
                  : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _results.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final car = _results[i];
                  return _ResultCard(car: car);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final dynamic car;
  const _ResultCard({required this.car});

  @override
  Widget build(BuildContext context) {
    final name = car['name'] ?? 'Unknown';
    final brand = car['brand'] ?? '';
    final price = car['price'];
    final img = car['imageUrl']?.toString() ?? '';
    final formattedPrice = price is num ? 'PKR ${NumberFormat('#,##0').format(price)}' : 'PKR $price';

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => CarDetailScreen(car: car)));
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Image
              Container(
                width: 100,
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.background,
                  image: img.isNotEmpty ? DecorationImage(image: NetworkImage(img), fit: BoxFit.cover) : null,
                ),
                child: img.isEmpty ? const Icon(Icons.directions_car, color: AppColors.textMuted) : null,
              ),
              const SizedBox(width: 16),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(brand.toString().toUpperCase(), style: const TextStyle(color: AppColors.yellow, fontSize: 10, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 8),
                    Text(formattedPrice, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}