import '../models/screen_model.dart';
import '../models/flow_model.dart';
import '../models/simulation_model.dart';
import '../core/config/constants.dart';

/// Deterministic heuristic persona model derived strictly from the project's real screens and edges.
class SimulationEngine {
  static List<SimulationModel> runSimulations(
    List<ScreenModel> screens,
    List<FlowEdgeModel> edges, {
    int deadEndCount = 0,
    int loopCount = 0,
  }) {
    if (screens.isEmpty) return const [];

    final avgComplexity =
        screens.fold<double>(0.0, (sum, s) => sum + s.complexityScore) / screens.length;
    final denseScreens = screens.where((s) => s.complexityScore > 70).map((s) => s.name).toList();
    final baseSteps = edges.isEmpty ? screens.length : edges.length;

    return AppConstants.personas.map((p) {
      final String id = p['id']!;
      final String name = p['name']!;

      late final double sensitivity;
      late final int extraSteps;
      switch (id) {
        case 'first_time':
          sensitivity = 1.25;
          extraSteps = (denseScreens.length + loopCount).clamp(0, 4);
          break;
        case 'experienced':
          sensitivity = 0.7;
          extraSteps = loopCount;
          break;
        case 'elderly':
          sensitivity = 1.5;
          extraSteps = (denseScreens.length + deadEndCount + 1).clamp(1, 5);
          break;
        case 'power':
        default:
          sensitivity = 0.5;
          extraSteps = 0;
          break;
      }

      final penalty = ((avgComplexity * 0.35) + (deadEndCount * 12.0) + (loopCount * 8.0)) * sensitivity;
      final completionRate = (98.0 - penalty).clamp(25.0, 98.0).roundToDouble();
      final dropoff = (100.0 - completionRate).roundToDouble();
      final confusion = ((denseScreens.length + deadEndCount + loopCount) * sensitivity).clamp(0.0, 10.0);
      final steps = (baseSteps + extraSteps).clamp(1, 30);

      final painPoints = <String>[
        if (denseScreens.isNotEmpty) 'High screen density on: ${denseScreens.take(2).join(', ')}',
        if (deadEndCount > 0) '$deadEndCount unconnected dead-end screen(s)',
        if (loopCount > 0) '$loopCount retry/loop transition(s)',
        if (denseScreens.isEmpty && deadEndCount == 0 && loopCount == 0)
          'No structural blockers detected in heuristic graph model',
      ];

      final summary =
          'Heuristic estimate across ${screens.length} screen(s) and ${edges.length} edge(s) '
          '(avg complexity ${avgComplexity.toInt()}%, $deadEndCount dead ends, $loopCount loops).';

      return SimulationModel(
        id: 'sim_$id',
        personaId: id,
        personaName: name,
        completionRate: completionRate,
        confusionPointsCount: confusion,
        dropoffRisk: dropoff,
        averageStepsToTask: steps,
        predictedPainPoints: painPoints,
        behaviorSummary: summary,
      );
    }).toList();
  }
}
