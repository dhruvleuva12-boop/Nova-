import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

enum OrbMode { idle, connecting, listening, thinking, speaking, error }

/// Glowing orb whose motion depends on the real app state. `level` (0..1) is
/// the measured audio level when a voice session is running.
class AiOrb extends StatefulWidget {
  const AiOrb({super.key, required this.mode, this.level = 0, this.size = 180});
  final OrbMode mode;
  final double level;
  final double size;
  @override
  State<AiOrb> createState() => _AiOrbState();
}

class _AiOrbState extends State<AiOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Assistant status: ${widget.mode.name}',
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(
          size: Size.square(widget.size),
          painter: _OrbPainter(_c.value, widget.mode, widget.level),
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter(this.t, this.mode, this.level);
  final double t;
  final OrbMode mode;
  final double level;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final base = size.width * 0.30;
    final wave = math.sin(t * 2 * math.pi);
    double pulse;
    switch (mode) {
      case OrbMode.listening:
        pulse = 0.05 * wave + level * 0.5;
      case OrbMode.speaking:
        pulse = 0.04 * wave + level * 0.6;
      case OrbMode.thinking:
        pulse = 0.10 * math.sin(t * 6 * math.pi);
      case OrbMode.connecting:
        pulse = 0.06 * math.sin(t * 4 * math.pi);
      case OrbMode.error:
        pulse = 0;
      case OrbMode.idle:
        pulse = 0.03 * wave;
    }
    final r = base * (1 + pulse);
    final glow = mode == OrbMode.error ? NovaColors.danger : NovaColors.purple;
    final core = mode == OrbMode.error ? NovaColors.danger : NovaColors.blue;

    canvas.drawCircle(
      c, r * 1.9,
      Paint()..shader = RadialGradient(colors: [glow.withValues(alpha: 0.35), Colors.transparent]).createShader(Rect.fromCircle(center: c, radius: r * 1.9)),
    );
    if (mode == OrbMode.thinking) {
      final rect = Rect.fromCircle(center: c, radius: r * 1.35);
      canvas.drawArc(
        rect, t * 2 * math.pi, math.pi * 1.2, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round..color = NovaColors.blue,
      );
    }
    canvas.drawCircle(
      c, r,
      Paint()..shader = RadialGradient(
        center: const Alignment(-0.3, -0.4),
        colors: [Colors.white.withValues(alpha: 0.9), core, glow, NovaColors.navy],
        stops: const [0.0, 0.3, 0.7, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_OrbPainter old) => old.t != t || old.mode != mode || old.level != level;
}
