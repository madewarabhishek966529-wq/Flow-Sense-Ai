import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../core/config/app_environment.dart';
import '../core/utils/app_logger.dart';
import '../core/utils/crypto_utils.dart';
import '../core/utils/validators.dart';
import '../models/analysis_model.dart';
import '../models/analysis_run_model.dart';
import '../models/flow_model.dart';
import '../models/project_model.dart';
import '../models/screen_model.dart';
import 'ai_analysis_engine.dart';

class ProjectSnapshot {
  final ProjectModel project;
  final List<ScreenModel> screens;
  final List<FlowEdgeModel> edges;
  final AnalysisModel? analysis;
  final int originalIndex;

  ProjectSnapshot({
    required this.project,
    required this.screens,
    required this.edges,
    required this.analysis,
    required this.originalIndex,
  });
}

class WorkspaceBackupRecord {
  final String id;
  final String ownerId;
  final DateTime createdAt;
  final String checksumSha256;
  final String jsonPayload;
  final int projectCount;

  WorkspaceBackupRecord({
    required this.id,
    required this.ownerId,
    required this.createdAt,
    required this.checksumSha256,
    required this.jsonPayload,
    required this.projectCount,
  });
}

class FirestoreService extends ChangeNotifier {
  static const _uuid = Uuid();
  static const int backupSchemaVersion = 1;
  static const int _maxBackupsPerOwner = 5;

  final List<ProjectModel> _projects = [];
  final Map<String, List<ScreenModel>> _projectScreens = {};
  final Map<String, List<FlowEdgeModel>> _projectEdges = {};
  final Map<String, AnalysisModel> _projectAnalyses = {};
  final List<AnalysisRunRecord> _analysisHistory = [];
  final Map<String, ProjectModel> _idempotentCreates = {};
  final Map<String, List<WorkspaceBackupRecord>> _backupsByOwner = {};

  String? _activeUserId;
  String? _selectedProjectId;

  List<ProjectModel> get projects => List.unmodifiable(
        _projects.where((p) => _activeUserId != null && p.ownerId == _activeUserId),
      );

  List<AnalysisRunRecord> get analysisHistory => List.unmodifiable(
        _analysisHistory.where((r) => _activeUserId != null && r.ownerId == _activeUserId),
      );

  List<WorkspaceBackupRecord> get backups => List.unmodifiable(
        _activeUserId != null ? (_backupsByOwner[_activeUserId!] ?? const []) : const [],
      );

  String? get activeUserId => _activeUserId;

  ProjectModel? get activeProject {
    final selected = getProjectById(_selectedProjectId);
    if (selected != null) return selected;
    final owned = projects;
    return owned.isNotEmpty ? owned.first : null;
  }

  /// Production starts completely clean with ZERO demo data.
  FirestoreService();

