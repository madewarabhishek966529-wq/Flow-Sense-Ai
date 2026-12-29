import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flowsense_ai/features/analysis/analysis_overview_screen.dart';
import 'package:flowsense_ai/features/dashboard/dashboard_screen.dart';
import 'package:flowsense_ai/features/flow_builder/interactive_flow_builder_screen.dart';
import 'package:flowsense_ai/features/heatmaps/heatmap_screen.dart';
import 'package:flowsense_ai/features/profile/profile_screen.dart';
import 'package:flowsense_ai/features/projects/create_project_dialog.dart';
import 'package:flowsense_ai/features/projects/project_detail_screen.dart';
import 'package:flowsense_ai/features/projects/project_list_screen.dart';
import 'package:flowsense_ai/features/upload/upload_screen.dart';
import 'package:flowsense_ai/repositories/auth_repository.dart';
import 'package:flowsense_ai/services/auth_service.dart';
import 'package:flowsense_ai/services/firestore_service.dart';
import 'package:flowsense_ai/services/report_service.dart';

void main() {
  group('P1 #8, #24 Optimistic Undo, Double-Tap & Edge Deduplication', () {
    test('deleteProject returns snapshot and restoreProject rolls back full project state', () async {
      final fs = FirestoreService();
      final beforeCount = fs.projects.length;
      final beforeScreens = fs.getScreensForProject('proj_1').length;

      final snapshot = await fs.deleteProject('proj_1');
      expect(snapshot, isNotNull);
      expect(fs.projects.length, beforeCount - 1);
      expect(fs.getProjectById('proj_1'), isNull);

      await fs.restoreProject(snapshot!);
      expect(fs.projects.length, beforeCount);
      expect(fs.getProjectById('proj_1'), isNotNull);
      expect(fs.getScreensForProject('proj_1').length, beforeScreens);
      expect(fs.getAnalysisForProject('proj_1'), isNotNull);
    });

    test('addFlowEdge rejects duplicate (source, target) routes and generates unique IDs', () async {
      final fs = FirestoreService();
      final initialEdges = fs.getEdgesForProject('proj_2').length;

      final first = await fs.addFlowEdge('proj_2', 's2_1', 's2_3', 'Shortcut');
      final duplicate = await fs.addFlowEdge('proj_2', 's2_1', 's2_3', 'Shortcut');

      expect(first, isTrue);
      expect(duplicate, isFalse);
      expect(fs.getEdgesForProject('proj_2').length, initialEdges + 1);
    });

    testWidgets('CreateProjectDialog blocks invalid empty submit and double-tap duplicate creation', (tester) async {
      final fs = FirestoreService();
      final initialCount = fs.projects.length;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [firestoreServiceProvider.overrideWith((ref) => fs)],
          child: const MaterialApp(home: Scaffold(body: CreateProjectDialog())),
        ),
      );

      // Invalid empty submit
      await tester.tap(find.text('Create Project'));
      await tester.pumpAndSettle();
      expect(find.text('Project name is required.'), findsOneWidget);
      expect(fs.projects.length, initialCount);

      // Valid submit + rapid double tap
      await tester.enterText(find.byType(TextFormField).first, 'Checkout Redesign');
      await tester.tap(find.text('Create Project'));
      await tester.tap(find.text('Create Project'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(fs.projects.length, initialCount + 1);
      expect(fs.projects.first.name, 'Checkout Redesign');
    });

    test('ReportService generates valid PDF bytes within timing budget', () async {
      final fs = FirestoreService();
      final project = fs.getProjectById('proj_1')!;
      final analysis = fs.getAnalysisForProject('proj_1')!;

      final sw = Stopwatch()..start();
      final bytes = await ReportService.generatePdfReport(project: project, analysis: analysis);
      sw.stop();

      expect(bytes.length, greaterThan(1000));
      // PDF magic header "%PDF"
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
      expect(sw.elapsedMilliseconds, lessThan(5000));
    });
  });

  group('P1 #11 Empty States & Accessibility Tab', () {
    testWidgets('0-project and unknown-ID screens show friendly EmptyStateView without StateError', (tester) async {
      final auth = AuthService(autoLoginDemo: false);
      await tester.runAsync(() => auth.registerUser('Fresh User', 'fresh@example.com', 'strongpass1'));

      final fs = FirestoreService()..setActiveUser(auth.currentUser!.id);
      expect(fs.projects, isEmpty);

      for (final screen in [
        const DashboardScreen(),
        const ProjectListScreen(),
        const ProjectDetailScreen(projectId: 'proj_1'), // Foreign ID -> access denied empty state
        const InteractiveFlowBuilderScreen(projectId: 'proj_1'),
        const AnalysisOverviewScreen(),
        const HeatmapScreen(projectId: 'proj_1'),
        const UploadScreen(),
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authServiceProvider.overrideWith((ref) => auth),
              firestoreServiceProvider.overrideWith((ref) => fs),
            ],
            child: MaterialApp(home: screen),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${screen.runtimeType} threw on empty state');
        expect(find.byType(ElevatedButton), findsWidgets);
      }
    });

    testWidgets('AnalysisOverviewScreen Complexity & Access tab renders both Complexity and WCAG reports', (tester) async {
      tester.view.physicalSize = const Size(1024, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: AnalysisOverviewScreen(projectId: 'proj_1')),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Complexity & Access'));
      await tester.pumpAndSettle();

      expect(find.text('Screen Complexity Reports'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -1000));
      await tester.pumpAndSettle();
      expect(find.text('Accessibility (WCAG AA) Reports'), findsOneWidget);
    });
  });

  group('P2 #2 Search Debounce & #18 Pagination', () {
    testWidgets('ProjectListScreen debounces search input and paginates >10 projects', (tester) async {
      final fs = FirestoreService();
      for (int i = 0; i < 12; i++) {
        await fs.createProject(name: 'Alpha Project $i', description: 'Flow $i', platformType: 'Web');
      }

      await tester.pumpWidget(
        ProviderScope(
          overrides: [firestoreServiceProvider.overrideWith((ref) => fs)],
          child: const MaterialApp(home: ProjectListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Should paginate to 10 initially and offer Load More
      await tester.drag(find.byType(ListView), const Offset(0, -2500));
      await tester.pumpAndSettle();
      expect(find.textContaining('Load More'), findsOneWidget);

      // Type search query -> should NOT filter immediately before 250ms debounce
      await tester.enterText(find.byType(TextField), 'CloudSync');
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('No matching projects'), findsNothing);

      // After debounce timer fires, filters cleanly to CloudSync
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('CloudSync Web SaaS Onboarding'), findsOneWidget);
    });
  });

  group('P1 #10 Responsive Matrix (360px, 768px, 1024px, 1440px, Landscape, 2.0x Text)', () {
    final viewports = <String, ({Size size, double textScale})>{
      'mobile_360': (size: const Size(360, 780), textScale: 1.0),
      'mobile_360_large_text': (size: const Size(360, 780), textScale: 2.0),
      'mobile_landscape': (size: const Size(780, 360), textScale: 1.0),
      'tablet_768': (size: const Size(768, 1024), textScale: 1.0),
      'desktop_1024': (size: const Size(1024, 768), textScale: 1.0),
      'desktop_1440': (size: const Size(1440, 900), textScale: 1.0),
    };

    for (final entry in viewports.entries) {
      testWidgets('zero RenderFlex overflow across core screens at ${entry.key}', (tester) async {
        tester.view.physicalSize = entry.value.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final overflowErrors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          if (details.exceptionAsString().contains('overflowed')) {
            overflowErrors.add(details);
          } else {
            prevOnError?.call(details);
          }
        };
        addTearDown(() => FlutterError.onError = prevOnError);

        final screens = <Widget>[
          const DashboardScreen(),
          const ProjectListScreen(),
          const ProjectDetailScreen(projectId: 'proj_1'),
          const InteractiveFlowBuilderScreen(projectId: 'proj_1'),
          const AnalysisOverviewScreen(projectId: 'proj_1'),
          const HeatmapScreen(projectId: 'proj_1'),
          const ProfileScreen(),
          const SettingsScreen(),
        ];

        for (final screen in screens) {
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(entry.value.textScale),
                  ),
                  child: child!,
                ),
                home: screen,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            overflowErrors,
            isEmpty,
            reason: 'Overflow on ${screen.runtimeType} at ${entry.key}: '
                '${overflowErrors.map((e) => e.exceptionAsString()).join('; ')}',
          );
        }
      });
    }
  });
}
