import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

bool showsWinterDecoration(int month, int day) =>
    (month == 12 && day >= 15) || (month == 1 && day <= 14);

class WinterDecoration extends StatefulWidget {
  const WinterDecoration({super.key});

  @override
  State<WinterDecoration> createState() => _WinterDecorationState();
}

class _WinterDecorationState extends State<WinterDecoration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _snow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _snow.stop();
    } else if (!_snow.isAnimating) {
      _snow.repeat();
    }
  }

  @override
  void dispose() {
    _snow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = LinearPalette.of(context);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: SizedBox(
          height: 44,
          width: double.infinity,
          child: RepaintBoundary(
            child: CustomPaint(painter: _WinterPainter(_snow, palette)),
          ),
        ),
      ),
    );
  }
}

class _WinterPainter extends CustomPainter {
  _WinterPainter(this.snow, this.palette) : super(repaint: snow);

  final Animation<double> snow;
  final LinearPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    const lights = [
      Color(0xFFFFB85E),
      Color(0xFFFF819E),
      Color(0xFF75D9BC),
      Color(0xFF8FBBFF),
    ];
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()..strokeCap = StrokeCap.round;
    final swagWidth = size.width / 3;
    for (var swag = 0; swag < 3; swag++) {
      final left = swag * swagWidth;
      final wire = Path()
        ..moveTo(left, 6)
        ..quadraticBezierTo(left + swagWidth / 2, 29, left + swagWidth, 6);
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = palette.textSecondary.withValues(alpha: .50);
      canvas.drawPath(wire, paint);
      paint.style = PaintingStyle.fill;
      for (var bulb = 0; bulb < 4; bulb++) {
        final t = (bulb + .5) / 4;
        final x = left + t * swagWidth;
        final y = 6 + 46 * t * (1 - t);
        final color = lights[(swag + bulb) % lights.length];
        paint.color = palette.textSecondary.withValues(alpha: .75);
        canvas.drawRect(Rect.fromLTWH(x - 1.5, y, 3, 4), paint);
        paint.color = color.withValues(alpha: .20);
        canvas.drawCircle(Offset(x, y + 6), 7, paint);
        paint.color = color;
        canvas.drawOval(
            Rect.fromCenter(center: Offset(x, y + 6), width: 5, height: 8),
            paint);
      }
    }
    for (var i = 0; i < 16; i++) {
      final t = (snow.value + i * .381) % 1;
      final x = (i + .5) / 16 * size.width + math.sin(t * math.pi * 2 + i) * 5;
      paint.color =
          palette.accent.withValues(alpha: .56 * math.sin(t * math.pi));
      canvas.drawCircle(
          Offset(x, t * size.height), i.isEven ? 1.25 : 1.85, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WinterPainter oldDelegate) =>
      oldDelegate.palette != palette;
}