  /// Test-only fixture seeder; permanently banned outside automated tests.
  void seedTestFixtures({required String ownerId}) {
    AppEnvironment.assertDemoAllowed('FirestoreService.seedTestFixtures');
    _activeUserId = ownerId;

    final p1 = ProjectModel(
      id: 'proj_1',
      ownerId: ownerId,
      name: 'Fixture Checkout Flow',
      description: 'Automated test fixture for multi-step checkout analysis.',
      platformType: 'Android',
      screenCount: 5,
      overallUxScore: 78.0,
      status: 'Analyzed',
    );

    final screensP1 = [
      ScreenModel(
        id: 's1',
        projectId: 'proj_1',
        name: 'Splash & Onboarding',
        category: 'Login Screen',
        imagePath: 'fixture_splash.png',
        orderIndex: 0,
        complexityScore: 35.0,
        detectedElementsCount: 5,
        dx: 60,
        dy: 80,
      ),
      ScreenModel(
        id: 's2',
        projectId: 'proj_1',
        name: 'Product Details',
        category: 'Product Page',
        imagePath: 'fixture_product.png',
        orderIndex: 1,
        complexityScore: 65.0,
        detectedElementsCount: 14,
        dx: 280,
        dy: 80,
      ),
      ScreenModel(
        id: 's3',
        projectId: 'proj_1',
        name: 'Cart Overview',
        category: 'Cart Page',
        imagePath: 'fixture_cart.png',
        orderIndex: 2,
        complexityScore: 50.0,
        detectedElementsCount: 9,
        dx: 500,
        dy: 80,
      ),
      ScreenModel(
        id: 's4',
        projectId: 'proj_1',
        name: 'Shipping Address Entry',
        category: 'Checkout Flow',
        imagePath: 'fixture_checkout.png',
        orderIndex: 3,
        complexityScore: 82.0,
        detectedElementsCount: 16,
        dx: 720,
        dy: 80,
      ),
      ScreenModel(
        id: 's5',
        projectId: 'proj_1',
        name: 'Payment & Confirmation',
        category: 'Payment Gateway',
        imagePath: 'fixture_payment.png',
        orderIndex: 4,
        complexityScore: 40.0,
        detectedElementsCount: 7,
        dx: 940,
        dy: 80,
      ),
    ];

    final edgesP1 = [
      FlowEdgeModel(id: 'e1', projectId: 'proj_1', sourceScreenId: 's1', targetScreenId: 's2', actionLabel: 'Select Item'),
      FlowEdgeModel(id: 'e2', projectId: 'proj_1', sourceScreenId: 's2', targetScreenId: 's3', actionLabel: 'Add to Cart'),
      FlowEdgeModel(id: 'e3', projectId: 'proj_1', sourceScreenId: 's3', targetScreenId: 's4', actionLabel: 'Checkout'),
      FlowEdgeModel(id: 'e4', projectId: 'proj_1', sourceScreenId: 's4', targetScreenId: 's5', actionLabel: 'Submit Address'),
      FlowEdgeModel(id: 'e5', projectId: 'proj_1', sourceScreenId: 's5', targetScreenId: 's5', actionLabel: 'Retry Payment', isLoop: true),
    ];

    final p2 = ProjectModel(
      id: 'proj_2',
      ownerId: ownerId,
      name: 'Fixture Workspace Onboarding',
      description: 'Automated test fixture for web onboarding.',
      platformType: 'Web',
      screenCount: 3,
      overallUxScore: 91.0,
      status: 'Analyzed',
    );

    final screensP2 = [
      ScreenModel(
        id: 's2_1',
        projectId: 'proj_2',
        name: 'Workspace Setup',
        category: 'Registration Screen',
        imagePath: 'fixture_saas1.png',
        orderIndex: 0,
        complexityScore: 40.0,
        dx: 80,
        dy: 80,
      ),
      ScreenModel(
        id: 's2_2',
        projectId: 'proj_2',
        name: 'Team Invite',
        category: 'Settings Screen',
        imagePath: 'fixture_saas2.png',
        orderIndex: 1,
        complexityScore: 45.0,
        dx: 300,
        dy: 80,
      ),
      ScreenModel(
        id: 's2_3',
        projectId: 'proj_2',
        name: 'Dashboard Workspace',
        category: 'Home Screen',
        imagePath: 'fixture_saas3.png',
        orderIndex: 2,
        complexityScore: 55.0,
        dx: 520,
        dy: 80,
      ),
    ];

    final edgesP2 = [
      FlowEdgeModel(id: 'e2_1', projectId: 'proj_2', sourceScreenId: 's2_1', targetScreenId: 's2_2', actionLabel: 'Next Step'),
      FlowEdgeModel(id: 'e2_2', projectId: 'proj_2', sourceScreenId: 's2_2', targetScreenId: 's2_3', actionLabel: 'Finish Setup'),
    ];

    _projects.addAll([p1, p2]);
    _projectScreens['proj_1'] = screensP1;
    _projectEdges['proj_1'] = edgesP1;
    final a1 = AiAnalysisEngine.runFullAnalysis(projectId: 'proj_1', screens: screensP1, edges: edgesP1);
    _projectAnalyses['proj_1'] = a1;
    _recordRun(p1.copyWith(overallUxScore: a1.scores.overallUxScore), a1, screensP1.length);

    _projectScreens['proj_2'] = screensP2;
    _projectEdges['proj_2'] = edgesP2;
    final a2 = AiAnalysisEngine.runFullAnalysis(projectId: 'proj_2', screens: screensP2, edges: edgesP2);
    _projectAnalyses['proj_2'] = a2;
    _recordRun(p2.copyWith(overallUxScore: a2.scores.overallUxScore), a2, screensP2.length);
    notifyListeners();
  }

