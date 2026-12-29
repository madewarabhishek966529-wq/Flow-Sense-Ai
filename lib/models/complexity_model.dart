class ComplexityModel {
  final String screenId;
  final String screenName;
  final double complexityScore; // 0-100%
  final int totalElements;
  final int textDensityCount;
  final int visualOverloadElements;
  final String recommendation;

  ComplexityModel({
    required this.screenId,
    required this.screenName,
    required this.complexityScore,
    required this.totalElements,
    required this.textDensityCount,
    required this.visualOverloadElements,
    required this.recommendation,
  });
}
