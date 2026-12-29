import 'ux_score_model.dart';
import 'friction_model.dart';
import 'simulation_model.dart';
import 'funnel_model.dart';
import 'complexity_model.dart';
import 'accessibility_model.dart';
import 'recommendation_model.dart';

class AnalysisModel {
  final String projectId;
  final DateTime analyzedAt;
  final UxScoreModel scores;
  final List<FrictionModel> frictionPoints;
  final List<SimulationModel> simulations;
  final List<FunnelStepModel> funnelSteps;
  final List<ComplexityModel> complexityReports;
  final List<AccessibilityModel> accessibilityReports;
  final List<RecommendationModel> recommendations;
  final int totalClicksRequired;
  final String primaryBottleneckScreen;

  AnalysisModel({
    required this.projectId,
    DateTime? analyzedAt,
    required this.scores,
    required this.frictionPoints,
    required this.simulations,
    required this.funnelSteps,
    required this.complexityReports,
    required this.accessibilityReports,
    required this.recommendations,
    this.totalClicksRequired = 7,
    this.primaryBottleneckScreen = 'Checkout Screen',
  }) : analyzedAt = analyzedAt ?? DateTime.now();
}
