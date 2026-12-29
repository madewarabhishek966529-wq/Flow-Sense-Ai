import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/empty_and_skeleton.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/attention_overlay_widget.dart';
import '../../models/heatmap_model.dart';
import '../../repositories/auth_repository.dart';

class HeatmapScreen extends ConsumerStatefulWidget {
  final String? projectId;

  const HeatmapScreen({super.key, this.projectId});

  @override
  ConsumerState<HeatmapScreen> createState() => _HeatmapScreenState();
}

class _HeatmapScreenState extends ConsumerState<HeatmapScreen> {
  String _heatmapMode = 'Attention'; // Attention, Tap, Ignored
  int _selectedScreenIndex = 0;

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final project = widget.projectId != null
        ? firestore.getProjectById(widget.projectId)
        : firestore.activeProject;
    final screens = project != null ? firestore.getScreensForProject(project.id) : const [];

    if (project == null || screens.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Journey Visual Heatmaps')),
        body: EmptyStateView(
          icon: Icons.layers_clear_outlined,
          title: project == null ? 'Project not found or access denied' : 'No screens available for heatmaps',
          description: project == null
              ? 'Select an accessible project to inspect visual attention heatmaps.'
              : 'Upload screenshots to "${project.name}" first to generate attention and tap overlays.',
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

    final mockHotSpots = [
      HotSpot(x: 0.5, y: 0.82, intensity: 0.95, radius: 55, label: 'Primary CTA Button'),
      HotSpot(x: 0.35, y: 0.25, intensity: 0.70, radius: 40, label: 'Product Hero Banner'),
      HotSpot(x: 0.85, y: 0.08, intensity: 0.80, radius: 35, label: 'Cart Icon'),
      HotSpot(x: 0.20, y: 0.65, intensity: 0.40, radius: 45, label: 'Secondary Description'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Journey Visual Heatmaps'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mode Selectors Toolbar (responsive Wrap prevents 360px overflow)
            GlassCard(
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.layers_outlined, color: AppColors.primaryCyan),
                        SizedBox(width: 8),
                        Text('Heatmap Mode:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                    ChoiceChip(
                      label: const Text('Attention'),
                      selected: _heatmapMode == 'Attention',
                      onSelected: (val) {
                        if (val) setState(() => _heatmapMode = 'Attention');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Tap Zones'),
                      selected: _heatmapMode == 'Tap',
                      onSelected: (val) {
                        if (val) setState(() => _heatmapMode = 'Tap');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Ignored Areas'),
                      selected: _heatmapMode == 'Ignored',
                      onSelected: (val) {
                        if (val) setState(() => _heatmapMode = 'Ignored');
                      },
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
              height: 44,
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

            // Interactive Heatmap Viewer Screen Display
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360, maxHeight: 620),
                child: GlassCard(
                  padding: EdgeInsets.zero,
                  child: Stack(
                    children: [
                      // Screen Mock Background Container
                      Container(
                        width: double.infinity,
                        height: 580,
                        decoration: BoxDecoration(
                          color: AppColors.darkSurface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            Container(
                              height: 48,
                              color: AppColors.darkCard,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      currentScreen.name,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const Icon(Icons.shopping_bag_outlined, color: AppColors.primaryCyan),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  children: [
                                    Container(
                                      height: 160,
                                      decoration: BoxDecoration(
                                        color: Colors.white10,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Center(child: Icon(Icons.image, size: 48, color: Colors.white24)),
                                    ),
                                    const SizedBox(height: 16),
                                    Container(height: 20, width: 200, color: Colors.white12),
                                    const SizedBox(height: 8),
                                    Container(height: 12, width: 240, color: Colors.white10),
                                    const Spacer(),
                                    Container(
                                      height: 48,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryCyan,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Center(
                                        child: Text('Primary Action CTA', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Layered Custom Heatmap Overlay
                      Positioned.fill(
                        child: CustomPaint(
                          painter: HeatmapOverlayPainter(
                            hotSpots: mockHotSpots,
                            heatmapMode: _heatmapMode,
                          ),
                        ),
                      ),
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
