class HotSpot {
  final double x; // Normalized 0.0 - 1.0
  final double y; // Normalized 0.0 - 1.0
  final double intensity; // 0.0 - 1.0
  final double radius; // pixels
  final String label;

  HotSpot({
    required this.x,
    required this.y,
    required this.intensity,
    this.radius = 45.0,
    this.label = 'Tap Zone',
  });

  Map<String, dynamic> toMap() {
    return {
      'x': x,
      'y': y,
      'intensity': intensity,
      'radius': radius,
      'label': label,
    };
  }

  factory HotSpot.fromMap(Map<String, dynamic> map) {
    return HotSpot(
      x: (map['x'] as num?)?.toDouble() ?? 0.5,
      y: (map['y'] as num?)?.toDouble() ?? 0.5,
      intensity: (map['intensity'] as num?)?.toDouble() ?? 0.8,
      radius: (map['radius'] as num?)?.toDouble() ?? 45.0,
      label: map['label'] ?? 'Tap Zone',
    );
  }
}

class HeatmapModel {
  final String screenId;
  final String screenName;
  final String heatmapType; // Attention, Tap, Ignored
  final List<HotSpot> hotSpots;

  HeatmapModel({
    required this.screenId,
    required this.screenName,
    this.heatmapType = 'Attention',
    required this.hotSpots,
  });
}
