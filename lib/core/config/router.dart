import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/authentication/splash_screen.dart';
import '../../features/authentication/login_screen.dart';
import '../../features/authentication/register_screen.dart';
import '../../features/authentication/forgot_password_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/projects/project_list_screen.dart';
import '../../features/projects/project_detail_screen.dart';
import '../../features/projects/create_project_dialog.dart';
import '../../features/upload/upload_screen.dart';
import '../../features/flow_builder/interactive_flow_builder_screen.dart';
import '../../features/analysis/analysis_overview_screen.dart';
import '../../features/heatmaps/heatmap_screen.dart';
import '../../features/reports/report_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../repositories/auth_repository.dart';
import '../../widgets/bottom_nav_shell.dart';

const Set<String> _publicRoutes = {
  '/splash',
  '/login',
  '/register',
  '/forgot-password',
};

final routerProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');
  final auth = ref.read(authServiceProvider);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) {
      final isAuthed = auth.verifySession();
      final path = state.uri.path;
      final isPublic = _publicRoutes.contains(path);

      if (!isAuthed && !isPublic) {
        return '/login';
      }
      if (isAuthed && (path == '/login' || path == '/register')) {
        return '/dashboard';
      }
      return null;
    },
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.explore_off_outlined, size: 56, color: Colors.grey),
              const SizedBox(height: 12),
              const Text(
                'We could not find that page.',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'The route may have moved or is no longer available.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => context.go(auth.isAuthenticated ? '/dashboard' : '/login'),
                icon: const Icon(Icons.home_outlined),
                label: Text(auth.isAuthenticated ? 'Back to Dashboard' : 'Go to Sign In'),
              ),
            ],
          ),
        ),
      ),
    ),
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/history',
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/upload',
        builder: (context, state) {
          final projectId = state.uri.queryParameters['projectId'];
          return UploadScreen(projectId: projectId);
        },
      ),
      GoRoute(
        path: '/flow-builder/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return InteractiveFlowBuilderScreen(projectId: id);
        },
      ),
      GoRoute(
        path: '/projects/new',
        builder: (context, state) => const Scaffold(
          body: Center(child: CreateProjectDialog()),
        ),
      ),
      GoRoute(
        path: '/projects/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return ProjectDetailScreen(projectId: id);
        },
      ),
      GoRoute(
        path: '/heatmaps/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'];
          return HeatmapScreen(projectId: id);
        },
      ),

      // Bottom Navigation Shell Routes
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) {
          return BottomNavShell(child: child);
        },
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/projects',
            builder: (context, state) => const ProjectListScreen(),
          ),
          GoRoute(
            path: '/analysis',
            builder: (context, state) {
              final projectId = state.uri.queryParameters['projectId'];
              return AnalysisOverviewScreen(projectId: projectId);
            },
          ),
          GoRoute(
            path: '/reports',
            builder: (context, state) {
              final projectId = state.uri.queryParameters['projectId'];
              return ReportScreen(projectId: projectId);
            },
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
