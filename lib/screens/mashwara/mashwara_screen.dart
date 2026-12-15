import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';

class MashwaraScreen extends StatefulWidget {
  const MashwaraScreen({super.key});
  @override
  State<MashwaraScreen> createState() => _MashwaraScreenState();
}

class _MashwaraScreenState extends State<MashwaraScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();

  // Dropdown state
  String? _selectedBudget;
  final List<String> _budgetOptions = [
    'Under 20 Lacs',
    '20 - 30 Lacs',
    '30 - 40 Lacs',
    '40 - 50 Lacs',
    '50 - 70 Lacs',
    '70 Lacs - 1 Crore',
    '1 Crore+',
  ];

  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBudget == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a budget'), backgroundColor: AppColors.danger),
      );
      return;
    }

    setState(() => _loading = true);

    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final budget = _selectedBudget!; // Using the selected dropdown value
    final message = _messageCtrl.text.trim();

    try {
      // 1. Save to Firestore
      await context.read<ApiService>().submitMashwara(
        name: name,
        phone: phone,
        budget: budget,
        message: message,
      );

      // 2. Format the phone number for WhatsApp
      String formattedUserPhone = phone;
      if (formattedUserPhone.startsWith('0')) {
        formattedUserPhone = '92${formattedUserPhone.substring(1)}';
      }

      // 3. Create the WhatsApp message
      final waMessage = Uri.encodeComponent(
          "Assalam o Alaikum Chacha! 👋\n\n"
              "I need your advice on buying a car.\n\n"
              "👤 *Name:* $name\n"
              "📱 *My WhatsApp:* $formattedUserPhone\n"
              "💰 *Budget:* $budget\n"
              "📝 *Details:* $message\n\n"
              "Please let me know when you are free to discuss."
      );

      // 4. Launch WhatsApp
      final waUrl = Uri.parse('https://wa.me/923407146871?text=$waMessage');

      if (!await launchUrl(waUrl, mode: LaunchMode.externalApplication)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open WhatsApp. Please make sure it is installed.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }

      // 5. Clear form
      if (mounted) {
        _formKey.currentState!.reset();
        _nameCtrl.clear();
        _phoneCtrl.clear();
        _messageCtrl.clear();
        setState(() => _selectedBudget = null);
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chacha Ka Mashwara')),
      body: SingleChildScrollView(
        child: ResponsiveContent(
          child: Padding(
            padding: context.pagePadding,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.yellow.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.yellow.withValues(alpha: 0.3)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.support_agent, color: AppColors.yellow, size: 32),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Confused between two cars? Get 1-on-1 personalised advice from Chacha himself. Fill the form below.',
                            style: TextStyle(color: AppColors.textPrimary, fontSize: 13, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  TextFormField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Your Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number (WhatsApp)',
                      hintText: 'e.g., 03001234567',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (v) => v == null || v.trim().length < 10 ? 'Enter a valid phone number' : null,
                  ),
                  const SizedBox(height: 16),

                  // --- THE NEW BUDGET DROPDOWN ---
                  DropdownButtonFormField<String>(
                    initialValue: _selectedBudget,
                    decoration: const InputDecoration(
                      labelText: 'Your Budget',
                      prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                    ),
                    hint: const Text('Select your budget range'),
                    dropdownColor: AppColors.card,
                    items: _budgetOptions.map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value, style: const TextStyle(color: AppColors.textPrimary)),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      setState(() => _selectedBudget = newValue);
                    },
                    validator: (value) => value == null ? 'Please select a budget' : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _messageCtrl,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'What do you need help with?',
                      hintText: 'e.g., Should I buy a Corolla or Civic in this budget?',
                      alignLabelWithHint: true,
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Message is required' : null,
                  ),
                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _loading ? null : _submit,
                      icon: _loading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                          : const Icon(Icons.chat_bubble_outline),
                      label: Text(_loading ? 'Submitting...' : 'Submit & Chat on WhatsApp'),
                      style: ElevatedButton.styleFrom(
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}