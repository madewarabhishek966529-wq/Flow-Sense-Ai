import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass_card.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runs = [
      {
        'date': '2026-08-16 22:40',
        'project': 'ShopEase E-Commerce Checkout',
        'score': '78%',
        'frictions': '3 High Friction Points',
        'status': 'Completed',
      },
      {
        'date': '2026-08-15 14:12',
        'project': 'CloudSync SaaS Onboarding',
        'score': '91%',
        'frictions': '1 Low Friction Point',
        'status': 'Completed',
      },
      {
        'date': '2026-08-12 09:30',
        'project': 'FinTech Mobile Wallet Transfer',
        'score': '84%',
        'frictions': '2 Medium Friction Points',
        'status': 'Completed',
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analysis History & Logs'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: runs.length,
        separatorBuilder: (ctx, idx) => const SizedBox(height: 12),
        itemBuilder: (ctx, idx) {
          final run = runs[idx];
          return GlassCard(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.primaryCyan.withAlpha(30), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.history_toggle_off, color: AppColors.primaryCyan),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(run['project']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 4),
                      Text('${run['date']} | ${run['frictions']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(run['score']!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.successGreen)),
                    const Text('UX Score', style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
