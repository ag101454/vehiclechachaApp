import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppErrorView extends StatelessWidget {
  final Object? error;
  final VoidCallback? onRetry;
  final bool inline;

  const AppErrorView({
    super.key,
    this.error,
    this.onRetry,
    this.inline = false,
  });

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.textMuted),
          const SizedBox(height: 16),
          const Text(
            'Chacha ko internet nahi mil raha',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            error?.toString() ?? 'Kuch masla ho gaya. Dobara try karein.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ],
      ),
    );

    if (inline) return Center(child: body);
    return Scaffold(
      appBar: AppBar(title: const Text('Oops')),
      body: Center(child: body),
    );
  }
}