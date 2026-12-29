import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_logger.dart';
import '../../models/analysis_model.dart';
import '../../models/project_model.dart';
import '../../repositories/auth_repository.dart';
import '../../services/report_service.dart';
import '../../widgets/empty_and_skeleton.dart';

class ReportScreen extends ConsumerStatefulWidget {
  final String? projectId;

  const ReportScreen({super.key, this.projectId});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  bool _isSharing = false;
  int _retryVersion = 0;

  Future<void> _shareReport(ProjectModel project, AnalysisModel analysis) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      await ReportService.sharePdfReport(project: project, analysis: analysis);
      AppLogger.info('pdf_report_shared', {'projectId': project.id});
    } catch (e, st) {
      AppLogger.error('pdf_report_share_failed', error: e, stackTrace: st, context: {'projectId': project.id});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not export PDF report. Please try again.'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _shareReport(project, analysis),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Widget _buildPdfSkeleton() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              SkeletonBox(width: 180, height: 24),
              SizedBox(height: 12),
              SkeletonBox(height: 84, borderRadius: 12),
              SizedBox(height: 16),
              SkeletonBox(height: 120, borderRadius: 12),
              SizedBox(height: 16),
              SkeletonBox(width: 240, height: 18),
              SizedBox(height: 8),
              SkeletonBox(height: 70, borderRadius: 10),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final project = widget.projectId != null
        ? firestore.getProjectById(widget.projectId)
        : firestore.activeProject;
    final analysis = project != null ? firestore.getAnalysisForProject(project.id) : null;

    if (project == null || analysis == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Export Audit Reports')),
        body: EmptyStateView(
          icon: Icons.picture_as_pdf_outlined,
          title: project == null ? 'No accessible project found' : 'Report not ready yet',
          description: project == null
              ? 'Create or select a project to generate an audit PDF.'
              : 'Upload screens to "${project.name}" to run UX analysis first.',
          actionLabel: project == null ? 'Go to Projects' : 'Upload Screenshots',
          actionIcon: project == null ? Icons.folder_outlined : Icons.cloud_upload_outlined,
          onAction: () => project == null
              ? context.go('/projects')
              : context.push('/upload?projectId=${project.id}'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('PDF Audit: ${project.name}', overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: _isSharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryCyan),
                  )
                : const Icon(Icons.share_outlined, color: AppColors.primaryCyan),
            tooltip: 'Share PDF Report',
            onPressed: _isSharing ? null : () => _shareReport(project, analysis),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: PdfPreview(
        key: ValueKey('${project.id}_$_retryVersion'),
        build: (format) => ReportService.generatePdfReport(project: project, analysis: analysis),
        loadingWidget: _buildPdfSkeleton(),
        onError: (context, error) => EmptyStateView(
          icon: Icons.error_outline,
          title: 'Could not render PDF report',
          description: 'Please retry generating the audit document.',
          actionLabel: 'Retry',
          actionIcon: Icons.refresh,
          onAction: () => setState(() => _retryVersion++),
        ),
        allowPrinting: true,
        allowSharing: true,
        canChangeOrientation: false,
        canChangePageFormat: false,
      ),
    );
  }
}
