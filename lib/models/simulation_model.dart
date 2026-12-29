class SimulationModel {
  final String id;
  final String personaId;
  final String personaName;
  final double completionRate; // 0-100%
  final double confusionPointsCount;
  final double dropoffRisk; // 0-100%
  final int averageStepsToTask;
  final List<String> predictedPainPoints;
  final String behaviorSummary;

  SimulationModel({
    required this.id,
    required this.personaId,
    required this.personaName,
    required this.completionRate,
    required this.confusionPointsCount,
    required this.dropoffRisk,
    required this.averageStepsToTask,
    required this.predictedPainPoints,
    required this.behaviorSummary,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'personaId': personaId,
      'personaName': personaName,
      'completionRate': completionRate,
      'confusionPointsCount': confusionPointsCount,
      'dropoffRisk': dropoffRisk,
      'averageStepsToTask': averageStepsToTask,
      'predictedPainPoints': predictedPainPoints,
      'behaviorSummary': behaviorSummary,
    };
  }

  factory SimulationModel.fromMap(Map<String, dynamic> map) {
    return SimulationModel(
      id: map['id'] ?? '',
      personaId: map['personaId'] ?? 'first_time',
      personaName: map['personaName'] ?? 'First-Time User',
      completionRate: (map['completionRate'] as num?)?.toDouble() ?? 75.0,
      confusionPointsCount: (map['confusionPointsCount'] as num?)?.toDouble() ?? 2.0,
      dropoffRisk: (map['dropoffRisk'] as num?)?.toDouble() ?? 25.0,
      averageStepsToTask: map['averageStepsToTask'] ?? 5,
      predictedPainPoints: List<String>.from(map['predictedPainPoints'] ?? []),
      behaviorSummary: map['behaviorSummary'] ?? '',
    );
  }
}
