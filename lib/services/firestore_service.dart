import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../core/utils/validators.dart';
import '../models/project_model.dart';
import '../models/screen_model.dart';
import '../models/flow_model.dart';
import '../models/analysis_model.dart';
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

class FirestoreService extends ChangeNotifier {
  static const _uuid = Uuid();
  static const String _demoOwnerId = 'usr_demo_101';

  final List<ProjectModel> _projects = [];
  final Map<String, List<ScreenModel>> _projectScreens = {};
  final Map<String, List<FlowEdgeModel>> _projectEdges = {};
  final Map<String, AnalysisModel> _projectAnalyses = {};
  final Map<String, ProjectModel> _idempotentCreates = {};

  String? _activeUserId = _demoOwnerId;
  String? _selectedProjectId;

  List<ProjectModel> get projects => List.unmodifiable(
        _projects.where((p) => _activeUserId != null && p.ownerId == _activeUserId),
      );

  String? get activeUserId => _activeUserId;

  ProjectModel? get activeProject {
    final selected = getProjectById(_selectedProjectId);
    if (selected != null) return selected;
    final owned = projects;
    return owned.isNotEmpty ? owned.first : null;
  }

  FirestoreService() {
    _initSampleData();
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

  void _initSampleData() {
    // Project 1: ShopEase Mobile Checkout
    final p1 = ProjectModel(
      id: 'proj_1',
      ownerId: _demoOwnerId,
      name: 'ShopEase E-Commerce Checkout',
      description: 'Mobile shopping checkout journey from product detail view to 7-click order completion.',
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
        imagePath: 'assets/mock/splash.png',
        orderIndex: 0,
        complexityScore: 35.0,
        detectedElementsCount: 5,
        detectedButtons: ['Get Started', 'Sign In'],
        dx: 60,
        dy: 80,
      ),
      ScreenModel(
        id: 's2',
        projectId: 'proj_1',
        name: 'Product Details',
        category: 'Product Page',
        imagePath: 'assets/mock/product.png',
        orderIndex: 1,
        complexityScore: 65.0,
        detectedElementsCount: 14,
        detectedButtons: ['Add to Cart', 'Buy Now', 'Favorite'],
        dx: 280,
        dy: 80,
      ),
      ScreenModel(
        id: 's3',
        projectId: 'proj_1',
        name: 'Cart Overview',
        category: 'Cart Page',
        imagePath: 'assets/mock/cart.png',
        orderIndex: 2,
        complexityScore: 50.0,
        detectedElementsCount: 9,
        detectedButtons: ['Proceed to Checkout', 'Apply Coupon'],
        dx: 500,
        dy: 80,
      ),
      ScreenModel(
        id: 's4',
        projectId: 'proj_1',
        name: 'Shipping Address Entry',
        category: 'Checkout Flow',
        imagePath: 'assets/mock/checkout.png',
        orderIndex: 3,
        complexityScore: 82.0,
        detectedElementsCount: 16,
        detectedButtons: ['Continue to Payment'],
        dx: 720,
        dy: 80,
      ),
      ScreenModel(
        id: 's5',
        projectId: 'proj_1',
        name: 'Payment & Confirmation',
        category: 'Payment Gateway',
        imagePath: 'assets/mock/payment.png',
        orderIndex: 4,
        complexityScore: 40.0,
        detectedElementsCount: 7,
        detectedButtons: ['Pay \$149.00'],
        dx: 940,
        dy: 80,
      ),
    ];

    final edgesP1 = [
      FlowEdgeModel(id: 'e1', projectId: 'proj_1', sourceScreenId: 's1', targetScreenId: 's2', actionLabel: 'Select Product'),
      FlowEdgeModel(id: 'e2', projectId: 'proj_1', sourceScreenId: 's2', targetScreenId: 's3', actionLabel: 'Add to Cart'),
      FlowEdgeModel(id: 'e3', projectId: 'proj_1', sourceScreenId: 's3', targetScreenId: 's4', actionLabel: 'Checkout'),
      FlowEdgeModel(id: 'e4', projectId: 'proj_1', sourceScreenId: 's4', targetScreenId: 's5', actionLabel: 'Submit Address'),
      FlowEdgeModel(id: 'e5', projectId: 'proj_1', sourceScreenId: 's5', targetScreenId: 's5', actionLabel: 'Retry Payment', isLoop: true),
    ];

    // Project 2: CloudSync SaaS Onboarding
    final p2 = ProjectModel(
      id: 'proj_2',
      ownerId: _demoOwnerId,
      name: 'CloudSync Web SaaS Onboarding',
      description: 'Web application workspace creation and invitation wizard.',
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
        imagePath: 'assets/mock/saas1.png',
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
        imagePath: 'assets/mock/saas2.png',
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
        imagePath: 'assets/mock/saas3.png',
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
    _projectAnalyses['proj_1'] = AiAnalysisEngine.runFullAnalysis(
      projectId: 'proj_1',
      screens: screensP1,
      edges: edgesP1,
    );

    _projectScreens['proj_2'] = screensP2;
    _projectEdges['proj_2'] = edgesP2;
    _projectAnalyses['proj_2'] = AiAnalysisEngine.runFullAnalysis(
      projectId: 'proj_2',
      screens: screensP2,
      edges: edgesP2,
    );
  }

  // API Methods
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
    if (getProjectById(projectId) == null) {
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

    // Compute analysis before committing so failures never leave partial state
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
      _projects[idx] = _projects[idx].copyWith(
        screenCount: updatedScreens.length,
        overallUxScore: analysis.scores.overallUxScore,
        status: 'Analyzed',
      );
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
    if (getProjectById(projectId) == null) return false;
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
      _projects[idx] = _projects[idx].copyWith(
        overallUxScore: analysis.scores.overallUxScore,
      );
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

  /// Restores a deleted project snapshot (optimistic delete rollback / Undo).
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
}
