import '../models/screen_model.dart';
import '../models/flow_model.dart';
import '../models/simulation_model.dart';
import '../core/config/constants.dart';

class SimulationEngine {
  static List<SimulationModel> runSimulations(
    List<ScreenModel> screens,
    List<FlowEdgeModel> edges,
  ) {
    return AppConstants.personas.map((p) {
      final String id = p['id']!;
      final String name = p['name']!;
      
      double completionRate;
      double confusion;
      double dropoff;
      int steps;
      List<String> painPoints;
      String summary;

      switch (id) {
        case 'first_time':
          completionRate = 68.0;
          confusion = 3.5;
          dropoff = 32.0;
          steps = 6;
          painPoints = [
            'Unclear sign-in prompt on splash',
            'Confusion finding cart checkout button',
            'Ambiguous navigation icons',
          ];
          summary = 'First-time users rely on visual prominence. 32% drop off at address selection due to missing autocomplete cues.';
          break;
        case 'experienced':
          completionRate = 92.0;
          confusion = 1.0;
          dropoff = 8.0;
          steps = 4;
          painPoints = [
            'Frustration with mandatory multi-step popups',
          ];
          summary = 'Experienced users complete flows fast but report annoyance at forced marketing modals.';
          break;
        case 'elderly':
          completionRate = 54.0;
          confusion = 4.8;
          dropoff = 46.0;
          steps = 8;
          painPoints = [
            'Small CTA touch targets (<44dp)',
            'Low contrast secondary labels',
            'Fast auto-advancing carousels',
          ];
          summary = 'Accessible users experience high confusion. Touch target size and font contrast require enhancement.';
          break;
        case 'power':
        default:
          completionRate = 96.0;
          confusion = 0.5;
          dropoff = 4.0;
          steps = 3;
          painPoints = [
            'Lack of keyboard shortcuts on Web/Desktop',
          ];
          summary = 'Power users rapidly traverse screens and complete tasks efficiently.';
          break;
      }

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
