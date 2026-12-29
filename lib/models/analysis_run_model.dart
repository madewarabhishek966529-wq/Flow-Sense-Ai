class AnalysisRunRecord {
  final String id;
  final String ownerId;
  final String projectId;
  final String projectName;
  final DateTime analyzedAt;
  final double overallUxScore;
  final int frictionCount;
  final int screenCount;
  final String status;

  AnalysisRunRecord({
    required this.id,
    required this.ownerId,
    required this.projectId,
    required this.projectName,
    required this.analyzedAt,
    required this.overallUxScore,
    required this.frictionCount,
    required this.screenCount,
    this.status = 'Completed',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerId': ownerId,
      'projectId': projectId,
      'projectName': projectName,
      'analyzedAt': analyzedAt.toUtc().toIso8601String(),
      'overallUxScore': overallUxScore,
      'frictionCount': frictionCount,
      'screenCount': screenCount,
      'status': status,
    };
  }

  factory AnalysisRunRecord.fromMap(Map<String, dynamic> map) {
    return AnalysisRunRecord(
      id: map['id'] as String? ?? '',
      ownerId: map['ownerId'] as String? ?? '',
      projectId: map['projectId'] as String? ?? '',
      projectName: map['projectName'] as String? ?? '',
      analyzedAt: DateTime.tryParse(map['analyzedAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      overallUxScore: (map['overallUxScore'] as num?)?.toDouble() ?? 0.0,
      frictionCount: map['frictionCount'] as int? ?? 0,
      screenCount: map['screenCount'] as int? ?? 0,
      status: map['status'] as String? ?? 'Completed',
    );
  }
}
