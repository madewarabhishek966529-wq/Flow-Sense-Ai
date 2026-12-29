import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../repositories/auth_repository.dart';
import '../../widgets/empty_and_skeleton.dart';
import '../../widgets/glass_card.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final mm = local.month.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$mm-$dd $hh:$min';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firestore = ref.watch(firestoreServiceProvider);
    final runs = firestore.analysisHistory;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analysis History & Logs'),
      ),
      body: runs.isEmpty
          ? EmptyStateView(
              icon: Icons.history_toggle_off,
              title: 'No analysis runs recorded yet',
              description:
                  'Upload screens to a project or update flow routes to record real UX analysis runs.',
              actionLabel: 'Go to Projects',
              actionIcon: Icons.folder_outlined,
              onAction: () => context.go('/projects'),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: runs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (ctx, idx) {
                final run = runs[idx];
                return GlassCard(
                  onTap: () {
                    if (firestore.getProjectById(run.projectId) != null) {
                      firestore.selectProject(run.projectId);
                      context.push('/analysis?projectId=${run.projectId}');
                    }
                  },
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryCyan.withAlpha(30),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.history_toggle_off, color: AppColors.primaryCyan),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              run.projectName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_formatTimestamp(run.analyzedAt)} | ${run.screenCount} screens | ${run.frictionCount} friction(s)',
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${run.overallUxScore.toInt()}%',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: run.overallUxScore >= 80
                                  ? AppColors.successGreen
                                  : AppColors.warningOrange,
                            ),
                          ),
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
