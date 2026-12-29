import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/config/router.dart';
import 'core/utils/app_logger.dart';
import 'repositories/auth_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    AppLogger.error(
      'flutter_framework_error',
      error: details.exception,
      stackTrace: details.stack,
      context: {'library': details.library ?? 'unknown'},
    );
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    AppLogger.error(
      'unhandled_platform_error',
      error: error,
      stackTrace: stack,
    );
    return true;
  };

  // Show friendly fallback UI instead of exposing raw stack traces
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: AppColors.darkSurface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.error_outline, color: AppColors.warningOrange, size: 36),
              SizedBox(height: 8),
              Text(
                'Something went wrong rendering this section.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 4),
              Text(
                'Try navigating back or refreshing the view.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  };

  runApp(
    const ProviderScope(
      child: FlowSenseAiApp(),
    ),
  );
}

class FlowSenseAiApp extends ConsumerWidget {
  const FlowSenseAiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'FlowSense AI - User Flow Analysis',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
