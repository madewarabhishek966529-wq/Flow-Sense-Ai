import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/heatmap_model.dart';
import '../core/theme/app_theme.dart';

class HeatmapOverlayPainter extends CustomPainter {
  final List<HotSpot> hotSpots;
  final String heatmapMode; // Attention, Tap, Ignored

  HeatmapOverlayPainter({
    required this.hotSpots,
    required this.heatmapMode,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (hotSpots.isEmpty) return;

    for (var spot in hotSpots) {
      final dx = spot.x * size.width;
      final dy = spot.y * size.height;
      final center = Offset(dx, dy);
      final radius = spot.radius;

      List<Color> colors;
      List<double> stops;
      if (heatmapMode == 'Tap') {
        colors = [
          AppColors.primaryCyan.withAlpha((spot.intensity * 255).toInt()),
          AppColors.primaryBlue.withAlpha((spot.intensity * 180).toInt()),
          Colors.transparent,
        ];
        stops = const [0.0, 0.6, 1.0];
      } else if (heatmapMode == 'Ignored') {
        colors = [
          AppColors.errorRed.withAlpha((spot.intensity * 230).toInt()),
          AppColors.warningOrange.withAlpha((spot.intensity * 140).toInt()),
          Colors.transparent,
        ];
        stops = const [0.0, 0.6, 1.0];
      } else {
        // Attention (Default Heatmap)
        colors = [
          AppColors.errorRed.withAlpha((spot.intensity * 255).toInt()),
          AppColors.warningOrange.withAlpha((spot.intensity * 200).toInt()),
          AppColors.successGreen.withAlpha((spot.intensity * 120).toInt()),
          Colors.transparent,
        ];
        stops = const [0.0, 0.4, 0.75, 1.0];
      }

      final paint = Paint()
        ..shader = ui.Gradient.radial(
          center,
          radius,
          colors,
          stops,
        )
        ..blendMode = BlendMode.srcOver;

      canvas.drawCircle(center, radius, paint);

      // Draw focus indicator ring
      final ringPaint = Paint()
        ..color = colors.first.withAlpha(200)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawCircle(center, radius * 0.4, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant HeatmapOverlayPainter oldDelegate) {
    return oldDelegate.hotSpots != hotSpots || oldDelegate.heatmapMode != heatmapMode;
  }
}
