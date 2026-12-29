class AccessibilityModel {
  final String screenId;
  final String screenName;
  final double accessibilityScore; // 0-100%
  final bool touchTargetPassed;
  final bool colorContrastPassed;
  final bool fontLegibilityPassed;
  final List<String> issuesFound;
  final String fixSuggestions;

  AccessibilityModel({
    required this.screenId,
    required this.screenName,
    required this.accessibilityScore,
    required this.touchTargetPassed,
    required this.colorContrastPassed,
    required this.fontLegibilityPassed,
    required this.issuesFound,
    required this.fixSuggestions,
  });
}
