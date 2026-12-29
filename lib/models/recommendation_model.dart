class RecommendationModel {
  final String id;
  final String category; // Navigation, Layout, Clicks, Accessibility, Conversion
  final String title;
  final String description;
  final String expectedImpact; // High, Medium, Low
  final String actionStep;

  RecommendationModel({
    required this.id,
    required this.category,
    required this.title,
    required this.description,
    required this.expectedImpact,
    required this.actionStep,
  });
}
