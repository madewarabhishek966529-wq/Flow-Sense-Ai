import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../repositories/auth_repository.dart';
import '../../models/screen_model.dart';

class InteractiveFlowBuilderScreen extends ConsumerStatefulWidget {
  final String projectId;

  const InteractiveFlowBuilderScreen({super.key, required this.projectId});

  @override
  ConsumerState<InteractiveFlowBuilderScreen> createState() => _InteractiveFlowBuilderScreenState();
}

class _InteractiveFlowBuilderScreenState extends ConsumerState<InteractiveFlowBuilderScreen> {
  String? _selectedSourceNodeId;

  @override
  Widget build(BuildContext context) {
    final firestore = ref.watch(firestoreServiceProvider);
    final screens = firestore.getScreensForProject(widget.projectId);
    final edges = firestore.getEdgesForProject(widget.projectId);
    final project = firestore.projects.firstWhere(
      (p) => p.id == widget.projectId,
      orElse: () => firestore.projects.first,
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.account_tree_outlined, color: AppColors.primaryCyan),
            const SizedBox(width: 10),
            Text('Flow Builder: ${project.name}'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics_outlined),
            tooltip: 'Run UX Analysis',
            onPressed: () => context.push('/analysis'),
          ),
          IconButton(
            icon: const Icon(Icons.add_a_photo_outlined),
            tooltip: 'Add Screens',
            onPressed: () => context.push('/upload?projectId=${widget.projectId}'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          // Background Canvas Grid Pattern
          CustomPaint(
            size: Size.infinite,
            painter: _CanvasGridPainter(isDark: Theme.of(context).brightness == Brightness.dark),
          ),

          // Render Edges Connecting Screens
          CustomPaint(
            size: Size.infinite,
            painter: _FlowEdgePainter(screens: screens, edges: edges),
          ),

          // Render Interactive Draggable Screen Nodes
          ...screens.map((screen) {
            final isSelected = _selectedSourceNodeId == screen.id;
            return Positioned(
              left: screen.dx,
              top: screen.dy,
              child: GestureDetector(
                onPanUpdate: (details) {
                  firestore.updateScreenPosition(
                    widget.projectId,
                    screen.id,
                    (screen.dx + details.delta.dx).clamp(20.0, 2000.0),
                    (screen.dy + details.delta.dy).clamp(20.0, 2000.0),
                  );
                },
                onTap: () {
                  if (_selectedSourceNodeId == null) {
                    setState(() => _selectedSourceNodeId = screen.id);
                  } else if (_selectedSourceNodeId != screen.id) {
                    // Connect nodes with a flow edge
                    firestore.addFlowEdge(
                      widget.projectId,
                      _selectedSourceNodeId!,
                      screen.id,
                      'Tap Action',
                    );
                    setState(() => _selectedSourceNodeId = null);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Connected $_selectedSourceNodeId -> ${screen.name}')),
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
                                style: const TextStyle(fontSize: 10, color: AppColors.primaryCyan, fontWeight: FontWeight.bold),
                              ),
                            ),
                            Text(
                              '${screen.complexityScore.toInt()}% Dense',
                              style: TextStyle(
                                fontSize: 9,
                                color: screen.complexityScore > 75 ? AppColors.errorRed : AppColors.successGreen,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 70,
                          decoration: BoxDecoration(
                            color: Colors.black26,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Center(
                            child: Icon(Icons.phone_android, color: AppColors.primaryCyan, size: 28),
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
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),

          // Canvas Controls & Legend Floating Toolbar
          Positioned(
            left: 20,
            bottom: 20,
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.touch_app_outlined, color: AppColors.primaryCyan, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    _selectedSourceNodeId == null
                        ? 'Drag nodes to reposition | Tap node to connect routes'
                        : 'Tap another node to complete route connection',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                  if (_selectedSourceNodeId != null) ...[
                    const SizedBox(width: 12),
                    InkWell(
                      onTap: () => setState(() => _selectedSourceNodeId = null),
                      child: const Text('Cancel', style: TextStyle(color: AppColors.errorRed, fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ],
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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FlowEdgePainter extends CustomPainter {
  final List<ScreenModel> screens;
  final List<dynamic> edges;

  _FlowEdgePainter({required this.screens, required this.edges});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primaryCyan
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final arrowPaint = Paint()
      ..color = AppColors.primaryCyan
      ..style = PaintingStyle.fill;

    for (var edge in edges) {
      ScreenModel? src;
      ScreenModel? tgt;
      for (var s in screens) {
        if (s.id == edge.sourceScreenId) src = s;
        if (s.id == edge.targetScreenId) tgt = s;
      }

      if (src != null && tgt != null) {
        final start = Offset(src.dx + 150, src.dy + 60);
        final end = Offset(tgt.dx, tgt.dy + 60);

        final path = Path();
        path.moveTo(start.dx, start.dy);
        
        final controlPoint1 = Offset(start.dx + 40, start.dy);
        final controlPoint2 = Offset(end.dx - 40, end.dy);
        path.cubicTo(controlPoint1.dx, controlPoint1.dy, controlPoint2.dx, controlPoint2.dy, end.dx, end.dy);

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
  bool shouldRepaint(covariant _FlowEdgePainter oldDelegate) => true;
}
