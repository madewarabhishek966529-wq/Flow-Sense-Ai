class ScreenModel {
  final String id;
  final String projectId;
  final String name;
  final String category; // Login, Cart, Checkout, etc.
  final String imagePath; // Local path or web URL or mock data identifier
  final int orderIndex;
  final double complexityScore; // 0-100%
  final int detectedElementsCount;
  final List<String> detectedButtons;
  final List<String> detectedInputs;
  final double dx; // X position on visual flow canvas
  final double dy; // Y position on visual flow canvas

  ScreenModel({
    required this.id,
    required this.projectId,
    required this.name,
    required this.category,
    required this.imagePath,
    this.orderIndex = 0,
    this.complexityScore = 45.0,
    this.detectedElementsCount = 8,
    this.detectedButtons = const [],
    this.detectedInputs = const [],
    this.dx = 100.0,
    this.dy = 100.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'projectId': projectId,
      'name': name,
      'category': category,
      'imagePath': imagePath,
      'orderIndex': orderIndex,
      'complexityScore': complexityScore,
      'detectedElementsCount': detectedElementsCount,
      'detectedButtons': detectedButtons,
      'detectedInputs': detectedInputs,
      'dx': dx,
      'dy': dy,
    };
  }

  factory ScreenModel.fromMap(Map<String, dynamic> map) {
    return ScreenModel(
      id: map['id'] ?? '',
      projectId: map['projectId'] ?? '',
      name: map['name'] ?? '',
      category: map['category'] ?? 'Custom Screen',
      imagePath: map['imagePath'] ?? '',
      orderIndex: map['orderIndex'] ?? 0,
      complexityScore: (map['complexityScore'] as num?)?.toDouble() ?? 45.0,
      detectedElementsCount: map['detectedElementsCount'] ?? 8,
      detectedButtons: List<String>.from(map['detectedButtons'] ?? []),
      detectedInputs: List<String>.from(map['detectedInputs'] ?? []),
      dx: (map['dx'] as num?)?.toDouble() ?? 100.0,
      dy: (map['dy'] as num?)?.toDouble() ?? 100.0,
    );
  }

  ScreenModel copyWith({
    String? id,
    String? projectId,
    String? name,
    String? category,
    String? imagePath,
    int? orderIndex,
    double? complexityScore,
    int? detectedElementsCount,
    List<String>? detectedButtons,
    List<String>? detectedInputs,
    double? dx,
    double? dy,
  }) {
    return ScreenModel(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      name: name ?? this.name,
      category: category ?? this.category,
      imagePath: imagePath ?? this.imagePath,
      orderIndex: orderIndex ?? this.orderIndex,
      complexityScore: complexityScore ?? this.complexityScore,
      detectedElementsCount: detectedElementsCount ?? this.detectedElementsCount,
      detectedButtons: detectedButtons ?? this.detectedButtons,
      detectedInputs: detectedInputs ?? this.detectedInputs,
      dx: dx ?? this.dx,
      dy: dy ?? this.dy,
    );
  }
}
