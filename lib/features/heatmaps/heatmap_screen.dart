import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/empty_and_skeleton.dart';
import '../../widgets/glass_card.dart';
import '../../repositories/auth_repository.dart';

class HeatmapScreen extends ConsumerStatefulWidget {
  final String? projectId;

  const HeatmapScreen({super.key, this.projectId});

  @override
  ConsumerState<HeatmapScreen> createState() => _HeatmapScreenState();
}

class _HeatmapScreenState extends ConsumerState<HeatmapScreen> {
  String _inspectMode = 'Flow Transitions'; // Flow Transitions, Density & Elements, Telemetry Status
  int _selectedScreenIndex = 0;

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final project = widget.projectId != null
        ? firestore.getProjectById(widget.projectId)
        : firestore.activeProject;
    final screens = project != null ? firestore.getScreensForProject(project.id) : const [];
    final edges = project != null ? firestore.getEdgesForProject(project.id) : const [];

    if (project == null || screens.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Screen Inspector & Heatmaps')),
        body: EmptyStateView(
          icon: Icons.layers_clear_outlined,
          title: project == null ? 'Project not found or access denied' : 'No screens available to inspect',
          description: project == null
              ? 'Select an accessible project to inspect screens and transition density.'
              : 'Upload screenshots to "${project.name}" first to inspect real screens and transitions.',
          actionLabel: project == null ? 'Back to My Projects' : 'Upload Screenshots',
          actionIcon: project == null ? Icons.folder_outlined : Icons.cloud_upload_outlined,
          onAction: () => project == null
              ? context.go('/projects')
              : context.push('/upload?projectId=${project.id}'),
        ),
      );
    }

    final safeIndex = _selectedScreenIndex.clamp(0, screens.length - 1);
    final currentScreen = screens[safeIndex];
    final outgoingEdges = edges.where((e) => e.sourceScreenId == currentScreen.id).toList();
    final incomingEdges = edges.where((e) => e.targetScreenId == currentScreen.id).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Screen Inspector & Heatmaps'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Honest Telemetry Notice (no fabricated eye-tracking blobs in production)
            GlassCard(
              color: AppColors.warningOrange.withAlpha(20),
              border: Border.all(color: AppColors.warningOrange.withAlpha(80)),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: AppColors.warningOrange, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Predictive eye-tracking heatmaps require a connected telemetry or vision backend. Synthetic hotspots are disabled so only verified screen and flow metrics are shown.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Inspector Mode Selector
            GlassCard(
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.layers_outlined, color: AppColors.primaryCyan),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Inspector Layer',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Flow Transitions', overflow: TextOverflow.ellipsis),
                          selected: _inspectMode == 'Flow Transitions',
                          onSelected: (val) {
                            if (val) setState(() => _inspectMode = 'Flow Transitions');
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Density & Elements', overflow: TextOverflow.ellipsis),
                          selected: _inspectMode == 'Density & Elements',
                          onSelected: (val) {
                            if (val) setState(() => _inspectMode = 'Density & Elements');
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Telemetry Status', overflow: TextOverflow.ellipsis),
                          selected: _inspectMode == 'Telemetry Status',
                          onSelected: (val) {
                            if (val) setState(() => _inspectMode = 'Telemetry Status');
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Screen Selector Carousel
            const Text('Select Screen View', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 8),
            SizedBox(
              height: 56,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: screens.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (ctx, idx) {
                  final isSelected = idx == safeIndex;
                  return ChoiceChip(
                    label: Text(screens[idx].name),
                    selected: isSelected,
                    selectedColor: AppColors.primaryCyan,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.black : Colors.white,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (val) {
                      if (val) setState(() => _selectedScreenIndex = idx);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // Real Uploaded Screenshot Preview (or honest metadata card when image bytes absent)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            currentScreen.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primaryCyan.withAlpha(30),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              currentScreen.category,
                              style: const TextStyle(
                                color: AppColors.primaryCyan,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(minHeight: 220),
                          color: AppColors.darkSurface,
                          child: currentScreen.imageBytes != null
                              ? SizedBox(
                                  height: 300,
                                  child: Image.memory(
                                    currentScreen.imageBytes!,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Center(
                                      child: Text('Unable to decode screenshot preview.'),
                                    ),
                                  ),
                                )
                              : Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.image_not_supported_outlined, size: 42, color: Colors.grey),
                                      const SizedBox(height: 8),
                                      Text(
                                        currentScreen.imagePath,
                                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Upload an image file to preview actual pixels here.',
                                        style: TextStyle(fontSize: 11, color: Colors.grey),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_inspectMode == 'Flow Transitions') ...[
                        Text(
                          'Incoming Transitions: ${incomingEdges.length} | Outgoing Transitions: ${outgoingEdges.length}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        if (outgoingEdges.isEmpty)
                          const Text(
                            'No outgoing transitions from this screen (terminal or dead-end).',
                            style: TextStyle(fontSize: 12, color: AppColors.warningOrange),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: outgoingEdges
                                .map((e) => Chip(label: Text(e.actionLabel, overflow: TextOverflow.ellipsis)))
                                .toList(),
                          ),
                      ] else if (_inspectMode == 'Density & Elements') ...[
                        Text(
                          'Heuristic Density: ${currentScreen.complexityScore.toInt()}% | Elements: ${currentScreen.detectedElementsCount}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          currentScreen.fileSizeBytes > 0
                              ? 'Uploaded File Size: ${(currentScreen.fileSizeBytes / 1024).toStringAsFixed(1)} KB'
                              : 'File size metadata unavailable.',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ] else ...[
                        const Text(
                          'Live Tap / Gaze Telemetry: Not Connected',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.warningOrange),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Connect a real analytics SDK or vision inference endpoint to collect coordinate tap heatmaps.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
