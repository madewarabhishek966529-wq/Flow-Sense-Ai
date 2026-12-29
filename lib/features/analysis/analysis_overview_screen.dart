import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/score_gauge.dart';
import '../../repositories/auth_repository.dart';
import '../../models/friction_model.dart';
import '../../models/analysis_model.dart';

class AnalysisOverviewScreen extends ConsumerStatefulWidget {
  const AnalysisOverviewScreen({super.key});

  @override
  ConsumerState<AnalysisOverviewScreen> createState() => _AnalysisOverviewScreenState();
}

class _AnalysisOverviewScreenState extends ConsumerState<AnalysisOverviewScreen> with SingleTickerProviderStateMixin {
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
    final projects = firestore.projects;
    final project = projects.isNotEmpty ? projects.first : null;
    final analysis = project != null ? firestore.getAnalysisForProject(project.id) : null;

    if (project == null || analysis == null) {
      return const Scaffold(
        body: Center(child: Text('Select or create a project to run AI UX Analysis.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.psychology_outlined, color: AppColors.primaryCyan),
            const SizedBox(width: 10),
            Text('AI UX Analysis: ${project.name}'),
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
          // 1. UX Scores Breakdown
          _buildScoresTab(analysis),

          // 2. Friction Points Engine
          _buildFrictionTab(analysis),

          // 3. User Simulation Tab
          _buildSimulationTab(analysis),

          // 4. Conversion Funnel Tab
          _buildFunnelTab(analysis),

          // 5. Complexity & Accessibility Tab
          _buildComplexityAccessibilityTab(analysis),

          // 6. AI Recommendations Tab
          _buildRecommendationsTab(analysis),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/reports'),
        backgroundColor: AppColors.primaryCyan,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.picture_as_pdf),
        label: const Text('Export Audit Report', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildScoresTab(AnalysisModel analysis) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassCard(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                ScoreGauge(score: analysis.scores.overallUxScore, size: 140, label: 'OVERALL UX SCORE'),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Comprehensive UX Score', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(
                        'Synthesized from navigation depth, user cognitive load, visual density, and WCAG AA accessibility rules.',
                        style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: AppColors.successGreen.withAlpha(40), borderRadius: BorderRadius.circular(6)),
                            child: const Text('Passed Benchmarks', style: TextStyle(color: AppColors.successGreen, fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 8),
                          Text('${analysis.frictionPoints.length} Frictions to Resolve', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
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
      padding: const EdgeInsets.all(20),
      itemCount: analysis.frictionPoints.length,
      separatorBuilder: (ctx, idx) => const SizedBox(height: 14),
      itemBuilder: (ctx, idx) {
        final fric = analysis.frictionPoints[idx];
        return GlassCard(
          border: Border.all(
            color: fric.severity == FrictionSeverity.high ? AppColors.errorRed.withAlpha(80) : AppColors.warningOrange.withAlpha(80),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: fric.severity == FrictionSeverity.high ? AppColors.errorRed : AppColors.warningOrange),
                      const SizedBox(width: 8),
                      Text(fric.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: (fric.severity == FrictionSeverity.high ? AppColors.errorRed : AppColors.warningOrange).withAlpha(40),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'SEVERITY: ${fric.severity.name.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: fric.severity == FrictionSeverity.high ? AppColors.errorRed : AppColors.warningOrange,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text('Screen Location: ${fric.screenName}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.primaryCyan)),
              const SizedBox(height: 4),
              Text(fric.problemDescription, style: const TextStyle(fontSize: 13, color: Colors.white70)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.darkSurface, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    const Icon(Icons.lightbulb_outline, color: AppColors.successGreen, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AI Recommendation: ${fric.recommendation}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          Text('Estimated Impact: ${fric.estimatedImpact}', style: const TextStyle(fontSize: 11, color: AppColors.successGreen)),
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
      padding: const EdgeInsets.all(20),
      itemCount: analysis.simulations.length,
      separatorBuilder: (ctx, idx) => const SizedBox(height: 14),
      itemBuilder: (ctx, idx) {
        final sim = analysis.simulations[idx];
        return GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.face, color: AppColors.primaryCyan),
                      const SizedBox(width: 10),
                      Text(sim.personaName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                    ],
                  ),
                  Text(
                    '${sim.completionRate.toInt()}% Completion',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: sim.completionRate >= 80 ? AppColors.successGreen : AppColors.warningOrange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(sim.behaviorSummary, style: const TextStyle(fontSize: 13, color: Colors.white70)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Chip(label: Text('Avg Steps: ${sim.averageStepsToTask}')),
                  const SizedBox(width: 8),
                  Chip(label: Text('Dropoff Risk: ${sim.dropoffRisk.toInt()}%')),
                  const SizedBox(width: 8),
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
      padding: const EdgeInsets.all(20),
      itemCount: analysis.funnelSteps.length,
      separatorBuilder: (ctx, idx) => const SizedBox(height: 12),
      itemBuilder: (ctx, idx) {
        final step = analysis.funnelSteps[idx];
        return GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Step ${idx + 1}: ${step.stepName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text('${step.conversionRate.toInt()}% Converted', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryCyan)),
                ],
              ),
              const SizedBox(height: 8),
              ScoreBar(title: '${step.totalUsers} Active Users -> ${step.droppedUsers} Dropped', score: step.conversionRate),
              if (step.droppedUsers > 0) ...[
                const SizedBox(height: 6),
                Text('Primary Drop-Off Reason: ${step.dropOffReason}', style: const TextStyle(fontSize: 11, color: AppColors.warningOrange)),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildComplexityAccessibilityTab(AnalysisModel analysis) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Screen Complexity Reports', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...analysis.complexityReports.map((c) {
            return GlassCard(
              margin: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(c.screenName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text('Complexity: ${c.complexityScore.toInt()}%', style: TextStyle(color: c.complexityScore > 75 ? AppColors.errorRed : AppColors.successGreen, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Elements Count: ${c.totalElements} | Text Density: ${c.textDensityCount} items', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 6),
                  Text('Recommendation: ${c.recommendation}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRecommendationsTab(AnalysisModel analysis) {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: analysis.recommendations.length,
      separatorBuilder: (ctx, idx) => const SizedBox(height: 14),
      itemBuilder: (ctx, idx) {
        final rec = analysis.recommendations[idx];
        return GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(rec.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.successGreen.withAlpha(40), borderRadius: BorderRadius.circular(6)),
                    child: Text(rec.expectedImpact, style: const TextStyle(color: AppColors.successGreen, fontSize: 10, fontWeight: FontWeight.bold)),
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
                  children: [
                    const Icon(Icons.play_arrow_rounded, color: AppColors.primaryCyan),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Actionable Step: ${rec.actionStep}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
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
