import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_error_view.dart';

class AdminMashwara extends StatefulWidget {
  const AdminMashwara({super.key});
  @override
  State<AdminMashwara> createState() => _AdminMashwaraState();
}

class _AdminMashwaraState extends State<AdminMashwara> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<ApiService>().getMashwaraRequests();
  }

  Future<void> _delete(String id) async {
    try {
      await context.read<ApiService>().deleteMashwaraRequest(id);
      if (mounted) setState(_load);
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
      appBar: AppBar(title: const Text('Mashwara Requests')),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(_load);
            await _future;
          },
          color: AppColors.yellow,
          backgroundColor: AppColors.card,
          child: FutureBuilder<List<dynamic>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: AppColors.yellow));
              }
              if (snap.hasError) {
                return AppErrorView(error: snap.error, onRetry: () => setState(_load));
              }

              final leads = snap.data ?? [];
              if (leads.isEmpty) {
                return const Center(child: Text('No requests yet.', style: TextStyle(color: AppColors.textMuted)));
              }

              return ListView.separated(
                padding: context.pagePadding,
                itemCount: leads.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final lead = leads[i];

                  // Format the Firestore Timestamp
                  String dateStr = 'Just now';
                  if (lead['createdAt'] != null) {
                    final date = (lead['createdAt'] as dynamic).toDate();
                    dateStr = DateFormat('MMM d, h:mm a').format(date);
                  }

                  return Dismissible(
                    key: Key(lead['id']),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      color: AppColors.danger,
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) => _delete(lead['id']),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                lead['name'] ?? 'Unknown',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              Text(dateStr, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.phone, size: 14, color: AppColors.textMuted),
                              const SizedBox(width: 4),
                              Text(lead['phone'] ?? '', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                              const SizedBox(width: 16),
                              const Icon(Icons.account_balance_wallet, size: 14, color: AppColors.yellow),
                              const SizedBox(width: 4),
                              Text(lead['budget'] ?? '', style: const TextStyle(color: AppColors.yellow, fontSize: 13, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '"${lead['message']}"',
                              style: const TextStyle(fontSize: 13, height: 1.4),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                final phone = lead['phone']?.toString() ?? '';
                                final cleanPhone = phone.startsWith('0') ? '92${phone.substring(1)}' : phone;
                                final url = Uri.parse('https://wa.me/$cleanPhone');
                                if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open WhatsApp.')));
                                  }
                                }
                              },
                              icon: const Icon(Icons.chat, size: 18),
                              label: const Text('Reply on WhatsApp'),
                            ),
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
      ),
    );
  }
}