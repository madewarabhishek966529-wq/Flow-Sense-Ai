import '../models/screen_model.dart';
import '../models/flow_model.dart';
import '../models/friction_model.dart';
import '../models/ux_score_model.dart';
import '../models/funnel_model.dart';
import '../models/complexity_model.dart';
import '../models/accessibility_model.dart';
import '../models/recommendation_model.dart';
import '../models/analysis_model.dart';
import 'simulation_engine.dart';

/// Deterministic graph & heuristic UX analyzer derived strictly from actual screens and edges.
class AiAnalysisEngine {
  static AnalysisModel runFullAnalysis({
    required String projectId,
    required List<ScreenModel> screens,
    required List<FlowEdgeModel> edges,
  }) {
    final screenById = {for (final s in screens) s.id: s};
    final outgoingCount = <String, int>{for (final s in screens) s.id: 0};
    for (final e in edges) {
      if (outgoingCount.containsKey(e.sourceScreenId) && e.sourceScreenId != e.targetScreenId) {
        outgoingCount[e.sourceScreenId] = outgoingCount[e.sourceScreenId]! + 1;
      }
    }

    // Real graph dead ends: non-terminal screens with 0 outgoing non-self edges or flagged dead-end edges
    final deadEndScreens = <ScreenModel>[];
    for (int i = 0; i < screens.length; i++) {
      final s = screens[i];
      final isLast = i == screens.length - 1;
      final explicitDeadEnd = edges.any((e) => e.isDeadEnd && e.targetScreenId == s.id);
      if ((!isLast && (outgoingCount[s.id] ?? 0) == 0) || explicitDeadEnd) {
        deadEndScreens.add(s);
      }
    }
    final loopEdges = edges.where((e) => e.isLoop || e.sourceScreenId == e.targetScreenId).toList();

    // 1. Deterministic scores derived exclusively from real flow topology & screen metrics
    final double navScore = _calculateNavigationScore(screens, edges, deadEndScreens.length, loopEdges.length);
    final double accessScore = _calculateAccessibilityScore(screens);
    final double compScore = _calculateComplexityScore(screens);
    final double engScore = _calculateEngagementScore(screens, edges, loopEdges.length);
    final double convScore = _calculateConversionScore(screens, edges, deadEndScreens.length);
    final double usabScore = ((navScore + accessScore + compScore) / 3).clamp(0.0, 100.0).roundToDouble();

    final double overallUxScore = screens.isEmpty
        ? 0.0
        : ((navScore * 0.25) +
                (accessScore * 0.15) +
                (compScore * 0.20) +
                (engScore * 0.10) +
                (convScore * 0.15) +
                (usabScore * 0.15))
            .clamp(0.0, 100.0)
            .roundToDouble();

    final scores = UxScoreModel(
      overallUxScore: overallUxScore,
      navigationScore: navScore,
      accessibilityScore: accessScore,
      complexityScore: compScore,
      engagementScore: engScore,
      conversionScore: convScore,
      usabilityScore: usabScore,
    );

    // 2. Real graph & complexity friction detection
    final frictionPoints = _detectFrictionPoints(screens, edges, deadEndScreens, loopEdges, screenById);

    // 3. Heuristic persona impact estimation derived from actual flow graph
    final simulations = SimulationEngine.runSimulations(
      screens,
      edges,
      deadEndCount: deadEndScreens.length,
      loopCount: loopEdges.length,
    );

    // 4. Funnel derived strictly from actual screens (empty when no screens exist)
    final funnelSteps = _buildFunnelSteps(screens, edges);

    // 5. Screen complexity reports
    final complexityReports = screens.map((s) {
      final overloadCount = s.complexityScore > 75
          ? ((s.complexityScore - 60) / 8).ceil()
          : (s.complexityScore > 60 ? 1 : 0);
      return ComplexityModel(
        screenId: s.id,
        screenName: s.name,
        complexityScore: s.complexityScore,
        totalElements: s.detectedElementsCount,
        textDensityCount: (s.detectedElementsCount * 0.6).round(),
        visualOverloadElements: overloadCount,
        recommendation: s.complexityScore > 70
            ? 'Simplify "${s.name}" by splitting dense sections or collapsing secondary controls.'
            : 'Screen density for "${s.name}" is within target threshold.',
      );
    }).toList();

    // 6. Accessibility heuristic checks per screen
    final accessibilityReports = screens.map((s) {
      final isHighComp = s.complexityScore > 70;
      final isVeryDense = s.detectedElementsCount > 14;
      final score = (100.0 - (s.complexityScore * 0.35)).clamp(45.0, 96.0).roundToDouble();
      final issues = <String>[];
      if (isHighComp) {
        issues.add('High visual density (${s.complexityScore.toInt()}%) risks crowding interactive targets');
      }
      if (isVeryDense) {
        issues.add('${s.detectedElementsCount} elements detected; verify >= 48x48dp spacing and WCAG AA contrast');
      }
      return AccessibilityModel(
        screenId: s.id,
        screenName: s.name,
        accessibilityScore: score,
        touchTargetPassed: !isVeryDense,
        colorContrastPassed: !isHighComp,
        fontLegibilityPassed: s.complexityScore <= 80,
        issuesFound: issues,
        fixSuggestions: issues.isEmpty
            ? 'No heuristic density issues detected; confirm color contrast with an automated WCAG checker.'
            : 'Audit "${s.name}" with a contrast checker (4.5:1 text ratio) and enforce 48dp minimum touch targets.',
      );
    }).toList();

    // 7. Recommendations generated strictly from detected findings (never hardcoded e-commerce text)
    final recommendations = _buildRecommendations(screens, edges, deadEndScreens, loopEdges);

    ScreenModel? bottleneck;
    if (screens.isNotEmpty) {
      bottleneck = screens.reduce((a, b) => a.complexityScore >= b.complexityScore ? a : b);
    }

    return AnalysisModel(
      projectId: projectId,
      scores: scores,
      frictionPoints: frictionPoints,
      simulations: simulations,
      funnelSteps: funnelSteps,
      complexityReports: complexityReports,
      accessibilityReports: accessibilityReports,
      recommendations: recommendations,
      totalClicksRequired: edges.length,
      primaryBottleneckScreen: bottleneck?.name ?? 'None',
    );
  }

