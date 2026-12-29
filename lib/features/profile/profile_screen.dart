import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/validators.dart';
import '../../widgets/glass_card.dart';
import '../../repositories/auth_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authServiceProvider);
    final firestore = ref.watch(firestoreServiceProvider);
    final user = auth.currentUser;
    final ownedProjects = firestore.projects;
    final totalScreens = ownedProjects.fold<int>(0, (sum, p) => sum + p.screenCount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Profile & Organization'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // User Header Card
            GlassCard(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.primaryCyan,
                    child: Text(
                      Validators.safeInitial(user?.displayName),
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.displayName ?? 'Workspace Member', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(user?.email ?? 'Signed out', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryCyan.withAlpha(40),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            user?.plan ?? 'Local Workspace',
                            style: const TextStyle(color: AppColors.primaryCyan, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Statistics Grid
            Row(
              children: [
                Expanded(
                  child: GlassCard(
                    child: Column(
                      children: [
                        Text('${ownedProjects.length}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        const Text('Projects Audited', style: TextStyle(fontSize: 12, color: Colors.grey), textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassCard(
                    child: Column(
                      children: [
                        Text('$totalScreens', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        const Text('Screens Analyzed', style: TextStyle(fontSize: 12, color: Colors.grey), textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Account Actions
            GlassCard(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.history, color: AppColors.primaryCyan),
                    title: const Text('Audit History'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/history'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.settings, color: AppColors.primaryCyan),
                    title: const Text('Settings & Theme'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/settings'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: AppColors.errorRed),
                    title: const Text('Sign Out', style: TextStyle(color: AppColors.errorRed)),
                    onTap: () async {
                      await auth.signOut();
                      if (context.mounted) {
                        context.go('/login');
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  double _aiConfidence = 85.0;
  bool _autoReconstructFlows = true;

  Future<void> _createBackup() async {
    try {
      final firestore = ref.read(firestoreServiceProvider);
      final record = firestore.createBackupSnapshot();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Backup snapshot created (${record.projectCount} project(s), SHA-256 ${record.checksumSha256.substring(0, 8)}…).',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create backup. Ensure you are signed in.')),
      );
    }
  }

  Future<void> _copyBackupJson() async {
    try {
      final firestore = ref.read(firestoreServiceProvider);
      final record = firestore.backups.isNotEmpty
          ? firestore.backups.first
          : firestore.createBackupSnapshot();
      await Clipboard.setData(ClipboardData(text: record.jsonPayload));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verified workspace backup JSON copied to clipboard.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to export backup JSON.')),
      );
    }
  }

  Future<void> _rollbackBackup() async {
    try {
      final firestore = ref.read(firestoreServiceProvider);
      final restored = await firestore.rollbackToLatestBackup();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            restored
                ? 'Workspace rolled back to latest verified snapshot.'
                : 'No backup snapshot available yet.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup verification failed; current workspace was preserved.')),
      );
    }
  }

  Future<void> _confirmEraseAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete All Data & Account?'),
        content: const Text(
          'This permanently deletes all projects, screens, analysis history, backup snapshots, logs, and local credentials for your account. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await ref.read(firestoreServiceProvider).eraseAllDataForActiveUser();
    await ref.read(authServiceProvider).deleteCurrentAccount();
    AppLogger.clear();
    if (mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final firestore = ref.watch(firestoreServiceProvider);
    final isDarkMode = themeMode == ThemeMode.dark;
    final backups = firestore.backups;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Release Controls')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Appearance & Theme', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('Dark Mode (Glassmorphism UI)'),
                  subtitle: const Text('Enable dark theme styling'),
                  value: isDarkMode,
                  activeTrackColor: AppColors.primaryCyan,
                  onChanged: (val) {
                    ref.read(themeModeProvider.notifier).state =
                        val ? ThemeMode.dark : ThemeMode.light;
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Heuristic Engine Thresholds', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Text('Screen Category Confidence: ${_aiConfidence.toInt()}%'),
                Slider(
                  value: _aiConfidence,
                  min: 50,
                  max: 99,
                  activeColor: AppColors.primaryCyan,
                  onChanged: (val) => setState(() => _aiConfidence = val),
                ),
                SwitchListTile(
                  title: const Text('Auto Reconstruct Navigation Paths'),
                  subtitle: const Text('Automatically connect sequential screens on upload'),
                  value: _autoReconstructFlows,
                  activeTrackColor: AppColors.primaryCyan,
                  onChanged: (val) => setState(() => _autoReconstructFlows = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Backups & Rollback Controls
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Backups & Rollback', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                Text(
                  backups.isEmpty
                      ? 'No backup snapshots stored yet.'
                      : '${backups.length} verified snapshot(s) stored | Latest SHA-256: ${backups.first.checksumSha256.substring(0, 12)}…',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _createBackup,
                      icon: const Icon(Icons.backup_outlined, size: 18),
                      label: const Text('Create Backup'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryCyan,
                        foregroundColor: Colors.black,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: backups.isEmpty ? null : _rollbackBackup,
                      icon: const Icon(Icons.restore, size: 18),
                      label: const Text('Rollback Latest'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _copyBackupJson,
                      icon: const Icon(Icons.copy_all_outlined, size: 18),
                      label: const Text('Copy Backup JSON'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Privacy & Data Governance Controls
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Privacy & Data Controls', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                const Text(
                  'All workspace data stays strictly on your device. No third-party analytics or ad trackers are active.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  title: const Text('Diagnostic Logging (Opt-In)'),
                  subtitle: const Text('Keep PII-redacted local operational logs for troubleshooting'),
                  value: AppLogger.diagnosticsEnabled,
                  activeTrackColor: AppColors.primaryCyan,
                  onChanged: (val) => setState(() => AppLogger.setDiagnosticsEnabled(val)),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        AppLogger.clear();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Local diagnostic logs cleared.')),
                        );
                      },
                      icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                      label: const Text('Clear Logs'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _confirmEraseAllData,
                      icon: const Icon(Icons.delete_forever_outlined, size: 18),
                      label: const Text('Delete All Data & Account'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.errorRed,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          GlassCard(
            child: ListTile(
              leading: const Icon(Icons.storage_outlined, color: AppColors.primaryCyan),
              title: const Text('Data & Engine Mode'),
              subtitle: const Text('Local on-device workspace (zero demo seeds; export backups before closing)'),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryCyan.withAlpha(40),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'LOCAL',
                  style: TextStyle(color: AppColors.primaryCyan, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
