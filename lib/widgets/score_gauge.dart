import 'dart:math';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class ScoreGauge extends StatelessWidget {
  final double score; // 0-100
  final double size;
  final String label;
  final bool showLabel;

  const ScoreGauge({
    super.key,
    required this.score,
    this.size = 120,
    this.label = 'UX SCORE',
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    Color color;
    if (score >= 80) {
      color = AppColors.successGreen;
    } else if (score >= 60) {
      color = AppColors.warningOrange;
    } else {
      color = AppColors.errorRed;
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _GaugePainter(score: score, color: color),
          ),
          Padding(
            padding: EdgeInsets.all(size * 0.16),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${score.toInt()}%',
                    style: TextStyle(
                      fontSize: size * 0.26,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  if (showLabel)
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: size * 0.09,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double score;
  final Color color;

  _GaugePainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (min(size.width, size.height) / 2) - 8;

    final trackPaint = Paint()
      ..color = color.withAlpha(40)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round;

    final valuePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round;

    const startAngle = -pi / 2;
    final sweepAngle = (2 * pi) * (score / 100);

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      valuePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.score != score || oldDelegate.color != color;
  }
}

class ScoreBar extends StatelessWidget {
  final String title;
  final double score;
  final Color? color;

  const ScoreBar({
    super.key,
    required this.title,
    required this.score,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final barColor = color ??
        (score >= 80
            ? AppColors.successGreen
            : score >= 60
                ? AppColors.warningOrange
                : AppColors.errorRed);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${score.toInt()}%',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: barColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 8,
              backgroundColor: barColor.withAlpha(40),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }
}