  static double _calculateNavigationScore(
    List<ScreenModel> screens,
    List<FlowEdgeModel> edges,
    int deadEnds,
    int loops,
  ) {
    if (screens.isEmpty) return 0.0;
    final excessDepthPenalty = edges.length > 6 ? (edges.length - 6) * 4.0 : 0.0;
    final penalty = (deadEnds * 14.0) + (loops * 9.0) + excessDepthPenalty;
    return (96.0 - penalty).clamp(30.0, 98.0).roundToDouble();
  }

  static double _calculateAccessibilityScore(List<ScreenModel> screens) {
    if (screens.isEmpty) return 0.0;
    final avgComp = screens.fold(0.0, (sum, s) => sum + s.complexityScore) / screens.length;
    return (100.0 - (avgComp * 0.35)).clamp(45.0, 96.0).roundToDouble();
  }

  static double _calculateComplexityScore(List<ScreenModel> screens) {
    if (screens.isEmpty) return 0.0;
    final avgComp = screens.fold(0.0, (sum, s) => sum + s.complexityScore) / screens.length;
    return (100.0 - avgComp).clamp(25.0, 96.0).roundToDouble();
  }

  static double _calculateEngagementScore(
    List<ScreenModel> screens,
    List<FlowEdgeModel> edges,
    int loops,
  ) {
    if (screens.isEmpty) return 0.0;
    final connectedRatio = screens.length <= 1 ? 1.0 : (edges.length / (screens.length - 1)).clamp(0.0, 1.5);
    final raw = 65.0 + (connectedRatio * 20.0) - (loops * 6.0);
    return raw.clamp(35.0, 95.0).roundToDouble();
  }

