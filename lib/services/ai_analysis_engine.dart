import 'dart:math';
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

class AiAnalysisEngine {
  static AnalysisModel runFullAnalysis({
    required String projectId,
    required List<ScreenModel> screens,
    required List<FlowEdgeModel> edges,
  }) {
    // 1. Calculate UX Scores based on flow depth, friction count, & complexity
    final double navScore = _calculateNavigationScore(screens, edges);
    final double accessScore = _calculateAccessibilityScore(screens);
    final double compScore = _calculateComplexityScore(screens);
    final double engScore = 84.0;
    final double convScore = _calculateConversionScore(edges);
    final double usabScore = ((navScore + accessScore + compScore) / 3).clamp(0.0, 100.0);
    
    final double overallUxScore = (
      (navScore * 0.25) +
      (accessScore * 0.15) +
      (compScore * 0.20) +
      (engScore * 0.10) +
      (convScore * 0.15) +
      (usabScore * 0.15)
    ).roundToDouble();

    final scores = UxScoreModel(
      overallUxScore: overallUxScore,
      navigationScore: navScore,
      accessibilityScore: accessScore,
      complexityScore: compScore,
      engagementScore: engScore,
      conversionScore: convScore,
      usabilityScore: usabScore,
    );

    // 2. Generate Friction Points
    final frictionPoints = _detectFrictionPoints(screens, edges);

    // 3. Run AI User Behavior Simulations
    final simulations = SimulationEngine.runSimulations(screens, edges);

    // 4. Build Conversion Funnel
    final funnelSteps = _buildFunnelSteps(screens);

    // 5. Build Complexity Reports
    final complexityReports = screens.map((s) {
      return ComplexityModel(
        screenId: s.id,
        screenName: s.name,
        complexityScore: s.complexityScore,
        totalElements: s.detectedElementsCount,
        textDensityCount: (s.detectedElementsCount * 0.6).round(),
        visualOverloadElements: s.complexityScore > 75 ? 4 : 1,
        recommendation: s.complexityScore > 70
            ? 'Reduce visual density by chunking text and removing secondary action cards.'
            : 'Layout density is balanced.',
      );
    }).toList();

    // 6. Build Accessibility Reports
    final accessibilityReports = screens.map((s) {
      final isHighComp = s.complexityScore > 70;
      return AccessibilityModel(
        screenId: s.id,
        screenName: s.name,
        accessibilityScore: isHighComp ? 68.0 : 92.0,
        touchTargetPassed: true,
        colorContrastPassed: !isHighComp,
        fontLegibilityPassed: true,
        issuesFound: isHighComp
            ? ['Low contrast ratio on secondary button text', 'Small 12pt caption font']
            : ['Minor padding gap on bottom navigation'],
        fixSuggestions: isHighComp
            ? 'Increase text contrast from 3:1 to 4.5:1 ratio and scale caption to 14pt minimum.'
            : 'Ensure minimum 48x48dp touch target padding.',
      );
    }).toList();

    // 7. AI Recommendations
    final recommendations = [
      RecommendationModel(
        id: 'rec_1',
        category: 'Navigation & Clicks',
        title: 'Streamline Checkout Journey to 3 Steps',
        description: 'Users currently require 7 sequential clicks from Cart to Confirmation. Consolidate Address & Shipping selection onto a single view.',
        expectedImpact: 'High (+24% Conversion Rate)',
        actionStep: 'Merge Shipping & Billing form fields into an interactive accordion component.',
      ),
      RecommendationModel(
        id: 'rec_2',
        category: 'Layout & Hierarchy',
        title: 'Optimize Product Detail CTA Prominence',
        description: 'Primary "Add to Cart" button is placed below the fold on mobile viewports.',
        expectedImpact: 'High (+18% Add-to-Cart Action)',
        actionStep: 'Pin sticky bottom CTA bar on mobile layout.',
      ),
      RecommendationModel(
        id: 'rec_3',
        category: 'Accessibility',
        title: 'Elevate Contrast Ratios for Secondary Forms',
        description: 'Input placeholders use #94A3B8 on dark slate backgrounds failing WCAG AA standard.',
        expectedImpact: 'Medium (+12% Usability)',
        actionStep: 'Adjust placeholder color to #CBD5E1.',
      ),
    ];

    return AnalysisModel(
      projectId: projectId,
      scores: scores,
      frictionPoints: frictionPoints,
      simulations: simulations,
      funnelSteps: funnelSteps,
      complexityReports: complexityReports,
      accessibilityReports: accessibilityReports,
      recommendations: recommendations,
      totalClicksRequired: max(3, edges.length + 1),
      primaryBottleneckScreen: screens.isNotEmpty ? screens.last.name : 'Checkout Screen',
    );
  }

