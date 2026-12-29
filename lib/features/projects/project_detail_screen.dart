import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_logger.dart';
import '../../models/analysis_model.dart';
import '../../models/project_model.dart';
import '../../widgets/empty_and_skeleton.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/score_gauge.dart';
import '../../repositories/auth_repository.dart';
import '../../services/report_service.dart';

class ProjectDetailScreen extends ConsumerStatefulWidget {
  final String projectId;

  const ProjectDetailScreen({super.key, required this.projectId});

  @override
  ConsumerState<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen> {
  bool _isSharing = false;

  Future<void> _shareAudit(ProjectModel project, AnalysisModel analysis) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      await ReportService.sharePdfReport(project: project, analysis: analysis);
      AppLogger.info('project_pdf_shared', {'projectId': project.id});
    } catch (e, st) {
      AppLogger.error('project_pdf_share_failed', error: e, stackTrace: st, context: {'projectId': project.id});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not share PDF report. Please try again.'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _shareAudit(project, analysis),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final project = firestore.getProjectById(widget.projectId);

    if (project == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Project Unavailable')),
        body: EmptyStateView(
          icon: Icons.lock_outline,
          title: 'Project not found or access denied',
          description: 'This project may have been deleted or belongs to a different account.',
          actionLabel: 'Back to My Projects',
          actionIcon: Icons.folder_outlined,
          onAction: () => context.go('/projects'),
        ),
      );
    }

    final screens = firestore.getScreensForProject(project.id);
    final edges = firestore.getEdgesForProject(project.id);
    final analysis = firestore.getAnalysisForProject(project.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(project.name, overflow: TextOverflow.ellipsis),
        actions: [
          if (analysis != null)
            IconButton(
              icon: _isSharing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryCyan),
                    )
                  : const Icon(Icons.share_outlined),
              tooltip: 'Share PDF Audit',
              onPressed: _isSharing ? null : () => _shareAudit(project, analysis),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Project Header Banner (responsive on narrow / large-text viewports)
            GlassCard(
              padding: const EdgeInsets.all(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxWidth < 560;
                  final details = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryCyan.withAlpha(30),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              project.platformType,
                              style: const TextStyle(
                                color: AppColors.primaryCyan,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          Text(
                            'Status: ${project.status}',
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(project.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(
                        project.description.isEmpty ? 'No description provided.' : project.description,
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () => context.push('/flow-builder/${project.id}'),
                            icon: const Icon(Icons.account_tree),
                            label: const Text('Open Flow Builder'),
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
                  );

                  final gauge = ScoreGauge(score: project.overallUxScore, size: 100);
                  if (isCompact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        details,
                        const SizedBox(height: 16),
                        Center(child: gauge),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: details),
                      const SizedBox(width: 16),
                      gauge,
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // Reconstructed Flow Overview
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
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
            ),
            const SizedBox(height: 12),

            // Screen Cards Horizontal Carousel or Clear Empty State
            if (screens.isEmpty)
              GlassCard(
                child: EmptyStateView(
                  icon: Icons.add_photo_alternate_outlined,
                  title: 'No screens uploaded yet',
                  description: 'Upload screenshots for "${project.name}" to reconstruct the flow and run UX scoring.',
                  actionLabel: 'Upload Screenshots',
                  actionIcon: Icons.cloud_upload_outlined,
                  onAction: () => context.push('/upload?projectId=${project.id}'),
                ),
              )
            else
              SizedBox(
                height: 200,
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
                      width: 148,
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
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: AppColors.darkSurface,
                                  border: Border.all(color: Colors.white10),
                                ),
                                child: s.imageBytes != null
                                    ? Image.memory(
                                        s.imageBytes!,
                                        fit: BoxFit.cover,
                                        cacheWidth: 280,
                                        errorBuilder: (_, _, _) => const Center(
                                          child: Icon(Icons.broken_image_outlined, color: Colors.grey),
                                        ),
                                      )
                                    : Center(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              const Icon(Icons.phone_android, color: AppColors.primaryCyan, size: 32),
                                              const SizedBox(height: 4),
                                              Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                                child: Text(
                                                  s.category,
                                                  style: const TextStyle(fontSize: 9, color: Colors.grey),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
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
                      onPressed: () {
                        firestore.selectProject(project.id);
                        context.push('/analysis?projectId=${project.id}');
                      },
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