  void setActiveUser(String? userId) {
    if (_activeUserId == userId) return;
    _activeUserId = userId;
    if (getProjectById(_selectedProjectId) == null) {
      _selectedProjectId = null;
    }
    notifyListeners();
  }

  void selectProject(String? projectId) {
    if (projectId == null) {
      _selectedProjectId = null;
      notifyListeners();
      return;
    }
    if (getProjectById(projectId) != null && _selectedProjectId != projectId) {
      _selectedProjectId = projectId;
      notifyListeners();
    }
  }

  /// Returns the project only if it exists AND belongs to the active user (prevents IDOR).
  ProjectModel? getProjectById(String? projectId) {
    if (projectId == null || projectId.isEmpty || _activeUserId == null) return null;
    for (final p in _projects) {
      if (p.id == projectId && p.ownerId == _activeUserId) {
        return p;
      }
    }
    return null;
  }

  void _recordRun(ProjectModel project, AnalysisModel analysis, int screenCount) {
    _analysisHistory.insert(
      0,
      AnalysisRunRecord(
        id: 'run_${_uuid.v4()}',
        ownerId: project.ownerId,
        projectId: project.id,
        projectName: project.name,
        analyzedAt: analysis.analyzedAt,
        overallUxScore: analysis.scores.overallUxScore,
        frictionCount: analysis.frictionPoints.length,
        screenCount: screenCount,
      ),
    );
  }

  Future<ProjectModel> createProject({
    required String name,
    required String description,
    required String platformType,
    String? idempotencyKey,
  }) async {
    final ownerId = _activeUserId;
    if (ownerId == null) {
      throw StateError('Authentication required to create a project.');
    }
    if (idempotencyKey != null) {
      final scopedKey = '$ownerId:$idempotencyKey';
      final existing = _idempotentCreates[scopedKey];
      if (existing != null) return existing;
    }

    final nameErr = Validators.validateProjectName(name);
    if (nameErr != null) {
      throw ArgumentError(nameErr);
    }
    final descErr = Validators.validateDescription(description);
    if (descErr != null) {
      throw ArgumentError(descErr);
    }

    final newProj = ProjectModel(
      id: 'proj_${_uuid.v4()}',
      ownerId: ownerId,
      name: name.trim(),
      description: description.trim(),
      platformType: platformType,
      screenCount: 0,
      overallUxScore: 0.0,
      status: 'Draft',
    );
    _projects.insert(0, newProj);
    _projectScreens[newProj.id] = [];
    _projectEdges[newProj.id] = [];
    _selectedProjectId = newProj.id;
    if (idempotencyKey != null) {
      _idempotentCreates['$ownerId:$idempotencyKey'] = newProj;
    }
    AppLogger.info('project_created', {'projectId': newProj.id, 'platform': platformType});
    notifyListeners();
    return newProj;
  }

  List<ScreenModel> getScreensForProject(String projectId) {
    if (getProjectById(projectId) == null) return const [];
    return List.unmodifiable(_projectScreens[projectId] ?? const []);
  }

  List<FlowEdgeModel> getEdgesForProject(String projectId) {
    if (getProjectById(projectId) == null) return const [];
    return List.unmodifiable(_projectEdges[projectId] ?? const []);
  }

  AnalysisModel? getAnalysisForProject(String projectId) {
    if (getProjectById(projectId) == null) return null;
    return _projectAnalyses[projectId];
  }

