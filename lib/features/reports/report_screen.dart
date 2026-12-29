import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../../core/theme/app_theme.dart';
import '../../repositories/auth_repository.dart';
import '../../services/report_service.dart';

class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firestore = ref.watch(firestoreServiceProvider);
    final projects = firestore.projects;
    final project = projects.isNotEmpty ? projects.first : null;
    final analysis = project != null ? firestore.getAnalysisForProject(project.id) : null;

    if (project == null || analysis == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Export Audit Reports')),
        body: const Center(child: Text('No project analysis available to generate report.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('FlowSense PDF Audit Report'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: AppColors.primaryCyan),
            onPressed: () {
              ReportService.sharePdfReport(project: project, analysis: analysis);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: PdfPreview(
        build: (format) => ReportService.generatePdfReport(project: project, analysis: analysis),
        allowPrinting: true,
        allowSharing: true,
        canChangeOrientation: false,
        canChangePageFormat: false,
      ),
    );
  }
}
