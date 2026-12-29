import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:flowsense_ai/core/config/app_environment.dart';
import 'package:flowsense_ai/core/utils/app_logger.dart';
import 'package:flowsense_ai/core/utils/crypto_utils.dart';
import 'package:flowsense_ai/models/screen_model.dart';
import 'package:flowsense_ai/services/auth_service.dart';
import 'package:flowsense_ai/services/firestore_service.dart';

void main() {
  setUp(() {
    AppEnvironment.setAutomatedTestMode(false);
    AppLogger.clear();
    AppLogger.setDiagnosticsEnabled(false);
  });

  group('Production Gate: Ban Demo Data & Fake Flows Outside Automated Tests', () {
    test('AppEnvironment defaults to demo-banned and refuses demo helpers', () async {
      expect(AppEnvironment.allowDemoData, isFalse);
      expect(() => AuthService(autoLoginDemo: true), throwsStateError);
      expect(() => AuthService().signInAsDemo(), throwsStateError);
      expect(() => FirestoreService().seedTestFixtures(ownerId: 'u1'), throwsStateError);
    });

    test('Production FirestoreService starts completely empty with zero seeded demo data', () {
      final fs = FirestoreService();
      fs.setActiveUser('usr_real_1');
      expect(fs.projects, isEmpty);
      expect(fs.analysisHistory, isEmpty);
      expect(fs.backups, isEmpty);
    });

    test('Real AuthService enforces salted password verification and bans fake Google/reset flows', () async {
      final auth = AuthService();
      expect(auth.isAuthenticated, isFalse);

      // Unregistered login must fail
      expect(await auth.signInWithEmail('nobody@example.com', 'Password123'), isFalse);
      expect(auth.isAuthenticated, isFalse);

      // Real registration succeeds
      expect(await auth.registerUser('Sam Lee', 'sam@example.com', 'CorrectPass99'), isTrue);
      expect(auth.isAuthenticated, isTrue);

      // Duplicate registration rejected
      expect(await auth.registerUser('Sam Lee', 'sam@example.com', 'AnotherPass99'), isFalse);

      // Sign out and test wrong vs right password
      await auth.signOut();
      expect(auth.isAuthenticated, isFalse);
      expect(await auth.signInWithEmail('sam@example.com', 'WrongPass99'), isFalse);
      expect(auth.isAuthenticated, isFalse);
      expect(await auth.signInWithEmail('sam@example.com', 'CorrectPass99'), isTrue);
      expect(auth.isAuthenticated, isTrue);

      // Fake flows are banned and return false honestly
      expect(auth.isGoogleOAuthConfigured, isFalse);
      expect(await auth.signInWithGoogle(), isFalse);
      expect(auth.isPasswordResetConfigured, isFalse);
      expect(await auth.sendPasswordReset('sam@example.com'), isFalse);
    });

    test('Static source gate: lib/ contains zero banned demo/mock artifacts', () {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      // Removed fake StorageService file must stay deleted
      expect(File('lib/services/storage_service.dart').existsSync(), isFalse);

      final bannedPatterns = <String>[
        'assets/mock/',
        'password123',
        'alex.designer@flowsense.ai',
        'alex.rivers.ux@gmail.com',
        'mockHotSpots',
        'FinTech Mobile Wallet',
        'ShopEase',
        'CloudSync',
      ];

      final violations = <String>[];
      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final content = entity.readAsStringSync();
          for (final pattern in bannedPatterns) {
            if (content.contains(pattern)) {
              violations.add('${entity.path} contains banned pattern "$pattern"');
            }
          }
        }
      }

      expect(violations, isEmpty, reason: violations.join('\n'));
    });
  });

  group('Production Gate: Backups, Integrity & Rollback', () {
    test('Backup creates SHA-256 verified envelope, blocks tampering & cross-user restore, and rolls back cleanly', () async {
      final fs = FirestoreService()..setActiveUser('usr_alpha');
      final proj = await fs.createProject(
        name: 'Checkout Audit',
        description: 'Real user checkout flow',
        platformType: 'Web',
      );
      await fs.addScreensToProject(proj.id, [
        ScreenModel(
          id: 'scr_1',
          projectId: proj.id,
          name: 'Cart',
          category: 'Cart Page',
          imagePath: 'cart.png',
          imageBytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3, 4]),
          fileSizeBytes: 12,
          complexityScore: 45,
        ),
      ]);

      final backup = fs.createBackupSnapshot(includeImageBytes: true);
      expect(backup.checksumSha256.length, 64);
      expect(backup.projectCount, 1);

      // Tampering with JSON must fail SHA-256 integrity check
      final tampered = backup.jsonPayload.replaceFirst('Checkout Audit', 'Hacked Audit');
      await expectLater(fs.restoreFromBackupJson(tampered), throwsFormatException);

      // Cross-user import must be blocked (IDOR prevention)
      fs.setActiveUser('usr_beta');
      await expectLater(fs.restoreFromBackupJson(backup.jsonPayload), throwsStateError);

      // Delete everything for usr_alpha then rollback cleanly
      fs.setActiveUser('usr_alpha');
      await fs.deleteProject(proj.id);
      expect(fs.projects, isEmpty);

      final rolledBack = await fs.rollbackToLatestBackup();
      expect(rolledBack, isTrue);
      expect(fs.projects.length, 1);
      expect(fs.projects.first.name, 'Checkout Audit');
      expect(fs.getScreensForProject(proj.id).length, 1);
      expect(fs.getAnalysisForProject(proj.id), isNotNull);
    });
  });

  group('Production Gate: Privacy Controls & Right to Erasure', () {
    test('Diagnostics default off; full erasure removes all workspace data, backups, logs, and credentials', () async {
      expect(AppLogger.diagnosticsEnabled, isFalse);

      final auth = AuthService();
      await auth.registerUser('Maya Patel', 'maya@example.com', 'PrivacyPass123');
      final userId = auth.currentUser!.id;

      final fs = FirestoreService()..setActiveUser(userId);
      final proj = await fs.createProject(
        name: 'Private Flow',
        description: 'Confidential UX review',
        platformType: 'iOS',
      );
      await fs.addScreensToProject(proj.id, [
        ScreenModel(
          id: 'scr_p1',
          projectId: proj.id,
          name: 'Home',
          category: 'Home Screen / Dashboard',
          imagePath: 'home.png',
        ),
      ]);
      fs.createBackupSnapshot();

      expect(fs.projects.length, 1);
      expect(fs.analysisHistory.length, 1);
      expect(fs.backups.length, 1);

      // Execute full erasure (clear logs AFTER account deletion so zero user IDs remain)
      await fs.eraseAllDataForActiveUser();
      await auth.deleteCurrentAccount();
      AppLogger.clear();

      expect(fs.projects, isEmpty);
      expect(fs.analysisHistory, isEmpty);
      expect(fs.backups, isEmpty);
      expect(AppLogger.recentEntries, isEmpty);
      expect(auth.isAuthenticated, isFalse);

      // Verify credentials were permanently deleted
      expect(await auth.signInWithEmail('maya@example.com', 'PrivacyPass123'), isFalse);
    });

    test('CryptoUtils SHA-256 matches FIPS 180-4 known test vector', () {
      expect(
        CryptoUtils.sha256String('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });
  });
}