  Future<void> addScreensToProject(String projectId, List<ScreenModel> newScreens) async {
    final project = getProjectById(projectId);
    if (project == null) {
      throw StateError('Project not found or access denied.');
    }
    if (newScreens.isEmpty) return;

    final updatedScreens = List<ScreenModel>.from(_projectScreens[projectId] ?? const [])
      ..addAll(newScreens);
    final updatedEdges = List<FlowEdgeModel>.from(_projectEdges[projectId] ?? const []);

    final existingEdgeKeys = updatedEdges
        .map((e) => '${e.sourceScreenId}->${e.targetScreenId}')
        .toSet();

    for (int i = 0; i < updatedScreens.length - 1; i++) {
      final sId1 = updatedScreens[i].id;
      final sId2 = updatedScreens[i + 1].id;
      final key = '$sId1->$sId2';
      if (existingEdgeKeys.add(key)) {
        updatedEdges.add(FlowEdgeModel(
          id: 'edge_${_uuid.v4()}',
          projectId: projectId,
          sourceScreenId: sId1,
          targetScreenId: sId2,
          actionLabel: 'Navigate',
        ));
      }
    }

    final analysis = AiAnalysisEngine.runFullAnalysis(
      projectId: projectId,
      screens: updatedScreens,
      edges: updatedEdges,
    );

    _projectScreens[projectId] = updatedScreens;
    _projectEdges[projectId] = updatedEdges;
    _projectAnalyses[projectId] = analysis;

    final idx = _projects.indexWhere((p) => p.id == projectId && p.ownerId == _activeUserId);
    if (idx != -1) {
      final updatedProj = _projects[idx].copyWith(
        screenCount: updatedScreens.length,
        overallUxScore: analysis.scores.overallUxScore,
        status: 'Analyzed',
      );
      _projects[idx] = updatedProj;
      _recordRun(updatedProj, analysis, updatedScreens.length);
    }

    notifyListeners();
  }

  Future<void> updateScreenPosition(String projectId, String screenId, double dx, double dy) async {
    if (getProjectById(projectId) == null) return;
    final screens = _projectScreens[projectId];
    if (screens != null) {
      final idx = screens.indexWhere((s) => s.id == screenId);
      if (idx != -1) {
        screens[idx] = screens[idx].copyWith(dx: dx, dy: dy);
        notifyListeners();
      }
    }
  }

  Future<bool> addFlowEdge(String projectId, String sourceId, String targetId, String label) async {
    final project = getProjectById(projectId);
    if (project == null) return false;
    final existing = _projectEdges[projectId] ?? const [];
    final isDuplicate = existing.any(
      (e) => e.sourceScreenId == sourceId && e.targetScreenId == targetId,
    );
    if (isDuplicate) return false;

    final updatedEdges = List<FlowEdgeModel>.from(existing)
      ..add(FlowEdgeModel(
        id: 'e_${_uuid.v4()}',
        projectId: projectId,
        sourceScreenId: sourceId,
        targetScreenId: targetId,
        actionLabel: label,
        isLoop: sourceId == targetId,
      ));

    final screens = _projectScreens[projectId] ?? const [];
    final analysis = AiAnalysisEngine.runFullAnalysis(
      projectId: projectId,
      screens: screens,
      edges: updatedEdges,
    );

    _projectEdges[projectId] = updatedEdges;
    _projectAnalyses[projectId] = analysis;

    final idx = _projects.indexWhere((p) => p.id == projectId && p.ownerId == _activeUserId);
    if (idx != -1) {
      final updatedProj = _projects[idx].copyWith(
        overallUxScore: analysis.scores.overallUxScore,
      );
      _projects[idx] = updatedProj;
      _recordRun(updatedProj, analysis, screens.length);
    }

    notifyListeners();
    return true;
  }

