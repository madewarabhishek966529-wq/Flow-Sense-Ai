class ProjectModel {
  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String platformType; // Android, iOS, Web, Desktop
  final int screenCount;
  final double overallUxScore;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String status; // Draft, Analyzed, Processing

  ProjectModel({
    required this.id,
    this.ownerId = 'usr_demo_101',
    required this.name,
    required this.description,
    required this.platformType,
    this.screenCount = 0,
    this.overallUxScore = 0.0,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.status = 'Analyzed',
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerId': ownerId,
      'name': name,
      'description': description,
      'platformType': platformType,
      'screenCount': screenCount,
      'overallUxScore': overallUxScore,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'status': status,
    };
  }

  factory ProjectModel.fromMap(Map<String, dynamic> map) {
    return ProjectModel(
      id: map['id'] ?? '',
      ownerId: map['ownerId'] ?? 'usr_demo_101',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      platformType: map['platformType'] ?? 'Android',
      screenCount: map['screenCount'] ?? 0,
      overallUxScore: (map['overallUxScore'] as num?)?.toDouble() ?? 0.0,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt']) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt']) ?? DateTime.now()
          : DateTime.now(),
      status: map['status'] ?? 'Analyzed',
    );
  }

  ProjectModel copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? description,
    String? platformType,
    int? screenCount,
    double? overallUxScore,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? status,
  }) {
    return ProjectModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      description: description ?? this.description,
      platformType: platformType ?? this.platformType,
      screenCount: screenCount ?? this.screenCount,
      overallUxScore: overallUxScore ?? this.overallUxScore,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      status: status ?? this.status,
    );
  }
}
