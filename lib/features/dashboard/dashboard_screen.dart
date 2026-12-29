import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/empty_and_skeleton.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/score_gauge.dart';
import '../../repositories/auth_repository.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  static const int _recentLimit = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firestore = ref.watch(firestoreServiceProvider);
    final projects = firestore.projects;
    final recentProjects = projects.take(_recentLimit).toList();

    final double avgScore = projects.isNotEmpty
        ? projects.fold(0.0, (sum, p) => sum + p.overallUxScore) / projects.length
        : 0.0;

    final int totalFrictions = projects.fold<int>(0, (sum, p) {
      final a = firestore.getAnalysisForProject(p.id);
      return sum + (a?.frictionPoints.length ?? 0);
    });
    final int totalScreens = projects.fold<int>(0, (sum, p) => sum + p.screenCount);

    final primaryProject = firestore.activeProject;
    final primaryAnalysis =
        primaryProject != null ? firestore.getAnalysisForProject(primaryProject.id) : null;
    final topFriction = (primaryAnalysis != null && primaryAnalysis.frictionPoints.isNotEmpty)
        ? primaryAnalysis.frictionPoints.first
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primaryCyan.withAlpha(40),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.alt_route, color: AppColors.primaryCyan, size: 22),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'FlowSense AI Dashboard',
                style: TextStyle(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_outlined),
            tooltip: 'Analysis History',
            onPressed: () => context.push('/history'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Welcome Banner
                  GlassCard(
                    padding: const EdgeInsets.all(24),
                    color: AppColors.primaryBlue.withAlpha(35),
                    border: Border.all(color: AppColors.primaryCyan.withAlpha(80), width: 1.5),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isMobile = constraints.maxWidth < 600;
                        final heroCopy = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryCyan,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text(
                                    'AI ENGINE READY',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black),
                                  ),
                                ),
                                const Text(
                                  'v2.4 Heuristic Model',
                                  style: TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Analyze & Optimize User Journeys',
                              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Detect friction, high click depth, dead ends, and WCAG accessibility issues automatically.',
                              style: TextStyle(fontSize: 13, color: Colors.white70),
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () => context.push('/projects/new'),
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('New Project'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryCyan,
                                    foregroundColor: Colors.black,
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => context.push('/upload'),
                                  icon: const Icon(Icons.cloud_upload_outlined),
                                  label: const Text('Upload Screenshots'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    if (primaryProject != null) {
                                      context.push('/flow-builder/${primaryProject.id}');
                                    } else {
                                      context.push('/projects/new');
                                    }
                                  },
                                  icon: const Icon(Icons.account_tree_outlined),
                                  label: const Text('Flow Builder Canvas'),
                                ),
                              ],
                            ),
                          ],
                        );

                        final gauge = ScoreGauge(
                          score: avgScore,
                          size: 110,
                          label: 'AVG UX SCORE',
                        );

                        if (isMobile) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              heroCopy,
                              const SizedBox(height: 20),
                              Center(child: gauge),
                            ],
                          );
                        }

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: heroCopy),
                            const SizedBox(width: 16),
                            gauge,
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Top Metrics Grid (Responsive)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 600;
                      final tiles = [
                        _buildMetricTile(
                          icon: Icons.folder_special_outlined,
                          color: AppColors.primaryBlue,
                          value: '${projects.length}',
                          label: 'Active Projects',
                        ),
                        _buildMetricTile(
                          icon: Icons.warning_amber_rounded,
                          color: AppColors.warningOrange,
                          value: '$totalFrictions',
                          label: 'Friction Points',
                        ),
                        _buildMetricTile(
                          icon: Icons.insights_outlined,
                          color: AppColors.successGreen,
                          value: '$totalScreens',
                          label: 'Screens Analyzed',
                        ),
                      ];

                      if (isCompact) {
                        return Column(
                          children: [
                            tiles[0],
                            const SizedBox(height: 10),
                            tiles[1],
                            const SizedBox(height: 10),
                            tiles[2],
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: tiles[0]),
                          const SizedBox(width: 14),
                          Expanded(child: tiles[1]),
                          const SizedBox(width: 14),
                          Expanded(child: tiles[2]),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),

                  // Recent Projects Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Recent Projects & Analyses',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => context.go('/projects'),
                        icon: const Icon(Icons.arrow_forward, size: 16),
                        label: const Text('View All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          // Lazy Sliver List for Recent Projects (capped to 5)
          if (recentProjects.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: GlassCard(
                  child: EmptyStateView(
                    icon: Icons.folder_open_outlined,
                    title: 'No projects yet',
                    description: 'Create your first UX flow project to upload screens and detect friction.',
                    actionLabel: 'Create New Project',
                    actionIcon: Icons.add,
                    onAction: () => context.push('/projects/new'),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.separated(
                itemCount: recentProjects.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (ctx, idx) {
                  final proj = recentProjects[idx];
                  return GlassCard(
                    onTap: () {
                      firestore.selectProject(proj.id);
                      context.push('/projects/${proj.id}');
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primaryCyan.withAlpha(30),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            proj.platformType == 'Android'
                                ? Icons.android
                                : proj.platformType == 'iOS'
                                    ? Icons.phone_iphone
                                    : proj.platformType == 'Web'
                                        ? Icons.language
                                        : Icons.desktop_windows,
                            color: AppColors.primaryCyan,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      proj.name,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withAlpha(20),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      proj.platformType,
                                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                proj.description.isEmpty ? 'No description' : proj.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${proj.overallUxScore.toInt()}%',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: proj.overallUxScore >= 80 ? AppColors.successGreen : AppColors.warningOrange,
                              ),
                            ),
                            const Text('UX Score', style: TextStyle(fontSize: 10, color: Colors.grey)),
                          ],
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.chevron_right, color: Colors.grey),
                      ],
                    ),
                  );
                },
              ),
            ),

          // Friction Highlights Card
          if (topFriction != null && primaryProject != null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              sliver: SliverToBoxAdapter(
                child: GlassCard(
                  padding: const EdgeInsets.all(20),
                  color: AppColors.errorRed.withAlpha(15),
                  border: Border.all(color: AppColors.errorRed.withAlpha(60)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.warning_amber_rounded, color: AppColors.errorRed),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Top Friction: ${topFriction.title}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          ElevatedButton(
                            onPressed: () {
                              firestore.selectProject(primaryProject.id);
                              context.push('/analysis?projectId=${primaryProject.id}');
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.errorRed,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            child: const Text('Inspect & Fix', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${topFriction.problemDescription} Recommendation: ${topFriction.recommendation}',
                        style: const TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
  }) {
    return GlassCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withAlpha(40),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                Text(
                  label,
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
