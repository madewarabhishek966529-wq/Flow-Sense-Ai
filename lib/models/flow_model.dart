class FlowEdgeModel {
  final String id;
  final String projectId;
  final String sourceScreenId;
  final String targetScreenId;
  final String actionLabel; // e.g. "Click Tap", "Submit Form", "Swipe Right"
  final bool isLoop;
  final bool isDeadEnd;

  FlowEdgeModel({
    required this.id,
    required this.projectId,
    required this.sourceScreenId,
    required this.targetScreenId,
    this.actionLabel = 'Tap CTA',
    this.isLoop = false,
    this.isDeadEnd = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'projectId': projectId,
      'sourceScreenId': sourceScreenId,
      'targetScreenId': targetScreenId,
      'actionLabel': actionLabel,
      'isLoop': isLoop,
      'isDeadEnd': isDeadEnd,
    };
  }

  factory FlowEdgeModel.fromMap(Map<String, dynamic> map) {
    return FlowEdgeModel(
      id: map['id'] ?? '',
      projectId: map['projectId'] ?? '',
      sourceScreenId: map['sourceScreenId'] ?? '',
      targetScreenId: map['targetScreenId'] ?? '',
      actionLabel: map['actionLabel'] ?? 'Tap CTA',
      isLoop: map['isLoop'] ?? false,
      isDeadEnd: map['isDeadEnd'] ?? false,
    );
  }
}
