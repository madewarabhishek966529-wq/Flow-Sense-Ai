import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/empty_and_skeleton.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/score_gauge.dart';
import '../../repositories/auth_repository.dart';
import '../../models/friction_model.dart';
import '../../models/analysis_model.dart';

class AnalysisOverviewScreen extends ConsumerStatefulWidget {
  final String? projectId;

  const AnalysisOverviewScreen({super.key, this.projectId});

  @override
  ConsumerState<AnalysisOverviewScreen> createState() => _AnalysisOverviewScreenState();
}

class _AnalysisOverviewScreenState extends ConsumerState<AnalysisOverviewScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final project = widget.projectId != null
        ? firestore.getProjectById(widget.projectId)
        : firestore.activeProject;
    final analysis = project != null ? firestore.getAnalysisForProject(project.id) : null;

    if (project == null || analysis == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('AI UX Analysis')),
        body: EmptyStateView(
          icon: Icons.analytics_outlined,
          title: project == null ? 'No accessible project selected' : 'No analysis available yet',
          description: project == null
              ? 'Create or open one of your projects to inspect UX metrics.'
              : 'Upload at least one screen to "${project.name}" to run UX analysis.',
          actionLabel: project == null ? 'Browse Projects' : 'Upload Screenshots',
          actionIcon: project == null ? Icons.folder_outlined : Icons.cloud_upload_outlined,
          onAction: () => project == null
              ? context.go('/projects')
              : context.push('/upload?projectId=${project.id}'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.psychology_outlined, color: AppColors.primaryCyan),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'AI UX Analysis: ${project.name}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppColors.primaryCyan,
          labelColor: AppColors.primaryCyan,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'UX Scores', icon: Icon(Icons.speed)),
            Tab(text: 'Friction Points', icon: Icon(Icons.warning_amber_rounded)),
            Tab(text: 'User Simulation', icon: Icon(Icons.groups_outlined)),
            Tab(text: 'Conversion Funnel', icon: Icon(Icons.filter_alt_outlined)),
            Tab(text: 'Complexity & Access', icon: Icon(Icons.accessibility_new)),
            Tab(text: 'AI Recommendations', icon: Icon(Icons.lightbulb_outline)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildScoresTab(analysis),
          _buildFrictionTab(analysis),
          _buildSimulationTab(analysis),
          _buildFunnelTab(analysis),
          _buildComplexityAccessibilityTab(analysis),
          _buildRecommendationsTab(analysis),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/reports?projectId=${project.id}'),
        backgroundColor: AppColors.primaryCyan,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.picture_as_pdf),
        label: const Text('Export Audit Report', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildScoresTab(AnalysisModel analysis) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 84),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassCard(
            padding: const EdgeInsets.all(24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 520;
                final gauge = ScoreGauge(
                  score: analysis.scores.overallUxScore,
                  size: isCompact ? 120 : 140,
                  label: 'OVERALL UX SCORE',
                );
                final summary = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Comprehensive UX Score',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Synthesized from navigation depth, user cognitive load, visual density, and WCAG AA accessibility rules.',
                      style: TextStyle(
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.successGreen.withAlpha(40),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Passed Benchmarks',
                            style: TextStyle(
                              color: AppColors.successGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          '${analysis.frictionPoints.length} Frictions to Resolve',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                );

                if (isCompact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: gauge),
                      const SizedBox(height: 16),
                      summary,
                    ],
                  );
                }

                return Row(
                  children: [
                    gauge,
                    const SizedBox(width: 24),
                    Expanded(child: summary),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          const Text('Detailed Metric Breakdown', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              children: [
                ScoreBar(title: 'Navigation Depth & Logic Score', score: analysis.scores.navigationScore),
                ScoreBar(title: 'Accessibility & WCAG Compliance', score: analysis.scores.accessibilityScore),
                ScoreBar(title: 'Screen Complexity Rating', score: analysis.scores.complexityScore),
                ScoreBar(title: 'User Engagement Index', score: analysis.scores.engagementScore),
                ScoreBar(title: 'Conversion Funnel Efficiency', score: analysis.scores.conversionScore),
                ScoreBar(title: 'Overall Usability Benchmark', score: analysis.scores.usabilityScore),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFrictionTab(AnalysisModel analysis) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 84),
      itemCount: analysis.frictionPoints.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (ctx, idx) {
        final fric = analysis.frictionPoints[idx];
        final severityColor =
            fric.severity == FrictionSeverity.high ? AppColors.errorRed : AppColors.warningOrange;
        return GlassCard(
          border: Border.all(color: severityColor.withAlpha(80)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.warning_amber_rounded, color: severityColor),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          fric.title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: severityColor.withAlpha(40),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'SEVERITY: ${fric.severity.name.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: severityColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Screen Location: ${fric.screenName}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.primaryCyan),
              ),
              const SizedBox(height: 4),
              Text(fric.problemDescription, style: const TextStyle(fontSize: 13, color: Colors.white70)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.darkSurface, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_outline, color: AppColors.successGreen, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Recommendation: ${fric.recommendation}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          Text(
                            'Estimated Impact: ${fric.estimatedImpact}',
                            style: const TextStyle(fontSize: 11, color: AppColors.successGreen),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSimulationTab(AnalysisModel analysis) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 84),
      itemCount: analysis.simulations.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (ctx, idx) {
        final sim = analysis.simulations[idx];
        return GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.face, color: AppColors.primaryCyan),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            sim.personaName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${sim.completionRate.toInt()}% Completion',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: sim.completionRate >= 80 ? AppColors.successGreen : AppColors.warningOrange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(sim.behaviorSummary, style: const TextStyle(fontSize: 13, color: Colors.white70)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(label: Text('Avg Steps: ${sim.averageStepsToTask}')),
                  Chip(label: Text('Dropoff Risk: ${sim.dropoffRisk.toInt()}%')),
                  Chip(label: Text('Confusion Points: ${sim.confusionPointsCount.toInt()}')),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFunnelTab(AnalysisModel analysis) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 84),
      itemCount: analysis.funnelSteps.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (ctx, idx) {
        final step = analysis.funnelSteps[idx];
        return GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Step ${idx + 1}: ${step.stepName}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${step.conversionRate.toInt()}% Converted',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryCyan),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ScoreBar(
                title: '${step.totalUsers} Active Users -> ${step.droppedUsers} Dropped',
                score: step.conversionRate,
              ),
              if (step.droppedUsers > 0) ...[
                const SizedBox(height: 6),
                Text(
                  'Primary Drop-Off Reason: ${step.dropOffReason}',
                  style: const TextStyle(fontSize: 11, color: AppColors.warningOrange),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildComplexityAccessibilityTab(AnalysisModel analysis) {
    final compList = analysis.complexityReports;
    final accList = analysis.accessibilityReports;
    // Lazy ListView.builder rendering both Screen Complexity AND Accessibility (WCAG) reports
    final totalCount = 1 + compList.length + 1 + accList.length;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 84),
      itemCount: totalCount,
      itemBuilder: (context, index) {
        if (index == 0) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('Screen Complexity Reports', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          );
        }
        if (index <= compList.length) {
          final c = compList[index - 1];
          return GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        c.screenName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Complexity: ${c.complexityScore.toInt()}%',
                      style: TextStyle(
                        color: c.complexityScore > 75 ? AppColors.errorRed : AppColors.successGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Elements Count: ${c.totalElements} | Text Density: ${c.textDensityCount} items',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 6),
                Text('Recommendation: ${c.recommendation}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
              ],
            ),
          );
        }

        final accHeaderIndex = 1 + compList.length;
        if (index == accHeaderIndex) {
          return const Padding(
            padding: EdgeInsets.only(top: 12, bottom: 12),
            child: Text('Accessibility (WCAG AA) Reports', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          );
        }

        final acc = accList[index - accHeaderIndex - 1];
        return GlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      acc.screenName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'WCAG: ${acc.accessibilityScore.toInt()}%',
                    style: TextStyle(
                      color: acc.accessibilityScore >= 80 ? AppColors.successGreen : AppColors.warningOrange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildCheckBadge('Touch Targets', acc.touchTargetPassed),
                  _buildCheckBadge('Color Contrast', acc.colorContrastPassed),
                  _buildCheckBadge('Font Legibility', acc.fontLegibilityPassed),
                ],
              ),
              if (acc.issuesFound.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Issues: ${acc.issuesFound.join(' • ')}',
                  style: const TextStyle(fontSize: 12, color: AppColors.warningOrange),
                ),
              ],
              const SizedBox(height: 6),
              Text('Fix: ${acc.fixSuggestions}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCheckBadge(String label, bool passed) {
    final color = passed ? AppColors.successGreen : AppColors.errorRed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(35),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '${passed ? "PASS" : "FAIL"}: $label',
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  Widget _buildRecommendationsTab(AnalysisModel analysis) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 84),
      itemCount: analysis.recommendations.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (ctx, idx) {
        final rec = analysis.recommendations[idx];
        return GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(rec.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.successGreen.withAlpha(40),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      rec.expectedImpact,
                      style: const TextStyle(
                        color: AppColors.successGreen,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(rec.description, style: const TextStyle(fontSize: 13, color: Colors.white70)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.primaryBlue.withAlpha(30), borderRadius: BorderRadius.circular(8)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.play_arrow_rounded, color: AppColors.primaryCyan),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Actionable Step: ${rec.actionStep}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
