import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../services/api_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/responsive.dart';

class FuelPriceWidget extends StatefulWidget {
  const FuelPriceWidget({super.key});
  @override
  State<FuelPriceWidget> createState() => _FuelPriceWidgetState();
}

class _FuelPriceWidgetState extends State<FuelPriceWidget> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    // Fetch live prices automatically on load
    _future = context.read<ApiService>().getLiveFuelPrices();
  }

  void _refresh() {
    setState(() {
      // Refresh with the live API
      _future = context.read<ApiService>().getLiveFuelPrices();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(),
        const SizedBox(height: 10),
        FutureBuilder<List<dynamic>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return _skeleton();
            }
            if (snap.hasError || (snap.data?.isEmpty ?? true)) {
              return _errorCard();
            }
            return _list(snap.data!);
          },
        ),
      ],
    );
  }

  Widget _header() {
    return const Row(
      children: [
        Text('⛽', style: TextStyle(fontSize: 16)),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Live Fuel Prices',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        _LivePill(),
      ],
    );
  }

  Widget _list(List<dynamic> prices) {
    return LayoutBuilder(
      builder: (context, c) {
        final cardWidth = (c.maxWidth * 0.42).clamp(128.0, 168.0);
        final cardHeight = cardWidth * 0.86;

        return SizedBox(
          height: cardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: prices.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => SizedBox(
              width: cardWidth,
              child: _FuelCard(data: prices[i]),
            ),
          ),
        );
      },
    );
  }

  Widget _skeleton() {
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth * 0.42).clamp(128.0, 168.0);
        return SizedBox(
          height: w * 0.86,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, __) => Container(
              width: w,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _errorCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: AppColors.textMuted, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Fuel prices load nahi ho sakin.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh, color: AppColors.yellow, size: 20),
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            tooltip: 'Retry',
          ),
        ],
      ),
    );
  }
}

class _LivePill extends StatelessWidget {
  const _LivePill();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PulseDot(),
          SizedBox(width: 6),
          Text(
            'LIVE',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.success,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 1))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.4, end: 1).animate(_c),
      child: Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(
          color: AppColors.success,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _FuelCard extends StatelessWidget {
  final dynamic data;
  const _FuelCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final name = (data['name'] ?? data['type'] ?? 'Fuel').toString();
    final rawPrice = data['price'] ?? data['rate'] ?? 0;
    final change = data['change'];

    final formatted = rawPrice is num
        ? 'Rs ${rawPrice.toStringAsFixed(2)}'
        : 'Rs $rawPrice';

    final isUp   = change is num && change > 0;
    final isDown = change is num && change < 0;
    final changeColor = isUp
        ? AppColors.danger
        : isDown
        ? AppColors.success
        : AppColors.textMuted;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _emoji(name),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatted,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.yellow,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            change == null ? 'Per litre' : _changeLabel(change),
            style: TextStyle(fontSize: 10, color: changeColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _emoji(String n) {
    final l = n.toLowerCase();
    if (l.contains('diesel')) return const Text('🚛', style: TextStyle(fontSize: 14));
    if (l.contains('octane')) return const Text('⚡', style: TextStyle(fontSize: 14));
    return const Text('⛽', style: TextStyle(fontSize: 14));
  }

  String _changeLabel(dynamic c) {
    if (c is num) {
      final sign = c > 0 ? '+' : '';
      return '$sign${c.toStringAsFixed(2)} since last week';
    }
    return 'Per litre';
  }
}