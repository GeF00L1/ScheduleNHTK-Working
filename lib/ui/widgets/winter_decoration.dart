import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

bool showsWinterDecoration(int month, int day) =>
    (month == 12 && day >= 15) || (month == 1 && day <= 14);

class WinterDecoration extends StatelessWidget {
  const WinterDecoration({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: SizedBox(
          height: 44,
          width: double.infinity,
          child:
              CustomPaint(painter: _GarlandPainter(LinearPalette.of(context))),
        ),
      ),
    );
  }
}

class WinterSnow extends StatefulWidget {
  const WinterSnow({super.key});

  @override
  State<WinterSnow> createState() => _WinterSnowState();
}

class _WinterSnowState extends State<WinterSnow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _snow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 17),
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
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _SnowPainter(_snow, palette),
          ),
        ),
      ),
    );
  }
}

class _GarlandPainter extends CustomPainter {
  _GarlandPainter(this.palette);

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
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GarlandPainter oldDelegate) =>
      oldDelegate.palette != palette;
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.snow, this.palette) : super(repaint: snow);

  final Animation<double> snow;
  final LinearPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final color = palette.background.computeLuminance() < .5
        ? const Color(0xFFE7F2FF)
        : const Color(0xFF6987B6);
    final count = size.width >= 700 ? 72 : 54;
    final phases = snow.value;
    for (var i = 0; i < count; i++) {
      final depth = (i % 5) / 4;
      final t = (phases * (i % 7 == 0 ? 2 : 1) + i * .38197) % 1;
      final x = size.width * ((i * .61803 + .03) % 1) +
          math.sin(t * math.pi * 2 + i) * (4 + 8 * depth);
      paint.color = color.withValues(
        alpha: (.18 + .32 * depth) * math.sin(t * math.pi),
      );
      canvas.drawCircle(Offset(x, t * size.height), .9 + 1.6 * depth, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.snow != snow;
}
