import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flowsense_ai/core/utils/app_logger.dart';
import 'package:flowsense_ai/features/heatmaps/heatmap_screen.dart';
import 'package:flowsense_ai/features/profile/profile_screen.dart';
import 'package:flowsense_ai/models/heatmap_model.dart';
import 'package:flowsense_ai/repositories/auth_repository.dart';
import 'package:flowsense_ai/widgets/attention_overlay_widget.dart';

void main() {
  group('P1 #25 Heatmap Gradient Crash Fix', () {
    testWidgets('HeatmapOverlayPainter renders Attention, Tap, and Ignored without ArgumentError', (tester) async {
      final spots = [HotSpot(x: 0.5, y: 0.5, intensity: 0.9, radius: 40)];

      for (final mode in ['Attention', 'Tap', 'Ignored']) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 300,
                height: 500,
                child: CustomPaint(
                  painter: HeatmapOverlayPainter(hotSpots: spots, heatmapMode: mode),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Mode $mode should not throw');
      }
    });

    testWidgets('HeatmapScreen switches between all 3 modes cleanly', (tester) async {
      tester.view.physicalSize = const Size(1024, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: HeatmapScreen(projectId: 'proj_1')),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tap Zones'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Ignored Areas'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('P1 #26 Structured Logger & Honest Settings', () {
    test('AppLogger redacts secrets and caps ring buffer', () {
      AppLogger.clear();
      AppLogger.info('auth_attempt', {'password': 'secretValue', 'api_key': '1234', 'screen': 'login'});
      expect(AppLogger.recentEntries.length, 1);
      final ctx = AppLogger.recentEntries.first.context;
      expect(ctx['password'], '[REDACTED]');
      expect(ctx['api_key'], '[REDACTED]');
      expect(ctx['screen'], 'login');

      for (int i = 0; i < 120; i++) {
        AppLogger.info('evt_$i');
      }
      expect(AppLogger.recentEntries.length, 100);
    });

    testWidgets('SettingsScreen dark mode toggle updates themeModeProvider and shows local mode', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(container.read(themeModeProvider), ThemeMode.dark);
      expect(find.text('LOCAL'), findsOneWidget);
      expect(find.text('Firebase Connection Status'), findsNothing);

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      expect(container.read(themeModeProvider), ThemeMode.light);
    });
  });
}
