import 'dart:collection';
import 'package:flutter/foundation.dart';

class AppLogEntry {
  final DateTime timestamp;
  final String level;
  final String event;
  final Map<String, Object?> context;

  AppLogEntry({
    required this.timestamp,
    required this.level,
    required this.event,
    required this.context,
  });
}

class AppLogger {
  static const int _maxEntries = 100;
  static final RegExp _sensitiveKeyPattern = RegExp(
    r'(password|passwd|secret|token|cookie|authorization|api[_-]?key|email)',
    caseSensitive: false,
  );
  static final ListQueue<AppLogEntry> _buffer = ListQueue<AppLogEntry>();
  static bool _diagnosticsOptIn = false;

  static bool get diagnosticsEnabled => _diagnosticsOptIn;

  static void setDiagnosticsEnabled(bool enabled) {
    _diagnosticsOptIn = enabled;
  }

  static List<AppLogEntry> get recentEntries => List.unmodifiable(_buffer);

  static void clear() => _buffer.clear();

  static void info(String event, [Map<String, Object?> context = const {}]) {
    if (!_diagnosticsOptIn) return;
    _record('INFO', event, context);
  }

  static void warn(String event, [Map<String, Object?> context = const {}]) {
    if (!_diagnosticsOptIn) return;
    _record('WARN', event, context);
  }

  static void error(
    String event, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> context = const {},
  }) {
    _record('ERROR', event, {
      ...context,
      if (error != null) 'errorType': error.runtimeType.toString(),
      if (kDebugMode && stackTrace != null)
        'stackPreview': stackTrace.toString().split('\n').take(3).join(' | '),
    });
  }

  static void _record(String level, String event, Map<String, Object?> raw) {
    final sanitized = <String, Object?>{};
    raw.forEach((key, value) {
      sanitized[key] = _sensitiveKeyPattern.hasMatch(key) ? '[REDACTED]' : value;
    });

    final entry = AppLogEntry(
      timestamp: DateTime.now().toUtc(),
      level: level,
      event: event,
      context: sanitized,
    );
    _buffer.addLast(entry);
    while (_buffer.length > _maxEntries) {
      _buffer.removeFirst();
    }
    if (kDebugMode) {
      debugPrint('[${entry.timestamp.toIso8601String()}] [$level] $event $sanitized');
    }
  }
}
