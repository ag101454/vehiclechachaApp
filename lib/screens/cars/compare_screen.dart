import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

class CompareScreen extends StatefulWidget {
  final List<dynamic> allCars;
  final dynamic initialCar1;
  final dynamic initialCar2;

  const CompareScreen({
    super.key,
    required this.allCars,
    this.initialCar1,
    this.initialCar2,
  });

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  dynamic _car1;
  dynamic _car2;

  @override
  void initState() {
    super.initState();
    _car1 = widget.initialCar1;
    _car2 = widget.initialCar2;
  }

  void _selectCar(int slot) async {
    final selected = await showModalBottomSheet<dynamic>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return _CarSelectorSheet(
          cars: widget.allCars,
          currentCar1: _car1,
          currentCar2: _car2,
        );
      },
    );

    if (selected != null) {
      setState(() {
        if (slot == 1) _car1 = selected;
        if (slot == 2) _car2 = selected;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compare Cars')),
      body: ResponsiveContent(
        child: Column(
          children: [
            // Top Section (Images & Selection)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(child: _buildCarHeader(1, _car1)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: const Text('VS', style: TextStyle(color: AppColors.yellow, fontWeight: FontWeight.w900, fontSize: 18)),
                  ),
                  Expanded(child: _buildCarHeader(2, _car2)),
                ],
              ),
            ),

            // Specs Comparison List
            Expanded(
              child: _car1 == null || _car2 == null
                  ? const Center(child: Text('Select two cars to compare.', style: TextStyle(color: AppColors.textMuted)))
                  : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildCompareRow('Price', _car1['price'], _car2['price'], isLowerBetter: true),
                  _buildCompareRow('Engine', _car1['engine'], _car2['engine']),
                  _buildCompareRow('Transmission', _car1['transmission'], _car2['transmission']),
                  _buildCompareRow('Fuel Type', _car1['fuelType'], _car2['fuelType']),
                  _buildCompareRow('Horsepower', _car1['horsepower'], _car2['horsepower'], isHigherBetter: true),
                  _buildCompareRow('Seats', _car1['seats'], _car2['seats'], isHigherBetter: true),
                  _buildCompareRow('Fuel Economy', _car1['fuelEconomy'], _car2['fuelEconomy']),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarHeader(int slot, dynamic car) {
    return GestureDetector(
      onTap: () => _selectCar(slot),
      child: Container(
        height: 160,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: car != null ? AppColors.yellow : AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: car == null
            ? const Center(child: Icon(Icons.add, color: AppColors.yellow, size: 40))
            : Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: car['imageUrl'] ?? '',
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: AppColors.background),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.8)],
                ),
              ),
            ),
            Positioned(
              bottom: 8, left: 8, right: 8,
              child: Text(
                car['name'] ?? 'Unknown',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Positioned(
              top: 4, right: 4,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.edit, size: 14, color: Colors.white),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildCompareRow(String label, dynamic val1, dynamic val2, {bool isLowerBetter = false, bool isHigherBetter = false}) {
    if (val1 == null && val2 == null) return const SizedBox.shrink();

    String strVal1 = val1?.toString() ?? '-';
    String strVal2 = val2?.toString() ?? '-';

    if (label == 'Price') {
      if (val1 is num) strVal1 = NumberFormat.compact().format(val1);
      if (val2 is num) strVal2 = NumberFormat.compact().format(val2);
    }

    bool car1Wins = false;
    bool car2Wins = false;

    if (val1 is num && val2 is num) {
      if (isLowerBetter) {
        car1Wins = val1 < val2;
        car2Wins = val2 < val1;
      } else if (isHigherBetter) {
        car1Wins = val1 > val2;
        car2Wins = val2 > val1;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Text(label.toUpperCase(), style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
          ),
          const Divider(height: 1, color: AppColors.border),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: car1Wins ? AppColors.success.withValues(alpha: 0.1) : null,
                    borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(12)),
                  ),
                  child: Center(child: Text(strVal1, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: car1Wins ? AppColors.success : AppColors.textPrimary))),
                ),
              ),
              Container(width: 1, color: AppColors.border, height: 40),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: car2Wins ? AppColors.success.withValues(alpha: 0.1) : null,
                    borderRadius: const BorderRadius.only(bottomRight: Radius.circular(12)),
                  ),
                  child: Center(child: Text(strVal2, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: car2Wins ? AppColors.success : AppColors.textPrimary))),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CarSelectorSheet extends StatelessWidget {
  final List<dynamic> cars;
  final dynamic currentCar1;
  final dynamic currentCar2;

  const _CarSelectorSheet({required this.cars, this.currentCar1, this.currentCar2});

  @override
  Widget build(BuildContext context) {
    // Filter out the cars that are already selected in the other slot
    final availableCars = cars.where((c) {
      final cId = c['id'];
      final id1 = currentCar1?['id'];
      final id2 = currentCar2?['id'];
      return cId != id1 && cId != id2;
    }).toList();

    return Container(
      padding: const EdgeInsets.only(top: 16, bottom: 24),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Select a Car', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: availableCars.length,
              itemBuilder: (context, i) {
                final car = availableCars[i];
                return ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: car['imageUrl'] ?? '',
                      width: 50, height: 50, fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(color: AppColors.background, child: const Icon(Icons.directions_car)),
                    ),
                  ),
                  title: Text(car['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('PKR ${NumberFormat.compact().format(car['price'] ?? 0)}'),
                  onTap: () => Navigator.pop(context, car),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}