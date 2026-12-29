import 'package:flutter/foundation.dart';
import '../models/project_model.dart';
import '../models/screen_model.dart';
import '../models/flow_model.dart';
import '../models/analysis_model.dart';
import 'ai_analysis_engine.dart';

class FirestoreService extends ChangeNotifier {
  final List<ProjectModel> _projects = [];
  final Map<String, List<ScreenModel>> _projectScreens = {};
  final Map<String, List<FlowEdgeModel>> _projectEdges = {};
  final Map<String, AnalysisModel> _projectAnalyses = {};

  List<ProjectModel> get projects => List.unmodifiable(_projects);

  FirestoreService() {
    _initSampleData();
  }

  void _initSampleData() {
    // Project 1: ShopEase Mobile Checkout
    final p1 = ProjectModel(
      id: 'proj_1',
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
  }) async {
    final newProj = ProjectModel(
      id: 'proj_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      description: description,
      platformType: platformType,
      screenCount: 0,
      overallUxScore: 0.0,
      status: 'Draft',
    );
    _projects.insert(0, newProj);
    _projectScreens[newProj.id] = [];
    _projectEdges[newProj.id] = [];
    notifyListeners();
    return newProj;
  }

  List<ScreenModel> getScreensForProject(String projectId) {
    return _projectScreens[projectId] ?? [];
  }

  List<FlowEdgeModel> getEdgesForProject(String projectId) {
    return _projectEdges[projectId] ?? [];
  }

  AnalysisModel? getAnalysisForProject(String projectId) {
    return _projectAnalyses[projectId];
  }

  Future<void> addScreensToProject(String projectId, List<ScreenModel> newScreens) async {
    final existing = _projectScreens[projectId] ?? [];
    existing.addAll(newScreens);
    _projectScreens[projectId] = existing;

    // Update screen count
    int idx = _projects.indexWhere((p) => p.id == projectId);
    if (idx != -1) {
      _projects[idx] = _projects[idx].copyWith(
        screenCount: existing.length,
        status: 'Processing',
      );
    }

    // Auto reconstruct edges sequentially
    List<FlowEdgeModel> edges = _projectEdges[projectId] ?? [];
    for (int i = 0; i < existing.length - 1; i++) {
      String sId1 = existing[i].id;
      String sId2 = existing[i + 1].id;
      if (!edges.any((e) => e.sourceScreenId == sId1 && e.targetScreenId == sId2)) {
        edges.add(FlowEdgeModel(
          id: 'edge_${DateTime.now().millisecondsSinceEpoch}_$i',
          projectId: projectId,
          sourceScreenId: sId1,
          targetScreenId: sId2,
          actionLabel: 'Navigate',
        ));
      }
    }
    _projectEdges[projectId] = edges;

    // Run AI Analysis
    final analysis = AiAnalysisEngine.runFullAnalysis(
      projectId: projectId,
      screens: existing,
      edges: edges,
    );
    _projectAnalyses[projectId] = analysis;

    if (idx != -1) {
      _projects[idx] = _projects[idx].copyWith(
        overallUxScore: analysis.scores.overallUxScore,
        status: 'Analyzed',
      );
    }

    notifyListeners();
  }

  Future<void> updateScreenPosition(String projectId, String screenId, double dx, double dy) async {
    final screens = _projectScreens[projectId];
    if (screens != null) {
      int idx = screens.indexWhere((s) => s.id == screenId);
      if (idx != -1) {
        screens[idx] = screens[idx].copyWith(dx: dx, dy: dy);
        notifyListeners();
      }
    }
  }

  Future<void> addFlowEdge(String projectId, String sourceId, String targetId, String label) async {
    final edges = _projectEdges[projectId] ?? [];
    edges.add(FlowEdgeModel(
      id: 'e_${DateTime.now().millisecondsSinceEpoch}',
      projectId: projectId,
      sourceScreenId: sourceId,
      targetScreenId: targetId,
      actionLabel: label,
    ));
    _projectEdges[projectId] = edges;

    // Re-run analysis
    final screens = _projectScreens[projectId] ?? [];
    _projectAnalyses[projectId] = AiAnalysisEngine.runFullAnalysis(
      projectId: projectId,
      screens: screens,
      edges: edges,
    );

    notifyListeners();
  }

  Future<void> deleteProject(String projectId) async {
    _projects.removeWhere((p) => p.id == projectId);
    _projectScreens.remove(projectId);
    _projectEdges.remove(projectId);
    _projectAnalyses.remove(projectId);
    notifyListeners();
  }
}
