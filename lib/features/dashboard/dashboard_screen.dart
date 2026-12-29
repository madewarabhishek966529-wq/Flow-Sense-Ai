import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/score_gauge.dart';
import '../../repositories/auth_repository.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firestore = ref.watch(firestoreServiceProvider);
    final projects = firestore.projects;

    double avgScore = projects.isNotEmpty
        ? projects.fold(0.0, (sum, p) => sum + p.overallUxScore) / projects.length
        : 84.5;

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
            const Text('FlowSense AI Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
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
                  return Flex(
                    direction: isMobile ? Axis.vertical : Axis.horizontal,
                    crossAxisAlignment: isMobile ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: isMobile ? 0 : 1,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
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
                                const SizedBox(width: 8),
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
                                  onPressed: () => context.push('/flow-builder/proj_1'),
                                  icon: const Icon(Icons.account_tree_outlined),
                                  label: const Text('Flow Builder Canvas'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: isMobile ? 0 : 16, height: isMobile ? 16 : 0),
                      ScoreGauge(
                        score: avgScore,
                        size: 110,
                        label: 'AVG UX SCORE',
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // Top Metrics Grid (Responsive Wrap)
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 600;
                if (isCompact) {
                  return Column(
                    children: [
                      _buildMetricTile(
                        icon: Icons.folder_special_outlined,
                        color: AppColors.primaryBlue,
                        value: '${projects.length}',
                        label: 'Active Projects',
                      ),
                      const SizedBox(height: 10),
                      _buildMetricTile(
                        icon: Icons.warning_amber_rounded,
                        color: AppColors.warningOrange,
                        value: '3',
                        label: 'Friction Points',
                      ),
                      const SizedBox(height: 10),
                      _buildMetricTile(
                        icon: Icons.insights_outlined,
                        color: AppColors.successGreen,
                        value: '+24%',
                        label: 'Est. Conversion Lift',
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(
                      child: _buildMetricTile(
                        icon: Icons.folder_special_outlined,
                        color: AppColors.primaryBlue,
                        value: '${projects.length}',
                        label: 'Active Projects',
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildMetricTile(
                        icon: Icons.warning_amber_rounded,
                        color: AppColors.warningOrange,
                        value: '3',
                        label: 'Friction Points',
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildMetricTile(
                        icon: Icons.insights_outlined,
                        color: AppColors.successGreen,
                        value: '+24%',
                        label: 'Est. Conversion Lift',
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),

            // Recent Projects Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Projects & Analyses',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: () => context.go('/projects'),
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Project Cards List
            if (projects.isEmpty)
              const GlassCard(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Center(child: Text('No projects created yet. Click "New Project" to start.')),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: projects.length,
                separatorBuilder: (ctx, idx) => const SizedBox(height: 12),
                itemBuilder: (ctx, idx) {
                  final proj = projects[idx];
                  return GlassCard(
                    onTap: () => context.push('/projects/${proj.id}'),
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
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      proj.name,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
                                proj.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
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
                        const SizedBox(width: 8),
                        const Icon(Icons.chevron_right, color: Colors.grey),
                      ],
                    ),
                  );
                },
              ),
            const SizedBox(height: 28),

            // Friction Highlights Card
            GlassCard(
              padding: const EdgeInsets.all(20),
              color: AppColors.errorRed.withAlpha(15),
              border: Border.all(color: AppColors.errorRed.withAlpha(60)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: AppColors.errorRed),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Top Friction Item: 7-Click Checkout Journey',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => context.push('/analysis'),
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
                  const Text(
                    'Users drop off by 35% between Shipping Address and Payment selection. Recommendation: Combine address and billing into a single interactive step.',
                    style: TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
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
