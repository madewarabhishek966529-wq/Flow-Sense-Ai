import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../models/flow_model.dart';
import '../../models/screen_model.dart';
import '../../repositories/auth_repository.dart';
import '../../widgets/empty_and_skeleton.dart';
import '../../widgets/glass_card.dart';

class InteractiveFlowBuilderScreen extends ConsumerStatefulWidget {
  final String projectId;

  const InteractiveFlowBuilderScreen({super.key, required this.projectId});

  @override
  ConsumerState<InteractiveFlowBuilderScreen> createState() => _InteractiveFlowBuilderScreenState();
}

class _InteractiveFlowBuilderScreenState extends ConsumerState<InteractiveFlowBuilderScreen> {
  static const double _canvasWidth = 2200;
  static const double _canvasHeight = 1400;

  String? _selectedSourceNodeId;
  String? _draggingScreenId;
  Offset? _dragPosition;

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final project = firestore.getProjectById(widget.projectId);
    if (project == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Flow Builder')),
        body: EmptyStateView(
          icon: Icons.lock_outline,
          title: 'Project not found or access denied',
          description: 'Return to your projects list to open an accessible flow.',
          actionLabel: 'Back to My Projects',
          actionIcon: Icons.folder_outlined,
          onAction: () => context.go('/projects'),
        ),
      );
    }

    final screens = firestore.getScreensForProject(project.id);
    final edges = firestore.getEdgesForProject(project.id);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.account_tree_outlined, color: AppColors.primaryCyan),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Flow Builder: ${project.name}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics_outlined),
            tooltip: 'Run UX Analysis',
            onPressed: () {
              firestore.selectProject(project.id);
              context.push('/analysis?projectId=${project.id}');
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_a_photo_outlined),
            tooltip: 'Add Screens',
            onPressed: () => context.push('/upload?projectId=${project.id}'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: screens.isEmpty
          ? EmptyStateView(
              icon: Icons.account_tree_outlined,
              title: 'No screens on this flow canvas',
              description: 'Upload screenshots to "${project.name}" to build and connect your interactive flow.',
              actionLabel: 'Upload Screenshots',
              actionIcon: Icons.cloud_upload_outlined,
              onAction: () => context.push('/upload?projectId=${project.id}'),
            )
          : Stack(
              children: [
                // Pan & zoom canvas so all nodes remain reachable on 360px/768px/1024px viewports
                InteractiveViewer(
                  constrained: false,
                  boundaryMargin: const EdgeInsets.all(80),
                  minScale: 0.4,
                  maxScale: 2.0,
                  child: SizedBox(
                    width: _canvasWidth,
                    height: _canvasHeight,
                    child: Stack(
                      children: [
                        // Background Canvas Grid Pattern
                        CustomPaint(
                          size: const Size(_canvasWidth, _canvasHeight),
                          painter: _CanvasGridPainter(
                            isDark: Theme.of(context).brightness == Brightness.dark,
                          ),
                        ),

                        // Render Edges Connecting Screens
                        CustomPaint(
                          size: const Size(_canvasWidth, _canvasHeight),
                          painter: _FlowEdgePainter(
                            screens: screens,
                            edges: edges,
                            draggingScreenId: _draggingScreenId,
                            dragPosition: _dragPosition,
                          ),
                        ),

                        // Render Interactive Draggable Screen Nodes
                        ...screens.map((screen) {
                          final isSelected = _selectedSourceNodeId == screen.id;
                          final isDragging = _draggingScreenId == screen.id && _dragPosition != null;
                          final posX = isDragging ? _dragPosition!.dx : screen.dx;
                          final posY = isDragging ? _dragPosition!.dy : screen.dy;

                          return Positioned(
                            left: posX,
                            top: posY,
                            child: GestureDetector(
                              onPanStart: (_) {
                                setState(() {
                                  _draggingScreenId = screen.id;
                                  _dragPosition = Offset(screen.dx, screen.dy);
                                });
                              },
                              onPanUpdate: (details) {
                                final current = _dragPosition ?? Offset(screen.dx, screen.dy);
                                setState(() {
                                  _dragPosition = Offset(
                                    (current.dx + details.delta.dx).clamp(20.0, _canvasWidth - 180.0),
                                    (current.dy + details.delta.dy).clamp(20.0, _canvasHeight - 180.0),
                                  );
                                });
                              },
                              onPanEnd: (_) {
                                final finalPos = _dragPosition;
                                setState(() {
                                  _draggingScreenId = null;
                                  _dragPosition = null;
                                });
                                if (finalPos != null) {
                                  firestore.updateScreenPosition(
                                    project.id,
                                    screen.id,
                                    finalPos.dx,
                                    finalPos.dy,
                                  );
                                }
                              },
                              onTap: () async {
                                if (_selectedSourceNodeId == null) {
                                  setState(() => _selectedSourceNodeId = screen.id);
                                } else if (_selectedSourceNodeId != screen.id) {
                                  final sourceId = _selectedSourceNodeId!;
                                  final added = await firestore.addFlowEdge(
                                    project.id,
                                    sourceId,
                                    screen.id,
                                    'Tap Action',
                                  );
                                  if (!context.mounted) return;
                                  setState(() => _selectedSourceNodeId = null);
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          added
                                              ? 'Connected route to ${screen.name}'
                                              : 'That route already exists.',
                                        ),
                                      ),
                                    );
                                } else {
                                  setState(() => _selectedSourceNodeId = null);
                                }
                              },
                              child: GlassCard(
                                borderRadius: 12,
                                padding: const EdgeInsets.all(12),
                                border: Border.all(
                                  color: isSelected ? AppColors.primaryCyan : AppColors.darkBorder,
                                  width: isSelected ? 2.5 : 1,
                                ),
                                child: SizedBox(
                                  width: 150,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryCyan.withAlpha(40),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              '#${screen.orderIndex + 1}',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: AppColors.primaryCyan,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          Flexible(
                                            child: Text(
                                              '${screen.complexityScore.toInt()}% Dense',
                                              style: TextStyle(
                                                fontSize: 9,
                                                color: screen.complexityScore > 75
                                                    ? AppColors.errorRed
                                                    : AppColors.successGreen,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: Container(
                                          height: 70,
                                          width: double.infinity,
                                          color: Colors.black26,
                                          child: screen.imageBytes != null
                                              ? Image.memory(
                                                  screen.imageBytes!,
                                                  fit: BoxFit.cover,
                                                  cacheWidth: 260,
                                                  errorBuilder: (_, _, _) => const Center(
                                                    child: Icon(Icons.broken_image_outlined, color: Colors.grey),
                                                  ),
                                                )
                                              : const Center(
                                                  child: Icon(Icons.phone_android, color: AppColors.primaryCyan, size: 28),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        screen.name,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        screen.category,
                                        style: const TextStyle(fontSize: 10, color: Colors.grey),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),

                // Bounded Responsive Floating Legend Toolbar
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            const Icon(Icons.touch_app_outlined, color: AppColors.primaryCyan, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _selectedSourceNodeId == null
                                    ? 'Pinch/pan canvas | Drag nodes | Tap two nodes to connect'
                                    : 'Tap another node to complete route connection',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (_selectedSourceNodeId != null) ...[
                              const SizedBox(width: 10),
                              InkWell(
                                onTap: () => setState(() => _selectedSourceNodeId = null),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(
                                    color: AppColors.errorRed,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _CanvasGridPainter extends CustomPainter {
  final bool isDark;

  _CanvasGridPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isDark ? Colors.white.withAlpha(8) : Colors.black.withAlpha(8)
      ..strokeWidth = 1.0;

    const double step = 40.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CanvasGridPainter oldDelegate) => oldDelegate.isDark != isDark;
}

class _FlowEdgePainter extends CustomPainter {
  final List<ScreenModel> screens;
  final List<FlowEdgeModel> edges;
  final String? draggingScreenId;
  final Offset? dragPosition;

  _FlowEdgePainter({
    required this.screens,
    required this.edges,
    this.draggingScreenId,
    this.dragPosition,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primaryCyan
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final arrowPaint = Paint()
      ..color = AppColors.primaryCyan
      ..style = PaintingStyle.fill;

    // O(S) lookup map avoids O(E * S) nested scans during repaint
    final screenById = <String, ScreenModel>{
      for (final s in screens) s.id: s,
    };

    for (final edge in edges) {
      final src = screenById[edge.sourceScreenId];
      final tgt = screenById[edge.targetScreenId];

      if (src != null && tgt != null) {
        final srcX = (src.id == draggingScreenId && dragPosition != null) ? dragPosition!.dx : src.dx;
        final srcY = (src.id == draggingScreenId && dragPosition != null) ? dragPosition!.dy : src.dy;
        final tgtX = (tgt.id == draggingScreenId && dragPosition != null) ? dragPosition!.dx : tgt.dx;
        final tgtY = (tgt.id == draggingScreenId && dragPosition != null) ? dragPosition!.dy : tgt.dy;

        final start = Offset(srcX + 150, srcY + 60);
        final end = Offset(tgtX, tgtY + 60);

        final path = Path()
          ..moveTo(start.dx, start.dy)
          ..cubicTo(start.dx + 40, start.dy, end.dx - 40, end.dy, end.dx, end.dy);

        canvas.drawPath(path, paint);

        // Draw arrow tip
        final arrowPath = Path()
          ..moveTo(end.dx, end.dy)
          ..lineTo(end.dx - 8, end.dy - 6)
          ..lineTo(end.dx - 8, end.dy + 6)
          ..close();
        canvas.drawPath(arrowPath, arrowPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FlowEdgePainter oldDelegate) {
    return oldDelegate.screens != screens ||
        oldDelegate.edges != edges ||
        oldDelegate.draggingScreenId != draggingScreenId ||
        oldDelegate.dragPosition != dragPosition;
  }
}
