import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

class AdminVehicleForm extends StatefulWidget {
  final Map<String, dynamic>? vehicle;
  const AdminVehicleForm({super.key, this.vehicle});

  @override
  State<AdminVehicleForm> createState() => _AdminVehicleFormState();
}

class _AdminVehicleFormState extends State<AdminVehicleForm> {
  final _formKey = GlobalKey<FormState>();

  // Basic Info
  final _brandCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _oldPriceCtrl = TextEditingController();
  final _engineCtrl = TextEditingController();
  final _fuelEconCtrl = TextEditingController();
  final _seatsCtrl = TextEditingController();
  final _hpCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String _bodyType = 'Sedan';
  String _transmission = 'Manual';
  String _fuelType = 'Petrol';
  bool _isPopular = false;
  bool _isAvailable = true;

  // Pros & Cons
  final List<String> _pros = [];
  final List<String> _cons = [];
  final _proCtrl = TextEditingController();
  final _conCtrl = TextEditingController();

  // Images
  final List<Uint8List> _imageBytes = [];
  final List<String> _imageUrls = [];

  // Features (Simplified for UI)
  final Map<String, List<String>> _features = {
    'Safety': ['Airbags', 'ABS', 'Traction Control', 'Parking Sensors', 'Rear Camera'],
    'Exterior': ['Sunroof', 'Alloy Wheels', 'Fog Lights', 'LED Headlights'],
    'Infotainment': ['Touchscreen', 'Apple CarPlay', 'Android Auto', 'Bluetooth', 'Premium Audio'],
    'Comfort': ['Cruise Control', 'Climate Control', 'Leather Seats', 'Push Start', 'Keyless Entry'],
  };
  final Set<String> _selectedFeatures = {};

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.vehicle != null) {
      final v = widget.vehicle!;
      _brandCtrl.text = v['brand'] ?? '';
      _modelCtrl.text = v['name'] ?? ''; // Assuming 'name' stores Model
      _priceCtrl.text = v['price']?.toString() ?? '';
      _oldPriceCtrl.text = v['oldPrice']?.toString() ?? '';
      _engineCtrl.text = v['engine'] ?? '';
      _fuelEconCtrl.text = v['fuelEconomy'] ?? '';
      _seatsCtrl.text = v['seats']?.toString() ?? '';
      _hpCtrl.text = v['horsepower']?.toString() ?? '';
      _yearCtrl.text = v['launchYear']?.toString() ?? '';
      _descCtrl.text = v['description'] ?? '';
      _bodyType = v['bodyType'] ?? 'Sedan';
      _transmission = v['transmission'] ?? 'Manual';
      _fuelType = v['fuelType'] ?? 'Petrol';
      _isPopular = v['isPopular'] == true;
      _isAvailable = v['isAvailable'] != false;

      if (v['imageUrls'] != null) {
        _imageUrls.addAll(List<String>.from(v['imageUrls']));
      }
      if (v['pros'] != null) _pros.addAll(List<String>.from(v['pros']));
      if (v['cons'] != null) _cons.addAll(List<String>.from(v['cons']));
      if (v['features'] != null) _selectedFeatures.addAll(List<String>.from(v['features']));
    }
  }

  Future<void> _pickImage(int index) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 60); // Compressed
    if (file == null) return;

    final bytes = await file.readAsBytes();
    setState(() {
      if (_imageBytes.length > index) {
        _imageBytes[index] = bytes;
      } else {
        _imageBytes.add(bytes);
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imageBytes.isEmpty && _imageUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add at least one image.')));
      return;
    }

    setState(() => _loading = true);

    try {
      final api = context.read<ApiService>();

      // 1. Upload Images to Firebase Storage
      List<String> finalImages = List.from(_imageUrls);
      for (int i = 0; i < _imageBytes.length; i++) {
        final url = await api.uploadImage(_imageBytes[i], '${DateTime.now().millisecondsSinceEpoch}_$i.jpg');
        finalImages.add(url);
      }

      // 2. Prepare Data
      final data = {
        'brand': _brandCtrl.text.trim(),
        'name': _modelCtrl.text.trim(), // Full name for UI
        'model': _modelCtrl.text.trim(),
        'bodyType': _bodyType,
        'price': int.tryParse(_priceCtrl.text) ?? 0,
        'oldPrice': int.tryParse(_oldPriceCtrl.text),
        'engine': _engineCtrl.text.trim(),
        'transmission': _transmission,
        'fuelType': _fuelType,
        'fuelEconomy': _fuelEconCtrl.text.trim(),
        'seats': int.tryParse(_seatsCtrl.text) ?? 5,
        'horsepower': int.tryParse(_hpCtrl.text) ?? 0,
        'launchYear': int.tryParse(_yearCtrl.text) ?? 2024,
        'description': _descCtrl.text.trim(),
        'isPopular': _isPopular,
        'isAvailable': _isAvailable,
        'imageUrls': finalImages,
        'imageUrl': finalImages.isNotEmpty ? finalImages.first : '', // Main image for home screen
        'pros': _pros,
        'cons': _cons,
        'features': _selectedFeatures.toList(),
      };

      // 3. Save to Firestore
      if (widget.vehicle == null) {
        await api.createVehicle(data);
      } else {
        await api.updateVehicle(widget.vehicle!['id'].toString(), data);
      }

      if (mounted) Navigator.pop(context, true);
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
      appBar: AppBar(
        title: Text(widget.vehicle == null ? 'Add New Vehicle' : 'Edit Vehicle'),
        actions: [
          TextButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save', style: TextStyle(color: AppColors.yellow, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: ResponsiveContent(
        child: SingleChildScrollView(
          padding: context.pagePadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── IMAGES ──
                const Text('Vehicle Images (Max 3)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Row(
                  children: List.generate(3, (index) {
                    final hasBytes = _imageBytes.length > index;
                    final hasUrl = _imageUrls.length > index;

                    return Expanded(
                      child: GestureDetector(
                        onTap: () => _pickImage(index),
                        child: Container(
                          height: 100,
                          margin: EdgeInsets.only(right: index < 2 ? 8 : 0),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                            image: hasBytes
                                ? DecorationImage(image: MemoryImage(_imageBytes[index]), fit: BoxFit.cover)
                                : hasUrl
                                ? DecorationImage(image: NetworkImage(_imageUrls[index]), fit: BoxFit.cover)
                                : null,
                          ),
                          child: (!hasBytes && !hasUrl)
                              ? const Icon(Icons.add_a_photo, color: AppColors.textMuted)
                              : null,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 24),

                // ── BASIC INFO ──
                const Text('Basic Information', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextFormField(controller: _brandCtrl, decoration: const InputDecoration(labelText: 'Brand *', hintText: 'e.g., Toyota'), validator: (v) => v!.isEmpty ? 'Required' : null)),
                    const SizedBox(width: 12),
                    Expanded(child: TextFormField(controller: _modelCtrl, decoration: const InputDecoration(labelText: 'Model Name *', hintText: 'e.g., Corolla'), validator: (v) => v!.isEmpty ? 'Required' : null)),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _bodyType,
                  decoration: const InputDecoration(labelText: 'Body Type'),
                  items: ['Sedan', 'SUV', 'Hatchback', 'Crossover', 'Pickup'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setState(() => _bodyType = v!),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextFormField(controller: _priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price (PKR) *'), validator: (v) => v!.isEmpty ? 'Required' : null)),
                    const SizedBox(width: 12),
                    Expanded(child: TextFormField(controller: _oldPriceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Old Price (Optional)'))),
                  ],
                ),

                // ── SPECS ──
                const SizedBox(height: 24),
                const Text('Specifications', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                TextFormField(controller: _engineCtrl, decoration: const InputDecoration(labelText: 'Engine', hintText: 'e.g., 1.8L 4-Cylinder')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: DropdownButtonFormField<String>(initialValue: _transmission, decoration: const InputDecoration(labelText: 'Transmission'), items: ['Manual', 'Automatic', 'CVT'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => _transmission = v!))),
                    const SizedBox(width: 12),
                    Expanded(child: DropdownButtonFormField<String>(initialValue: _fuelType, decoration: const InputDecoration(labelText: 'Fuel Type'), items: ['Petrol', 'Diesel', 'Hybrid', 'Electric'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => _fuelType = v!))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextFormField(controller: _fuelEconCtrl, decoration: const InputDecoration(labelText: 'Fuel Economy', hintText: 'e.g., 12-14'))),
                    const SizedBox(width: 12),
                    Expanded(child: TextFormField(controller: _seatsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Seats', hintText: '5'))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextFormField(controller: _hpCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Horsepower', hintText: 'e.g., 138'))),
                    const SizedBox(width: 12),
                    Expanded(child: TextFormField(controller: _yearCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Launch Year', hintText: 'e.g., 2024'))),
                  ],
                ),

                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('Mark as Popular'),
                  value: _isPopular,
                  activeThumbColor: AppColors.yellow,
                  onChanged: (v) => setState(() => _isPopular = v),
                ),
                SwitchListTile(
                  title: const Text('Available'),
                  value: _isAvailable,
                  activeThumbColor: AppColors.yellow,
                  onChanged: (v) => setState(() => _isAvailable = v),
                ),

                // ── DESCRIPTION ──
                const SizedBox(height: 24),
                const Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Describe the vehicle...'),
                ),

                // ── FEATURES ──
                const SizedBox(height: 24),
                const Text('Vehicle Features', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                ..._features.entries.map((entry) {
                  return ExpansionTile(
                    title: Text(entry.key, style: const TextStyle(fontSize: 14)),
                    subtitle: Text('${entry.value.where((f) => _selectedFeatures.contains(f)).length} selected', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    children: entry.value.map((feature) {
                      return CheckboxListTile(
                        title: Text(feature, style: const TextStyle(fontSize: 13)),
                        value: _selectedFeatures.contains(feature),
                        activeColor: AppColors.yellow,
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _selectedFeatures.add(feature);
                            } else {
                              _selectedFeatures.remove(feature);
                            }
                          });
                        },
                      );
                    }).toList(),
                  );
                }),

                // ── PROS & CONS ──
                const SizedBox(height: 24),
                const Text('Pros', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _proCtrl, decoration: const InputDecoration(hintText: 'Add a pro...'))),
                    IconButton(onPressed: () {
                      if (_proCtrl.text.isNotEmpty) {
                        setState(() { _pros.add(_proCtrl.text); _proCtrl.clear(); });
                      }
                    }, icon: const Icon(Icons.add_circle, color: AppColors.yellow)),
                  ],
                ),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: _pros.map((p) => Chip(label: Text(p), onDeleted: () => setState(() => _pros.remove(p)))).toList(),
                ),

                const SizedBox(height: 24),
                const Text('Cons', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _conCtrl, decoration: const InputDecoration(hintText: 'Add a con...'))),
                    IconButton(onPressed: () {
                      if (_conCtrl.text.isNotEmpty) {
                        setState(() { _cons.add(_conCtrl.text); _conCtrl.clear(); });
                      }
                    }, icon: const Icon(Icons.add_circle, color: AppColors.yellow)),
                  ],
                ),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: _cons.map((c) => Chip(label: Text(c), onDeleted: () => setState(() => _cons.remove(c)))).toList(),
                ),

                const SizedBox(height: 60),
              ],
            ),
          ),
        ),
      ),
    );
  }
}