  static double _calculateConversionScore(
    List<ScreenModel> screens,
    List<FlowEdgeModel> edges,
    int deadEnds,
  ) {
    if (screens.isEmpty) return 0.0;
    final depthPenalty = edges.length > 4 ? (edges.length - 4) * 5.0 : 0.0;
    final avgComp = screens.fold(0.0, (sum, s) => sum + s.complexityScore) / screens.length;
    final densityPenalty = avgComp > 65 ? (avgComp - 65) * 0.4 : 0.0;
    return (94.0 - depthPenalty - (deadEnds * 12.0) - densityPenalty).clamp(30.0, 96.0).roundToDouble();
  }

  static List<FrictionModel> _detectFrictionPoints(
    List<ScreenModel> screens,
    List<FlowEdgeModel> edges,
    List<ScreenModel> deadEndScreens,
    List<FlowEdgeModel> loopEdges,
    Map<String, ScreenModel> screenById,
  ) {
    final list = <FrictionModel>[];

    // High-complexity screens
    for (final s in screens.where((s) => s.complexityScore > 70)) {
      list.add(FrictionModel(
        id: 'fric_dense_${s.id}',
        screenId: s.id,
        screenName: s.name,
        title: 'High Screen Complexity on ${s.name}',
        problemDescription:
            'Estimated visual density is ${s.complexityScore.toInt()}% across ${s.detectedElementsCount} elements, raising cognitive load.',
        severity: s.complexityScore >= 80 ? FrictionSeverity.high : FrictionSeverity.medium,
        recommendation: 'Break "${s.name}" into focused steps or hide secondary fields behind progressive disclosure.',
        estimatedImpact: 'Lower drop-off on ${s.name}',
        clickCountThreshold: s.detectedElementsCount,
      ));
    }

    // Dead-end screens
    for (final s in deadEndScreens) {
      list.add(FrictionModel(
        id: 'fric_deadend_${s.id}',
        screenId: s.id,
        screenName: s.name,
        title: 'Unconnected Dead-End Screen',
        problemDescription: '"${s.name}" has no outgoing navigation transition to continue the flow.',
        severity: FrictionSeverity.high,
        recommendation: 'Connect "${s.name}" to the next screen in Flow Builder or add a clear exit CTA.',
        estimatedImpact: 'Eliminates abrupt user dead-end',
        clickCountThreshold: 1,
      ));
    }

    // Self-loops / retry cycles
    for (final edge in loopEdges) {
      final screenName = screenById[edge.sourceScreenId]?.name ?? edge.sourceScreenId;
      list.add(FrictionModel(
        id: 'fric_loop_${edge.id}',
        screenId: edge.sourceScreenId,
        screenName: screenName,
        title: 'Navigation Loop Detected on $screenName',
        problemDescription:
            'Transition "${edge.actionLabel}" loops back to "$screenName", indicating repeated validation or retry friction.',
        severity: FrictionSeverity.medium,
        recommendation: 'Add inline validation and clear recovery guidance before users trigger "${edge.actionLabel}".',
        estimatedImpact: 'Fewer repeated retries',
        clickCountThreshold: 2,
      ));
    }

    // Excessive step depth
    if (edges.length > 5 && screens.isNotEmpty) {
      list.add(FrictionModel(
        id: 'fric_depth_${screens.last.id}',
        screenId: screens.last.id,
        screenName: screens.last.name,
        title: 'Long Multi-Step Flow (${edges.length} Transitions)',
        problemDescription:
            'This journey requires ${edges.length} transitions across ${screens.length} screens to complete.',
        severity: edges.length >= 7 ? FrictionSeverity.high : FrictionSeverity.medium,
        recommendation: 'Consolidate adjacent low-density screens to reduce step count toward 3–4 transitions.',
        estimatedImpact: 'Shorter time-to-completion',
        clickCountThreshold: edges.length,
      ));
    }

    return list;
  }

