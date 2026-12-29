class FunnelStepModel {
  final String stepName;
  final int totalUsers;
  final int droppedUsers;
  final double conversionRate; // %
  final String dropOffReason;

  FunnelStepModel({
    required this.stepName,
    required this.totalUsers,
    required this.droppedUsers,
    required this.conversionRate,
    this.dropOffReason = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'stepName': stepName,
      'totalUsers': totalUsers,
      'droppedUsers': droppedUsers,
      'conversionRate': conversionRate,
      'dropOffReason': dropOffReason,
    };
  }

  factory FunnelStepModel.fromMap(Map<String, dynamic> map) {
    return FunnelStepModel(
      stepName: map['stepName'] ?? '',
      totalUsers: map['totalUsers'] ?? 100,
      droppedUsers: map['droppedUsers'] ?? 10,
      conversionRate: (map['conversionRate'] as num?)?.toDouble() ?? 90.0,
      dropOffReason: map['dropOffReason'] ?? '',
    );
  }
}
