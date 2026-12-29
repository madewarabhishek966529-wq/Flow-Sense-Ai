import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/score_gauge.dart';
import '../../repositories/auth_repository.dart';
import '../../services/report_service.dart';

class ProjectDetailScreen extends ConsumerWidget {
  final String projectId;

  const ProjectDetailScreen({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firestore = ref.watch(firestoreServiceProvider);
    final project = firestore.projects.firstWhere(
      (p) => p.id == projectId,
      orElse: () => firestore.projects.first,
    );

    final screens = firestore.getScreensForProject(project.id);
    final edges = firestore.getEdgesForProject(project.id);
    final analysis = firestore.getAnalysisForProject(project.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(project.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share PDF Audit',
            onPressed: () {
              if (analysis != null) {
                ReportService.sharePdfReport(project: project, analysis: analysis);
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Project Header Banner
            GlassCard(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primaryCyan.withAlpha(30),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                project.platformType,
                                style: const TextStyle(color: AppColors.primaryCyan, fontWeight: FontWeight.bold, fontSize: 11),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Status: ${project.status}',
                              style: const TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(project.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(project.description, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => context.push('/flow-builder/${project.id}'),
                              icon: const Icon(Icons.account_tree),
                              label: const Text('Open Interactive Flow Builder'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryCyan,
                                foregroundColor: Colors.black,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => context.push('/upload?projectId=${project.id}'),
                              icon: const Icon(Icons.add_photo_alternate_outlined),
                              label: const Text('Add Screenshots'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => context.push('/heatmaps/${project.id}'),
                              icon: const Icon(Icons.map_outlined),
                              label: const Text('View Heatmaps'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  ScoreGauge(score: project.overallUxScore, size: 100),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Reconstructed Flow Overview
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Reconstructed Screen Flow (${screens.length} Screens)',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () => context.push('/flow-builder/${project.id}'),
                  child: const Text('Edit Transitions'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Screen Cards Horizontal Carousel
            SizedBox(
              height: 180,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: screens.length,
                separatorBuilder: (ctx, idx) => Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.arrow_forward_rounded, color: AppColors.primaryCyan, size: 20),
                        if (idx < edges.length)
                          Text(
                            edges[idx].actionLabel,
                            style: const TextStyle(fontSize: 9, color: Colors.grey),
                          ),
                      ],
                    ),
                  ),
                ),
                itemBuilder: (ctx, idx) {
                  final s = screens[idx];
                  return Container(
                    width: 140,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.darkCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.darkBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.darkSurface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.phone_android, color: AppColors.primaryCyan, size: 32),
                                  const SizedBox(height: 4),
                                  Text(
                                    s.category,
                                    style: const TextStyle(fontSize: 9, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Complexity: ${s.complexityScore.toInt()}%',
                          style: TextStyle(
                            fontSize: 10,
                            color: s.complexityScore > 75 ? AppColors.errorRed : AppColors.successGreen,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 28),

            // AI Recommendations & Friction Summary
            if (analysis != null) ...[
              const Text('AI Analysis Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              GlassCard(
                child: Column(
                  children: [
                    ScoreBar(title: 'Navigation Logic & Depth', score: analysis.scores.navigationScore),
                    ScoreBar(title: 'Accessibility Compliance', score: analysis.scores.accessibilityScore),
                    ScoreBar(title: 'Screen Complexity Rating', score: analysis.scores.complexityScore),
                    ScoreBar(title: 'Conversion Funnel Efficiency', score: analysis.scores.conversionScore),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => context.push('/analysis'),
                      icon: const Icon(Icons.analytics),
                      label: const Text('Open Detailed UX Analysis Dashboard'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 44),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
