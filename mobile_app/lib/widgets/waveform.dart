import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Draws measured audio levels (0..1). Flat when there is no audio.
class Waveform extends StatelessWidget {
  const Waveform({super.key, required this.levels, this.height = 64});
  final Iterable<double> levels;
  final double height;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(double.infinity, height), painter: _WavePainter(levels.toList()));
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.v);
  final List<double> v;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 36;
    final w = size.width / n;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.5
      ..shader = NovaColors.gradient.createShader(Offset.zero & size);
    final offset = n - v.length;
    for (var i = 0; i < n; i++) {
      final lvl = i < offset ? 0.0 : v[i - offset];
      final h = 4 + math.sqrt(lvl) * (size.height - 4);
      final x = w * i + w / 2;
      canvas.drawLine(Offset(x, size.height / 2 - h / 2), Offset(x, size.height / 2 + h / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => true;
}
