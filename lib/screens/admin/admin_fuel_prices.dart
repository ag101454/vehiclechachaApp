import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

class AdminFuelPrices extends StatefulWidget {
  const AdminFuelPrices({super.key});
  @override
  State<AdminFuelPrices> createState() => _AdminFuelPricesState();
}

class _AdminFuelPricesState extends State<AdminFuelPrices> {
  final _petrolCtrl = TextEditingController();
  final _dieselCtrl = TextEditingController();
  final _octaneCtrl = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentPrices();
  }

  Future<void> _loadCurrentPrices() async {
    final snapshot = await FirebaseFirestore.instance.collection('fuel_prices').get();
    for (var doc in snapshot.docs) {
      if (doc.id == 'petrol') _petrolCtrl.text = doc['price'].toString();
      if (doc.id == 'diesel') _dieselCtrl.text = doc['price'].toString();
      if (doc.id == 'high_octane') _octaneCtrl.text = doc['price'].toString();
    }
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    final batch = FirebaseFirestore.instance.batch();

    final petrolRef = FirebaseFirestore.instance.collection('fuel_prices').doc('petrol');
    batch.set(petrolRef, {'name': 'Petrol', 'price': double.tryParse(_petrolCtrl.text) ?? 0, 'updatedAt': FieldValue.serverTimestamp()});

    final dieselRef = FirebaseFirestore.instance.collection('fuel_prices').doc('diesel');
    batch.set(dieselRef, {'name': 'Diesel', 'price': double.tryParse(_dieselCtrl.text) ?? 0, 'updatedAt': FieldValue.serverTimestamp()});

    final octaneRef = FirebaseFirestore.instance.collection('fuel_prices').doc('high_octane');
    batch.set(octaneRef, {'name': 'High Octane', 'price': double.tryParse(_octaneCtrl.text) ?? 0, 'updatedAt': FieldValue.serverTimestamp()});

    try {
      await batch.commit();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fuel prices updated!'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Update Fuel Prices')),
      body: ResponsiveContent(
        child: SingleChildScrollView(
          padding: context.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Enter the latest OGRA rates (PKR/Litre)', style: TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 24),
              TextField(
                controller: _petrolCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Petrol Price', prefixIcon: Icon(Icons.local_gas_station)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _dieselCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Diesel Price', prefixIcon: Icon(Icons.local_shipping)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _octaneCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'High Octane Price', prefixIcon: Icon(Icons.speed)),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _loading ? null : _save,
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.black)
                      : const Text('Update Live Prices'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}