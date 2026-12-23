import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// The same 140-point scene is used in navigation, on the welcome screen
/// and by the assistant's latest message. Only the canvas repaints.
class NhtkAtom extends StatefulWidget {
  const NhtkAtom({
    required this.size,
    this.active = false,
    this.busy = false,
    this.moving = true,
    super.key,
  });

  final double size;
  final bool active;
  final bool busy;
  final bool moving;

  @override
  State<NhtkAtom> createState() => _NhtkAtomState();
}

class _NhtkAtomState extends State<NhtkAtom>
    with SingleTickerProviderStateMixin {
  late final _phase = AnimationController(vsync: this);
  bool _enabled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled = !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void didUpdateWidget(NhtkAtom oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active ||
        widget.busy != oldWidget.busy ||
        widget.moving != oldWidget.moving) {
      _sync();
    }
  }

  void _sync() {
    if (!_enabled || !widget.moving) {
      _phase.stop();
      if (MediaQuery.disableAnimationsOf(context)) _phase.value = 0;
      return;
    }
    final period = Duration(
        seconds: widget.busy
            ? 10
            : widget.active
                ? 24
                : 40);
    if (!_phase.isAnimating || _phase.duration != period) {
      _phase.duration = period;
      _phase.repeat();
    }
  }

  @override
  void dispose() {
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _AtomPainter(_phase),
          willChange: _enabled && widget.moving,
        ),
      );
}

typedef _Point = ({Offset xy, double z});
typedef _Orbit = ({Offset axis, Offset normal, _Point electron});

class _AtomPainter extends CustomPainter {
  _AtomPainter(this.phase) : super(repaint: phase);
  final Animation<double> phase;

  // The ellipses in Figma are projections of circles of radius 52.
  // The short axis projects to 20 with another 48 in depth.
  _Orbit _orbit(int index, double time) {
    final azimuth = math.pi / 12 + index * math.pi / 3 + time;
    final pitch = 0.19 * math.sin(time * 2);
    final yaw = 0.14 * math.sin(time * 3);
    _Point project(double x, double y, double z) {
      final a = x * math.cos(azimuth) - y * math.sin(azimuth);
      final b = x * math.sin(azimuth) + y * math.cos(azimuth);
      final depth = b * math.sin(pitch) + z * math.cos(pitch);
      return (
        xy: Offset(a * math.cos(yaw) + depth * math.sin(yaw),
            b * math.cos(pitch) - z * math.sin(pitch)),
        z: depth * math.cos(yaw) - a * math.sin(yaw),
      );
    }

    final u = project(52, 0, 0);
    final v = project(0, 20, 48);
    final angle = const [6, -5, 4][index] * time + (index == 1 ? math.pi : 0);
    _Point at(double a) => (
          xy: u.xy * math.cos(a) + v.xy * math.sin(a),
          z: u.z * math.cos(a) + v.z * math.sin(a),
        );
    final start = math.atan2(-u.z, v.z);
    return (
      axis: at(start).xy,
      normal: at(start + math.pi / 2).xy,
      electron: at(angle)
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final time = phase.value * math.pi * 2;
    final radius = size.shortestSide / 2;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(radius / 70);
    final rim = radius < 30 ? 1.45 * 70 / radius : 1.8;
    const circle = Rect.fromLTWH(-70, -70, 140, 140);
    final light = RadialGradient(
      center: Alignment(0.10 * math.sin(time * 2), -0.086 * math.sin(time)),
      colors: const [Color(0xff849ef5), Color(0xff5a6fbe), Color(0xff354986)],
      stops: const [0, 0.58, 1],
    );
    canvas.drawCircle(Offset.zero, 70 - rim / 2,
        Paint()..shader = light.createShader(circle));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rim
      ..color = const Color(0xffa4b4ff);
    canvas.drawCircle(Offset.zero, 70 - rim / 2, line);
    final orbits = List.generate(3, (i) => _orbit(i, time), growable: false);
    final fill = Paint();
    line.strokeWidth = math.max(1.1, 0.94 * 70 / radius);
    for (final side in const [-1.0, 1.0]) {
      final front = side > 0;
      fill.color = front ? const Color(0xfff2f9ff) : const Color(0xffdce8ff);
      if (front) {
        canvas.drawCircle(Offset.zero, 11 + 1.1 * math.sin(5 * time), fill);
      }
      line.color = front ? const Color(0xffd0ebff) : const Color(0xc2d0ebff);
      for (final orbit in orbits) {
        final Offset(:dx, :dy) = orbit.axis;
        final a = orbit.normal.dx * side;
        final b = orbit.normal.dy * side;
        const k = 0.55228475;
        final path = Path()
          ..moveTo(dx, dy)
          ..cubicTo(dx + a * k, dy + b * k, a + dx * k, b + dy * k, a, b)
          ..cubicTo(a - dx * k, b - dy * k, -dx + a * k, -dy + b * k, -dx, -dy);
        canvas.drawPath(path, line);
      }
      for (final orbit in orbits) {
        final p = orbit.electron;
        if ((p.z >= 0) == front) {
          canvas.drawCircle(p.xy, 4.2 * (1 + p.z / 210), fill);
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AtomPainter oldDelegate) => oldDelegate.phase != phase;
}
