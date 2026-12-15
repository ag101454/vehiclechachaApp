import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/section_header.dart';
import '../../widgets/app_error_view.dart';
import '../../widgets/app_loading_view.dart';
import '../cars/car_detail_screen.dart';
import '../cars/find_my_car_screen.dart';

import 'widgets/hero.dart';
import 'widgets/fuel_price_widget.dart';
import 'widgets/quick_actions.dart';
import 'widgets/popular_cars.dart';
import 'widgets/brand_grid.dart';
import 'widgets/mashwara_banner.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<dynamic>> _popularCars;
  late Future<List<dynamic>> _brands;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final api = context.read<ApiService>();
    _popularCars = api.getVehicles(isPopular: true).catchError((e) => []);
    _brands = api.getDynamicBrands().catchError((e) => []);
  }

  Future<void> _onRefresh() async {
    setState(_reload);
    await Future.wait([_popularCars, _brands]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Removed backgroundColor: Colors.transparent
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppColors.yellow,
          backgroundColor: AppColors.card,
          child: ResponsiveContent(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: context.pagePadding,
              children: [
                const HomeHero(),
                const SizedBox(height: 16),
                _buildWelcomeBanner(),
                const SizedBox(height: 20),
                const FuelPriceWidget(),
                const SizedBox(height: 24),
                QuickActions(
                  onFindCar: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const FindMyCarScreen()),
                    );
                  },
                  onGroupChat: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Group Chat tab mein jayen 👇')),
                    );
                  },
                ),
                const SizedBox(height: 24),
                const SectionHeader(title: 'Popular Cars'),
                _buildPopularCars(),
                const SizedBox(height: 24),
                const SectionHeader(title: 'Explore Brands'),
                _buildBrands(),
                const SizedBox(height: 24),
                const MashwaraBanner(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card, // <-- Restored solid color
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Find Your Dream Car',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Explore the latest models, specs, and prices in Pakistan.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const FindMyCarScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.yellow,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    minimumSize: Size.zero,
                  ),
                  child: const Text('Browse Cars', style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: AppColors.yellow.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.directions_car_rounded, color: AppColors.yellow, size: 36),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopularCars() {
    return FutureBuilder<List<dynamic>>(
      future: _popularCars,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const AppLoadingView(lines: 1);
        }
        return PopularCars(
          cars: snap.data ?? const [],
          onTap: (car) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CarDetailScreen(car: car)),
            );
          },
        );
      },
    );
  }

  Widget _buildBrands() {
    return FutureBuilder<List<dynamic>>(
      future: _brands,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const AppLoadingView(lines: 1);
        }
        return BrandGrid(brands: snap.data ?? const []);
      },
    );
  }
}