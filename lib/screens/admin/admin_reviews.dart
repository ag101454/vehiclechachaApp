import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // <-- Added to handle Timestamp safely

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_error_view.dart';

class AdminReviews extends StatefulWidget {
  const AdminReviews({super.key});
  @override
  State<AdminReviews> createState() => _AdminReviewsState();
}

class _AdminReviewsState extends State<AdminReviews> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<ApiService>().getAllReviews();
  }

  Future<void> _deleteReview(String carId, String reviewId) async {
    try {
      await context.read<ApiService>().deleteReview(carId, reviewId);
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
      appBar: AppBar(title: const Text('Manage Reviews')),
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
                return AppErrorView(
                    error: "Check Firestore Index. Go to terminal for the link.",
                    onRetry: () => setState(_load)
                );
              }

              final reviews = snap.data ?? [];
              if (reviews.isEmpty) {
                return const Center(
                  child: Text('No reviews found.', style: TextStyle(color: AppColors.textMuted)),
                );
              }

              return ListView.separated(
                padding: context.pagePadding,
                itemCount: reviews.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final r = reviews[i];

                  // Safely format the date
                  String dateStr = 'Just now';
                  if (r['createdAt'] != null) {
                    try {
                      if (r['createdAt'] is Timestamp) {
                        dateStr = DateFormat('MMM d, yyyy • h:mm a').format((r['createdAt'] as Timestamp).toDate());
                      } else {
                        dateStr = DateFormat('MMM d, yyyy • h:mm a').format(DateTime.parse(r['createdAt'].toString()));
                      }
                    } catch (e) {
                      dateStr = 'Unknown date';
                    }
                  }

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Row (User Name & Delete Button)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppColors.yellow.withValues(alpha: 0.2),
                                  child: Text(
                                    (r['userName'] ?? 'U').toString().substring(0, 1).toUpperCase(),
                                    style: const TextStyle(color: AppColors.yellow, fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  r['userName'] ?? 'Anonymous',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                              ],
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    backgroundColor: AppColors.card,
                                    title: const Text('Delete Review?'),
                                    content: const Text('Are you sure you want to remove this review?'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  _deleteReview(r['carId'], r['id']);
                                }
                              },
                            ),
                          ],
                        ),

                        // Rating & Date Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: List.generate(5, (star) => Icon(
                                star < (r['rating'] ?? 0) ? Icons.star : Icons.star_border,
                                size: 16, color: AppColors.yellow,
                              )),
                            ),
                            Text(dateStr, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Review Text
                        Text(
                          '"${r['text'] ?? ''}"',
                          style: const TextStyle(fontSize: 13, height: 1.4, fontStyle: FontStyle.italic),
                        ),

                        const Divider(height: 24),

                        // Car ID Reference (to know which car this belongs to)
                        Row(
                          children: [
                            const Icon(Icons.directions_car, size: 14, color: AppColors.textMuted),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Car ID: ${r['carId'] ?? 'Unknown'}',
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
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