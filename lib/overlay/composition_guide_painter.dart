// lib/overlay/composition_guide_painter.dart
import 'package:material_ui/material_ui.dart';
import '../models/guide_template.dart';

class CompositionGuidePainter extends CustomPainter {
  final GuideTemplate template;
  final Color color;
  final double opacity;
  final bool showThirdsGrid;

  CompositionGuidePainter({
    required this.template,
    required this.color,
    this.opacity = 0.9,
    this.showThirdsGrid = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final safeOpacity = opacity.clamp(0.15, 1.0);
    final paint = Paint()
      ..color = color.withValues(alpha: safeOpacity)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Optional Rule-of-Thirds grid overlay (skip if current template already is one)
    if (showThirdsGrid && template.id != 'rule_of_thirds') {
      final gridPaint = Paint()
        ..color = Colors.white.withValues(alpha: safeOpacity * 0.28)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke;
      for (int i = 1; i <= 2; i++) {
        final x = size.width * (i / 3);
        final y = size.height * (i / 3);
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }

    for (final shape in template.shapes) {
      switch (shape.type) {
        case 'head_shoulders':
          final cx = ((shape.params['cx'] as num?) ?? 0.5) * size.width;
          final cy = ((shape.params['cy'] as num?) ?? 0.45) * size.height;
          final scale = ((shape.params['scale'] as num?) ?? 1.0).toDouble();
          _drawHeadShoulders(canvas, size, cx, cy, scale, paint);
          break;

        case 'full_body':
          final cx = ((shape.params['cx'] as num?) ?? 0.5) * size.width;
          final cy = ((shape.params['cy'] as num?) ?? 0.5) * size.height;
          final scale = ((shape.params['scale'] as num?) ?? 1.0).toDouble();
          _drawFullBody(canvas, size, cx, cy, scale, paint);
          break;

        case 'line':
          final p1 = Offset(
            ((shape.params['x1'] as num?) ?? 0.0) * size.width,
            ((shape.params['y1'] as num?) ?? 0.5) * size.height,
          );
          final p2 = Offset(
            ((shape.params['x2'] as num?) ?? 1.0) * size.width,
            ((shape.params['y2'] as num?) ?? 0.5) * size.height,
          );
          _drawDashedLine(canvas, p1, p2, paint, dashWidth: 6, dashSpace: 8);
          break;

        case 'grid_thirds':
          for (int i = 1; i <= 2; i++) {
            final x = size.width * (i / 3);
            final y = size.height * (i / 3);
            _drawDashedLine(
                canvas, Offset(x, 0), Offset(x, size.height), paint);
            _drawDashedLine(
                canvas, Offset(0, y), Offset(size.width, y), paint);
          }
          break;

        case 'symmetry_axes':
          _drawSymmetryAxes(canvas, size, paint);
          break;

        case 'diagonals':
          _drawDiagonals(canvas, size, paint);
          break;

        case 'low_angle_perspective':
          _drawLowAnglePerspective(canvas, size, paint);
          break;
      }
    }
  }

  // Smooth head and shoulders dashed contour
  void _drawHeadShoulders(Canvas canvas, Size size, double cx, double cy,
      double scale, Paint paint) {
    final unit = size.shortestSide * 0.14 * scale;

    final headRect = Rect.fromCenter(
      center: Offset(cx, cy - unit * 1.1),
      width: unit * 1.45,
      height: unit * 1.85,
    );
    _drawDashedPath(canvas, Path()..addOval(headRect), paint);

    final shoulderPath = Path()
      ..moveTo(cx - unit * 2.2, cy + unit * 2.1)
      ..cubicTo(
        cx - unit * 2.15,
        cy + unit * 0.55,
        cx - unit * 1.2,
        cy + unit * 0.25,
        cx - unit * 0.42,
        cy - unit * 0.18,
      )
      ..moveTo(cx + unit * 2.2, cy + unit * 2.1)
      ..cubicTo(
        cx + unit * 2.15,
        cy + unit * 0.55,
        cx + unit * 1.2,
        cy + unit * 0.25,
        cx + unit * 0.42,
        cy - unit * 0.18,
      );
    _drawDashedPath(canvas, shoulderPath, paint);
  }

  // Simplified full-body silhouette
  void _drawFullBody(Canvas canvas, Size size, double cx, double cy,
      double scale, Paint paint) {
    final h = size.height * 0.58 * scale;
    final top = cy - h * 0.5;
    final w = size.shortestSide * 0.22 * scale;

    final headRect = Rect.fromCenter(
      center: Offset(cx, top + h * 0.08),
      width: w * 0.56,
      height: h * 0.12,
    );
    _drawDashedPath(canvas, Path()..addOval(headRect), paint);

    final bodyPath = Path()
      ..moveTo(cx - w * 0.65, top + h * 0.48)
      ..quadraticBezierTo(
          cx - w * 0.65, top + h * 0.20, cx - w * 0.22, top + h * 0.16)
      ..moveTo(cx + w * 0.65, top + h * 0.48)
      ..quadraticBezierTo(
          cx + w * 0.65, top + h * 0.20, cx + w * 0.22, top + h * 0.16)
      ..moveTo(cx - w * 0.32, top + h * 0.48)
      ..lineTo(cx - w * 0.42, top + h * 0.96)
      ..moveTo(cx + w * 0.32, top + h * 0.48)
      ..lineTo(cx + w * 0.42, top + h * 0.96)
      ..moveTo(cx - w * 0.32, top + h * 0.48)
      ..quadraticBezierTo(cx, top + h * 0.52, cx + w * 0.32, top + h * 0.48);

    _drawDashedPath(canvas, bodyPath, paint);
  }

  // Center vertical and horizontal symmetry axes with a subtle center ring
  void _drawSymmetryAxes(Canvas canvas, Size size, Paint paint) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;

    _drawDashedLine(canvas, Offset(cx, 0), Offset(cx, size.height), paint);
    _drawDashedLine(canvas, Offset(0, cy), Offset(size.width, cy), paint);

    final centerRing = Rect.fromCenter(
      center: Offset(cx, cy),
      width: 28,
      height: 28,
    );
    _drawDashedPath(
      canvas,
      Path()..addOval(centerRing),
      paint,
      dashWidth: 5,
      dashSpace: 5,
    );
  }

  // Full-frame diagonal leading lines
  void _drawDiagonals(Canvas canvas, Size size, Paint paint) {
    _drawDashedLine(
      canvas,
      Offset.zero,
      Offset(size.width, size.height),
      paint,
    );
    _drawDashedLine(
      canvas,
      Offset(size.width, 0),
      Offset(0, size.height),
      paint,
    );
  }

  // Subtle upward converging perspective lines for low-angle shots
  void _drawLowAnglePerspective(Canvas canvas, Size size, Paint paint) {
    final subtlePaint = Paint()
      ..color = paint.color.withValues(alpha: paint.color.a * 0.45)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final vanishTopLeft = Offset(size.width * 0.32, size.height * 0.14);
    final vanishTopRight = Offset(size.width * 0.68, size.height * 0.14);

    _drawDashedLine(
      canvas,
      Offset(size.width * 0.08, size.height * 0.86),
      vanishTopLeft,
      subtlePaint,
      dashWidth: 8,
      dashSpace: 8,
    );
    _drawDashedLine(
      canvas,
      Offset(size.width * 0.92, size.height * 0.86),
      vanishTopRight,
      subtlePaint,
      dashWidth: 8,
      dashSpace: 8,
    );
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint,
      {double dashWidth = 10, double dashSpace = 6}) {
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint,
      {double dashWidth = 10, double dashSpace = 6}) {
    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy);
    _drawDashedPath(canvas, path, paint,
        dashWidth: dashWidth, dashSpace: dashSpace);
  }

  @override
  bool shouldRepaint(covariant CompositionGuidePainter oldDelegate) {
    return oldDelegate.template.id != template.id ||
        oldDelegate.color != color ||
        oldDelegate.opacity != opacity ||
        oldDelegate.showThirdsGrid != showThirdsGrid;
  }
}
