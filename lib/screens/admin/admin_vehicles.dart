import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_error_view.dart';
import 'admin_vehicle_form.dart';

class AdminVehicles extends StatefulWidget {
  const AdminVehicles({super.key});
  @override
  State<AdminVehicles> createState() => _AdminVehiclesState();
}

class _AdminVehiclesState extends State<AdminVehicles> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<ApiService>().getVehicles();
  }

  Future<void> _deleteVehicle(String id, String name) async {
    // 1. Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Delete Vehicle?'),
        content: Text('Are you sure you want to delete the $name? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // 2. Delete from Firestore
    try {
      await context.read<ApiService>().deleteVehicle(id);
      if (mounted) {
        setState(_load);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vehicle deleted successfully'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Vehicles')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.yellow,
        foregroundColor: Colors.black,
        onPressed: () async {
          final added = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminVehicleForm()),
          );
          if (added == true) setState(_load);
        },
        child: const Icon(Icons.add),
      ),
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

            final vehicles = snap.data ?? [];
            if (vehicles.isEmpty) {
              return const Center(
                child: Text('No vehicles found.\nTap + to add one.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
              );
            }

            return ListView.builder(
              padding: context.pagePadding,
              itemCount: vehicles.length,
              itemBuilder: (context, i) {
                final v = vehicles[i];
                final id = v['id'].toString();
                final name = v['name'] ?? 'Unknown Vehicle';
                final price = v['price'];
                final imageUrl = v['imageUrl']?.toString() ?? '';

                // Format price
                final formattedPrice = price is num
                    ? 'PKR ${NumberFormat('#,##0').format(price)}'
                    : 'PKR $price';

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(8),
                    leading: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: AppColors.background,
                      ),
                      child: imageUrl.isNotEmpty
                          ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => const Icon(Icons.directions_car, color: AppColors.textMuted),
                        ),
                      )
                          : const Icon(Icons.directions_car, color: AppColors.textMuted),
                    ),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    subtitle: Text(
                      formattedPrice,
                      style: const TextStyle(color: AppColors.yellow, fontWeight: FontWeight.w700),
                    ),

                    // EXPLICIT EDIT & DELETE BUTTONS
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: AppColors.yellow),
                          onPressed: () async {
                            final updated = await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => AdminVehicleForm(vehicle: v)),
                            );
                            if (updated == true) setState(_load);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: AppColors.danger),
                          onPressed: () => _deleteVehicle(id, name),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}