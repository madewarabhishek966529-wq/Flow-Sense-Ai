import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flowsense_ai/core/config/app_environment.dart';
import 'package:flowsense_ai/core/utils/validators.dart';
import 'package:flowsense_ai/main.dart';
import 'package:flowsense_ai/repositories/auth_repository.dart';
import 'package:flowsense_ai/services/auth_service.dart';
import 'package:flowsense_ai/services/firestore_service.dart';

void main() {
  tearDown(() => AppEnvironment.setAutomatedTestMode(false));

  group('P0 #22 Validators, Sanitization & Magic Bytes', () {
    test('email validation rejects invalid and accepts valid emails', () {
      expect(Validators.validateEmail(''), isNotNull);
      expect(Validators.validateEmail('not-an-email'), isNotNull);
      expect(Validators.validateEmail('user@domain'), isNotNull);
      expect(Validators.validateEmail('designer@flowsense.ai'), isNull);
    });

    test('password validation enforces length bounds', () {
      expect(Validators.validatePassword('12345'), isNotNull);
      expect(Validators.validatePassword('123456'), isNull);
      expect(Validators.validatePassword('1234567', isRegistration: true), isNotNull);
      expect(Validators.validatePassword('12345678', isRegistration: true), isNull);
    });

    test('sanitizeFileName blocks path traversal and special characters', () {
      expect(Validators.sanitizeFileName('../../etc/passwd'), 'etc_passwd');
      expect(Validators.sanitizeFileName('My Flow / v2\\test:*?'), 'My_Flow_v2_test');
      expect(Validators.sanitizeFileName('   '), 'FlowSense_Report');
    });

    test('safeInitial handles empty and whitespace names without RangeError', () {
      expect(Validators.safeInitial(null), 'U');
      expect(Validators.safeInitial(''), 'U');
      expect(Validators.safeInitial('   '), 'U');
      expect(Validators.safeInitial('alex'), 'A');
    });

    test('validateUploadFile enforces allowlist, size limit, safe names, and real image magic bytes', () {
      final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0]);
      final jpegBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0, 0, 0, 0, 0]);
      final spoofedExe = Uint8List.fromList([0x4D, 0x5A, 0x90, 0x00, 0, 0, 0, 0, 0, 0, 0, 0]);

      expect(Validators.validateUploadFile(name: 'screen.png', sizeBytes: 1024, bytes: pngBytes), isNull);
      expect(Validators.validateUploadFile(name: 'photo.jpg', sizeBytes: 2048, bytes: jpegBytes), isNull);
      expect(Validators.validateUploadFile(name: 'spoof.png', sizeBytes: 1024, bytes: spoofedExe), isNotNull);
      expect(Validators.validateUploadFile(name: 'payload.exe', sizeBytes: 100), isNotNull);
      expect(Validators.validateUploadFile(name: 'fake.png.js', sizeBytes: 100), isNotNull);
      expect(Validators.validateUploadFile(name: '../escape.png', sizeBytes: 100), isNotNull);
      expect(Validators.validateUploadFile(name: 'empty.png', sizeBytes: 0), isNotNull);
      expect(
        Validators.validateUploadFile(name: 'huge.png', sizeBytes: Validators.maxUploadBytes + 1),
        isNotNull,
      );
    });
  });

  group('P0 #21 Authorization & IDOR Isolation', () {
    test('users cannot access or delete another user projects by ID', () async {
      AppEnvironment.setAutomatedTestMode(true);
      final fs = FirestoreService()..seedTestFixtures(ownerId: 'usr_owner_a');
      expect(fs.getProjectById('proj_1'), isNotNull);
      expect(fs.getScreensForProject('proj_1'), isNotEmpty);

      // Switch to another user (IDOR attempt against proj_1)
      fs.setActiveUser('usr_other_999');
      expect(fs.projects, isEmpty);
      expect(fs.getProjectById('proj_1'), isNull);
      expect(fs.getScreensForProject('proj_1'), isEmpty);
      expect(fs.getEdgesForProject('proj_1'), isEmpty);
      expect(fs.getAnalysisForProject('proj_1'), isNull);

      // Attempt to delete User A project as User B must be ignored
      await fs.deleteProject('proj_1');
      fs.setActiveUser('usr_owner_a');
      expect(fs.getProjectById('proj_1'), isNotNull);
    });

    test('unauthenticated user cannot create project', () async {
      final fs = FirestoreService();
      fs.setActiveUser(null);
      expect(
        () => fs.createProject(name: 'Test', description: 'Desc', platformType: 'Web'),
        throwsStateError,
      );
    });
  });

  group('P0 #16 & #23 Auth Guard, Session Expiry & No Hardcoded Credentials', () {
    testWidgets('unauthenticated user lands on Login with empty fields and no demo button in prod mode', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: FlowSenseAiApp(),
        ),
      );

      await tester.pumpAndSettle(const Duration(seconds: 2));

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('password123'), findsNothing);
      expect(find.text('Continue with Demo Account'), findsNothing);
      expect(find.text('Test Fixture Account (Tests Only)'), findsNothing);
    });

    testWidgets('expired session immediately redirects back to Login with notice', (tester) async {
      final auth = AuthService();
      await tester.runAsync(() => auth.registerUser('Jane Doe', 'jane@example.com', 'StrongPass123'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWith((ref) => auth),
          ],
          child: const FlowSenseAiApp(),
        ),
      );

      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.text('FlowSense AI Dashboard'), findsOneWidget);

      auth.expireSession();
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.textContaining('session expired'), findsOneWidget);
    });

    testWidgets('invalid login input is blocked by Form validation', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: FlowSenseAiApp(),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 2));

      final signInBtn = find.widgetWithText(ElevatedButton, 'Sign In to Dashboard');
      await tester.ensureVisible(signInBtn);
      await tester.tap(signInBtn);
      await tester.pumpAndSettle();

      expect(find.text('Email address is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
    });
  });
}
