import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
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
    final projects = firestore.projects;
    final String activeProjectId = widget.projectId ?? (projects.isNotEmpty ? projects.first.id : 'proj_1');
    final screens = firestore.getScreensForProject(activeProjectId);

    final currentScreen = screens.isNotEmpty && _selectedScreenIndex < screens.length
        ? screens[_selectedScreenIndex]
        : null;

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
            // Mode Selectors & Screen Chooser Toolbar
            GlassCard(
              child: Row(
                children: [
                  const Icon(Icons.layers_outlined, color: AppColors.primaryCyan),
                  const SizedBox(width: 10),
                  const Text('Heatmap Mode:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(width: 10),
                  ChoiceChip(
                    label: const Text('Attention'),
                    selected: _heatmapMode == 'Attention',
                    onSelected: (val) {
                      if (val) setState(() => _heatmapMode = 'Attention');
                    },
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text('Tap Zones'),
                    selected: _heatmapMode == 'Tap',
                    onSelected: (val) {
                      if (val) setState(() => _heatmapMode = 'Tap');
                    },
                  ),
                  const SizedBox(width: 6),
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
            const SizedBox(height: 20),

            // Screen Selector Carousel
            if (screens.isNotEmpty) ...[
              const Text('Select Screen View', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: screens.length,
                  separatorBuilder: (ctx, idx) => const SizedBox(width: 8),
                  itemBuilder: (ctx, idx) {
                    final isSelected = idx == _selectedScreenIndex;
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
            ],

            // Interactive Heatmap Viewer Screen Display
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360, maxHeight: 680),
                child: GlassCard(
                  padding: EdgeInsets.zero,
                  child: Stack(
                    children: [
                      // Screen Mock Background Container
                      Container(
                        width: double.infinity,
                        height: 620,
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
                                  Text(currentScreen?.name ?? 'Screen View', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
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
                                      height: 180,
                                      decoration: BoxDecoration(
                                        color: Colors.white10,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Center(child: Icon(Icons.image, size: 48, color: Colors.white24)),
                                    ),
                                    const SizedBox(height: 16),
                                    Container(height: 20, width: 200, color: Colors.white12),
                                    const SizedBox(height: 8),
                                    Container(height: 12, width: 280, color: Colors.white10),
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