  Future<ProjectSnapshot?> deleteProject(String projectId) async {
    final existing = getProjectById(projectId);
    if (existing == null) return null;

    final idx = _projects.indexWhere((p) => p.id == projectId && p.ownerId == _activeUserId);
    final snapshot = ProjectSnapshot(
      project: existing,
      screens: List<ScreenModel>.from(_projectScreens[projectId] ?? const []),
      edges: List<FlowEdgeModel>.from(_projectEdges[projectId] ?? const []),
      analysis: _projectAnalyses[projectId],
      originalIndex: idx < 0 ? 0 : idx,
    );

    _projects.removeWhere((p) => p.id == projectId && p.ownerId == _activeUserId);
    _projectScreens.remove(projectId);
    _projectEdges.remove(projectId);
    _projectAnalyses.remove(projectId);
    if (_selectedProjectId == projectId) {
      _selectedProjectId = null;
    }
    notifyListeners();
    return snapshot;
  }

  Future<void> restoreProject(ProjectSnapshot snapshot) async {
    if (_activeUserId == null || snapshot.project.ownerId != _activeUserId) return;
    if (_projects.any((p) => p.id == snapshot.project.id)) return;

    final insertIdx = snapshot.originalIndex.clamp(0, _projects.length);
    _projects.insert(insertIdx, snapshot.project);
    _projectScreens[snapshot.project.id] = List<ScreenModel>.from(snapshot.screens);
    _projectEdges[snapshot.project.id] = List<FlowEdgeModel>.from(snapshot.edges);
    if (snapshot.analysis != null) {
      _projectAnalyses[snapshot.project.id] = snapshot.analysis!;
    }
    notifyListeners();
  }

  /// Creates a SHA-256 checksummed JSON backup snapshot for the active user (rollback-ready).
  WorkspaceBackupRecord createBackupSnapshot({bool includeImageBytes = false}) {
    final ownerId = _activeUserId;
    if (ownerId == null) {
      throw StateError('Authentication required to create a workspace backup.');
    }

    final owned = projects;
    final payloadMap = <String, dynamic>{
      'schemaVersion': backupSchemaVersion,
      'ownerId': ownerId,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'projects': owned.map((p) => p.toMap()).toList(),
      'screens': {
        for (final p in owned)
          p.id: (_projectScreens[p.id] ?? const [])
              .map((s) => s.toMap(includeImageBytes: includeImageBytes))
              .toList(),
      },
      'edges': {
        for (final p in owned)
          p.id: (_projectEdges[p.id] ?? const []).map((e) => e.toMap()).toList(),
      },
      'history': analysisHistory.map((h) => h.toMap()).toList(),
    };

    final canonicalDataJson = jsonEncode(payloadMap);
    final checksum = CryptoUtils.sha256String(canonicalDataJson);
    final envelope = jsonEncode({
      'checksumSha256': checksum,
      'payload': payloadMap,
    });

    final record = WorkspaceBackupRecord(
      id: 'bak_${_uuid.v4()}',
      ownerId: ownerId,
      createdAt: DateTime.now().toUtc(),
      checksumSha256: checksum,
      jsonPayload: envelope,
      projectCount: owned.length,
    );

    final list = _backupsByOwner.putIfAbsent(ownerId, () => []);
    list.insert(0, record);
    if (list.length > _maxBackupsPerOwner) {
      list.removeRange(_maxBackupsPerOwner, list.length);
    }

    AppLogger.info('workspace_backup_created', {'backupId': record.id, 'projects': owned.length});
    notifyListeners();
    return record;
  }

