import 'package:flutter/foundation.dart';

/// Strict production guardrail that bans demo data and fake flows outside automated tests.
class AppEnvironment {
  static bool _automatedTestMode = false;

  /// True only when explicitly enabled by automated tests in non-release builds.
  static bool get isAutomatedTest => !kReleaseMode && _automatedTestMode;

  /// Demo fixtures and synthetic test shortcuts are banned everywhere outside automated tests.
  static bool get allowDemoData => isAutomatedTest;

  /// Enables or disables automated-test-only demo helpers. Always throws in release builds.
  static void setAutomatedTestMode(bool enabled) {
    if (enabled && kReleaseMode) {
      throw StateError('Automated test / demo mode is permanently banned in release builds.');
    }
    _automatedTestMode = enabled;
  }

  /// Guard that refuses execution of any demo seed or fake flow outside automated tests.
  static void assertDemoAllowed(String source) {
    if (!allowDemoData) {
      throw StateError('Demo data or fake flow "$source" is banned outside automated tests.');
    }
  }
}
