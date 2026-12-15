import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../theme/app_theme.dart';

class NamePromptSheet extends StatefulWidget {
  const NamePromptSheet({super.key});

  @override
  State<NamePromptSheet> createState() => _NamePromptSheetState();
}

class _NamePromptSheetState extends State<NamePromptSheet> {
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  bool _loading = false;

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _cityCtrl.text.trim().isEmpty) return;
    setState(() => _loading = true);

    await context.read<UserProvider>().setDisplayName(
        _nameCtrl.text.trim(),
        _cityCtrl.text.trim()
    );

    await context.read<UserProvider>().setHasSeenChatPrompt();

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
        left: 20, right: 20, top: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Welcome to the Community! 👋', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Please introduce yourself before joining the chat.', style: TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 24),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Your Name',
              hintText: 'e.g., Ali',
              prefixIcon: Icon(Icons.person),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _cityCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Your City',
              hintText: 'e.g., Lahore',
              prefixIcon: Icon(Icons.location_city),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _loading ? null : _save,
              child: _loading ? const CircularProgressIndicator(color: Colors.black) : const Text('Join Chat'),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}