  /// Validates checksum, schema version, and ownerId, then restores atomically with rollback safety.
  Future<void> restoreFromBackupJson(String backupJson) async {
    final ownerId = _activeUserId;
    if (ownerId == null) {
      throw StateError('Authentication required to restore a backup.');
    }

    final decoded = jsonDecode(backupJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup envelope.');
    }

    final claimedChecksum = decoded['checksumSha256'] as String?;
    final payload = decoded['payload'];
    if (claimedChecksum == null || payload is! Map<String, dynamic>) {
      throw const FormatException('Backup missing checksum or payload.');
    }

    final computedChecksum = CryptoUtils.sha256String(jsonEncode(payload));
    if (!CryptoUtils.constantTimeEquals(claimedChecksum, computedChecksum)) {
      throw const FormatException('Backup integrity check failed (SHA-256 mismatch).');
    }

    final version = payload['schemaVersion'] as int?;
    if (version != backupSchemaVersion) {
      throw FormatException('Unsupported backup schema version: $version');
    }

    final backupOwner = payload['ownerId'] as String?;
    if (backupOwner != ownerId) {
      throw StateError('Backup belongs to a different account and cannot be imported.');
    }

    // Deserialize completely BEFORE mutating live state (atomic commit + automatic rollback on failure)
    final restoredProjects = (payload['projects'] as List<dynamic>? ?? const [])
        .map((e) => ProjectModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .where((p) => p.ownerId == ownerId)
        .toList();

    final rawScreens = Map<String, dynamic>.from(payload['screens'] as Map? ?? const {});
    final rawEdges = Map<String, dynamic>.from(payload['edges'] as Map? ?? const {});
    final restoredScreens = <String, List<ScreenModel>>{};
    final restoredEdges = <String, List<FlowEdgeModel>>{};
    final restoredAnalyses = <String, AnalysisModel>{};

    for (final p in restoredProjects) {
      final sList = (rawScreens[p.id] as List<dynamic>? ?? const [])
          .map((e) => ScreenModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      final eList = (rawEdges[p.id] as List<dynamic>? ?? const [])
          .map((e) => FlowEdgeModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      restoredScreens[p.id] = sList;
      restoredEdges[p.id] = eList;
      if (sList.isNotEmpty) {
        restoredAnalyses[p.id] = AiAnalysisEngine.runFullAnalysis(
          projectId: p.id,
          screens: sList,
          edges: eList,
        );
      }
    }

    final restoredHistory = (payload['history'] as List<dynamic>? ?? const [])
        .map((e) => AnalysisRunRecord.fromMap(Map<String, dynamic>.from(e as Map)))
        .where((r) => r.ownerId == ownerId)
        .toList();

    // Commit atomically for active owner only
    final oldOwnedIds = _projects.where((p) => p.ownerId == ownerId).map((p) => p.id).toSet();
    _projects.removeWhere((p) => p.ownerId == ownerId);
    for (final id in oldOwnedIds) {
      _projectScreens.remove(id);
      _projectEdges.remove(id);
      _projectAnalyses.remove(id);
    }
    _analysisHistory.removeWhere((r) => r.ownerId == ownerId);

    _projects.insertAll(0, restoredProjects);
    _projectScreens.addAll(restoredScreens);
    _projectEdges.addAll(restoredEdges);
    _projectAnalyses.addAll(restoredAnalyses);
    _analysisHistory.insertAll(0, restoredHistory);
    _selectedProjectId = restoredProjects.isNotEmpty ? restoredProjects.first.id : null;

    AppLogger.info('workspace_backup_restored', {'projects': restoredProjects.length});
    notifyListeners();
  }

  /// Rolls back active user workspace to the latest stored snapshot.
  Future<bool> rollbackToLatestBackup() async {
    final ownerBackups = backups;
    if (ownerBackups.isEmpty) return false;
    await restoreFromBackupJson(ownerBackups.first.jsonPayload);
    return true;
  }

  /// Privacy right to erasure: permanently wipes all projects, screens, history, and backups for active user.
  Future<void> eraseAllDataForActiveUser() async {
    final ownerId = _activeUserId;
    if (ownerId == null) return;

    final ownedIds = _projects.where((p) => p.ownerId == ownerId).map((p) => p.id).toSet();
    _projects.removeWhere((p) => p.ownerId == ownerId);
    for (final id in ownedIds) {
      _projectScreens.remove(id);
      _projectEdges.remove(id);
      _projectAnalyses.remove(id);
    }
    _analysisHistory.removeWhere((r) => r.ownerId == ownerId);
    _backupsByOwner.remove(ownerId);
    _idempotentCreates.removeWhere((key, _) => key.startsWith('$ownerId:'));
    _selectedProjectId = null;

    AppLogger.info('workspace_erased', {'removedProjects': ownedIds.length});
    notifyListeners();
  }
}