  static List<RecommendationModel> _buildRecommendations(
    List<ScreenModel> screens,
    List<FlowEdgeModel> edges,
    List<ScreenModel> deadEndScreens,
    List<FlowEdgeModel> loopEdges,
  ) {
    final recs = <RecommendationModel>[];
    if (screens.isEmpty) return recs;

    if (edges.length > 5) {
      recs.add(RecommendationModel(
        id: 'rec_depth',
        category: 'Navigation & Clicks',
        title: 'Reduce Flow Length (${edges.length} Transitions)',
        description:
            'Current flow spans ${screens.length} screens and ${edges.length} transitions. Shorter paths correlate with higher task completion.',
        expectedImpact: 'High',
        actionStep: 'Merge adjacent single-purpose steps and remove redundant confirmation screens.',
      ));
    }

    final denseScreens = screens.where((s) => s.complexityScore > 70).toList();
    if (denseScreens.isNotEmpty) {
      final names = denseScreens.map((s) => s.name).take(2).join(', ');
      recs.add(RecommendationModel(
        id: 'rec_density',
        category: 'Layout & Hierarchy',
        title: 'De-Clutter High-Density Screens ($names)',
        description: '${denseScreens.length} screen(s) exceed the 70% complexity threshold.',
        expectedImpact: 'High',
        actionStep: 'Reduce simultaneous visual groups and highlight one primary CTA per viewport.',
      ));
    }

    if (deadEndScreens.isNotEmpty) {
      recs.add(RecommendationModel(
        id: 'rec_deadends',
        category: 'Navigation',
        title: 'Resolve ${deadEndScreens.length} Unconnected Screen(s)',
        description:
            'Unconnected screen(s): ${deadEndScreens.map((s) => s.name).join(', ')}. Users cannot progress forward.',
        expectedImpact: 'High',
        actionStep: 'Connect outgoing transitions in Flow Builder for every non-terminal screen.',
      ));
    }

    if (loopEdges.isNotEmpty) {
      recs.add(RecommendationModel(
        id: 'rec_loops',
        category: 'Error Prevention',
        title: 'Minimize Loop/Retry Transitions (${loopEdges.length})',
        description: 'Detected ${loopEdges.length} looping edge(s) where users repeat the same screen.',
        expectedImpact: 'Medium',
        actionStep: 'Add live field validation and clear error states so users succeed on the first attempt.',
      ));
    }

    if (recs.isEmpty) {
      recs.add(RecommendationModel(
        id: 'rec_validate',
        category: 'Validation',
        title: 'Flow Structure Looks Clean — Verify With Real Usability Testing',
        description:
            'All ${screens.length} screens are connected with balanced complexity and no detected loops or dead ends.',
        expectedImpact: 'Medium',
        actionStep: 'Run moderated user sessions or connect production analytics to validate real conversion rates.',
      ));
    }

    return recs;
  }

  static List<FunnelStepModel> _buildFunnelSteps(List<ScreenModel> screens, List<FlowEdgeModel> edges) {
    if (screens.isEmpty) return const [];

    int currentUsers = 1000;
    final steps = <FunnelStepModel>[];
    for (int i = 0; i < screens.length; i++) {
      final s = screens[i];
      final isLast = i == screens.length - 1;
      final hasLoop = edges.any((e) => e.sourceScreenId == s.id && (e.isLoop || e.targetScreenId == s.id));
      final dropFraction = isLast
          ? 0.0
          : (0.05 + (s.complexityScore / 400.0) + (hasLoop ? 0.08 : 0.0)).clamp(0.05, 0.45);
      final drop = (currentUsers * dropFraction).round();
      final remaining = (currentUsers - drop).clamp(0, currentUsers);
      final rate = currentUsers == 0 ? 0.0 : (remaining / currentUsers * 100).roundToDouble();

      final reason = isLast
          ? 'Terminal screen'
          : hasLoop
              ? 'Looping retry transition detected on ${s.name}'
              : s.complexityScore > 70
                  ? 'High screen density (${s.complexityScore.toInt()}%)'
                  : 'Estimated step attrition (heuristic model)';

      steps.add(FunnelStepModel(
        stepName: s.name,
        totalUsers: currentUsers,
        droppedUsers: drop,
        conversionRate: rate,
        dropOffReason: reason,
      ));
      currentUsers = remaining;
    }
    return steps;
  }
}
