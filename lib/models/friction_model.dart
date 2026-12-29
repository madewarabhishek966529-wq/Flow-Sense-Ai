enum FrictionSeverity { high, medium, low }

class FrictionModel {
  final String id;
  final String screenId;
  final String screenName;
  final String title;
  final String problemDescription;
  final FrictionSeverity severity;
  final String recommendation;
  final String estimatedImpact; // e.g. "+18% Conversion Rate"
  final int clickCountThreshold;

  FrictionModel({
    required this.id,
    required this.screenId,
    required this.screenName,
    required this.title,
    required this.problemDescription,
    required this.severity,
    required this.recommendation,
    required this.estimatedImpact,
    this.clickCountThreshold = 5,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'screenId': screenId,
      'screenName': screenName,
      'title': title,
      'problemDescription': problemDescription,
      'severity': severity.name,
      'recommendation': recommendation,
      'estimatedImpact': estimatedImpact,
      'clickCountThreshold': clickCountThreshold,
    };
  }

  factory FrictionModel.fromMap(Map<String, dynamic> map) {
    return FrictionModel(
      id: map['id'] ?? '',
      screenId: map['screenId'] ?? '',
      screenName: map['screenName'] ?? 'Screen',
      title: map['title'] ?? 'UX Friction Detected',
      problemDescription: map['problemDescription'] ?? '',
      severity: FrictionSeverity.values.firstWhere(
        (e) => e.name == map['severity'],
        orElse: () => FrictionSeverity.medium,
      ),
      recommendation: map['recommendation'] ?? '',
      estimatedImpact: map['estimatedImpact'] ?? '+10% Usability',
      clickCountThreshold: map['clickCountThreshold'] ?? 5,
    );
  }
}