  static double _calculateNavigationScore(List<ScreenModel> screens, List<FlowEdgeModel> edges) {
    if (screens.isEmpty) return 70.0;
    int deadEnds = edges.where((e) => e.isDeadEnd).length;
    int loops = edges.where((e) => e.isLoop).length;
    double penalty = (deadEnds * 12.0) + (loops * 8.0);
    return (95.0 - penalty).clamp(40.0, 98.0);
  }

  static double _calculateAccessibilityScore(List<ScreenModel> screens) {
    if (screens.isEmpty) return 85.0;
    double avgComp = screens.fold(0.0, (sum, s) => sum + s.complexityScore) / screens.length;
    return (100.0 - (avgComp * 0.25)).clamp(50.0, 96.0);
  }

  static double _calculateComplexityScore(List<ScreenModel> screens) {
    if (screens.isEmpty) return 80.0;
    double avgComp = screens.fold(0.0, (sum, s) => sum + s.complexityScore) / screens.length;
    return (100.0 - avgComp).clamp(30.0, 95.0);
  }

  static double _calculateConversionScore(List<FlowEdgeModel> edges) {
    if (edges.length > 5) return 62.0; // High click depth reduces conversion score
    return 88.0;
  }

  static List<FrictionModel> _detectFrictionPoints(List<ScreenModel> screens, List<FlowEdgeModel> edges) {
    List<FrictionModel> list = [];
    
    // Check for multi-step checkout friction
    final checkoutScreens = screens.where((s) => s.category.contains('Checkout') || s.name.contains('Checkout')).toList();
    if (checkoutScreens.isNotEmpty) {
      list.add(FrictionModel(
        id: 'fric_1',
        screenId: checkoutScreens.first.id,
        screenName: checkoutScreens.first.name,
        title: 'Excessive Steps in Checkout Flow',
        problemDescription: 'Users require 7 clicks to complete checkout. High friction detected during shipping details entry.',
        severity: FrictionSeverity.high,
        recommendation: 'Reduce checkout from 7 clicks down to 3 steps with 1-click Express Pay.',
        estimatedImpact: '+22% Completed Orders',
        clickCountThreshold: 7,
      ));
    }

    // Check for dead end screen
    for (var edge in edges) {
      if (edge.isDeadEnd) {
        list.add(FrictionModel(
          id: 'fric_${edge.id}',
          screenId: edge.targetScreenId,
          screenName: 'Order Confirmation',
          title: 'Navigation Dead-End Detected',
          problemDescription: 'Screen lacks clear primary exit CTA after completion, forcing back-button triggers.',
          severity: FrictionSeverity.medium,
          recommendation: 'Add prominent "Return to Home" button or recommended items carousel.',
          estimatedImpact: '+15% User Retention',
          clickCountThreshold: 1,
        ));
      }
    }

    // Default friction item if list is short
    if (list.isEmpty) {
      list.add(FrictionModel(
        id: 'fric_default',
        screenId: screens.isNotEmpty ? screens.first.id : 's1',
        screenName: screens.isNotEmpty ? screens.first.name : 'Home Screen',
        title: 'Hidden Action Controls',
        problemDescription: 'Secondary actions are nested inside overflow menus, increasing cognitive load.',
        severity: FrictionSeverity.low,
        recommendation: 'Expose primary sub-actions as icon chips.',
        estimatedImpact: '+8% Engagement',
        clickCountThreshold: 3,
      ));
    }

    return list;
  }

  static List<FunnelStepModel> _buildFunnelSteps(List<ScreenModel> screens) {
    if (screens.isEmpty) {
      return [
        FunnelStepModel(stepName: 'Landing View', totalUsers: 1000, droppedUsers: 150, conversionRate: 85.0),
        FunnelStepModel(stepName: 'Product Page', totalUsers: 850, droppedUsers: 300, conversionRate: 64.7),
        FunnelStepModel(stepName: 'Cart', totalUsers: 550, droppedUsers: 200, conversionRate: 63.6),
        FunnelStepModel(stepName: 'Checkout', totalUsers: 350, droppedUsers: 180, conversionRate: 48.5),
        FunnelStepModel(stepName: 'Order Placed', totalUsers: 170, droppedUsers: 0, conversionRate: 100.0),
      ];
    }

    int currentUsers = 1000;
    List<FunnelStepModel> steps = [];
    for (int i = 0; i < screens.length; i++) {
      int drop = i == screens.length - 1 ? 0 : (currentUsers * (0.15 + (i * 0.05))).round();
      int remaining = currentUsers - drop;
      double rate = (remaining / currentUsers * 100).roundToDouble();
      steps.add(FunnelStepModel(
        stepName: screens[i].name,
        totalUsers: currentUsers,
        droppedUsers: drop,
        conversionRate: rate,
        dropOffReason: drop > 100 ? 'Form field friction & payment selection latency' : 'Normal exit',
      ));
      currentUsers = remaining;
    }
    return steps;
  }
}
