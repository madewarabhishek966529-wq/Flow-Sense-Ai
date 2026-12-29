import 'package:flutter/material.dart';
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
import '../../widgets/bottom_nav_shell.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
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
        final id = state.pathParameters['id'] ?? 'proj_1';
        return InteractiveFlowBuilderScreen(projectId: id);
      },
    ),
    GoRoute(
      path: '/projects/new',
      builder: (context, state) => const CreateProjectDialog(),
    ),
    GoRoute(
      path: '/projects/:id',
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? 'proj_1';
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
      navigatorKey: _shellNavigatorKey,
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
          builder: (context, state) => const AnalysisOverviewScreen(),
        ),
        GoRoute(
          path: '/reports',
          builder: (context, state) => const ReportScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),
  ],
);
