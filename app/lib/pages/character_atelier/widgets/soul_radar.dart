import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';

class SoulRadarChart extends StatelessWidget {
  const SoulRadarChart({
    super.key,
    required this.axes,
    this.size = 110,
    this.dark = false,
  });

  final PersonalityAxes axes;
  final double size;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RadarPainter(axes: axes, dark: dark),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({required this.axes, required this.dark});
  final PersonalityAxes axes;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.34;
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = dark
          ? Colors.white.withValues(alpha: 0.16)
          : const Color(0xFFE2E8F0);

    for (final scale in [1.0, 0.55]) {
      final path = Path()
        ..moveTo(c.dx, c.dy - r * scale)
        ..lineTo(c.dx + r * scale, c.dy)
        ..lineTo(c.dx, c.dy + r * scale)
        ..lineTo(c.dx - r * scale, c.dy)
        ..close();
      canvas.drawPath(path, gridPaint);
    }

    canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), gridPaint);
    canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), gridPaint);

    final v0 = (axes.extroversion.clamp(8, 100)) / 100.0;
    final v1 = (axes.warmth.clamp(8, 100)) / 100.0;
    final v2 = (axes.chill.clamp(8, 100)) / 100.0;
    final v3 = (axes.humor.clamp(8, 100)) / 100.0;

    final dataPath = Path()
      ..moveTo(c.dx, c.dy - r * v0)
      ..lineTo(c.dx + r * v1, c.dy)
      ..lineTo(c.dx, c.dy + r * v2)
      ..lineTo(c.dx - r * v3, c.dy)
      ..close();

    canvas.drawPath(
      dataPath,
      Paint()
        ..style = PaintingStyle.fill
        ..color = dark
            ? const Color(0x478FD2FF)
            : const Color(0x426EC0FF),
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = dark ? AppTokens.blue : AppTokens.azure,
    );

    final labelStyle = TextStyle(
      fontSize: 9,
      fontWeight: FontWeight.w600,
      color: dark ? const Color(0xFF9CA3AF) : AppTokens.muted,
    );
    final labels = [
      ('外向', Offset(c.dx, 2)),
      ('温度', Offset(size.width - 10, c.dy - 6)),
      ('松弛', Offset(c.dx, size.height - 12)),
      ('幽默', Offset(10, c.dy - 6)),
    ];
    for (final (text, pos) in labels) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy));
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) =>
      old.axes.extroversion != axes.extroversion ||
      old.axes.warmth != axes.warmth ||
      old.axes.chill != axes.chill ||
      old.axes.humor != axes.humor ||
      old.dark != dark;
}

class DraggableSoulCrystal extends StatefulWidget {
  const DraggableSoulCrystal({super.key, required this.axes});
  final PersonalityAxes axes;

  @override
  State<DraggableSoulCrystal> createState() => _DraggableSoulCrystalState();
}

class _DraggableSoulCrystalState extends State<DraggableSoulCrystal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 36),
  );
  double _rxDeg = 52;
  double _rzDeg = -18;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _spin.addListener(() {
      if (!_dragging && mounted) {
        setState(() => _rzDeg = (_rzDeg + 0.16) % 360);
      }
    });
    _spin.repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced && _spin.isAnimating) {
      _spin.stop();
    } else if (!reduced && !_spin.isAnimating) {
      _spin.repeat();
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) => setState(() => _dragging = true),
      onPanUpdate: (d) {
        setState(() {
          _rzDeg += d.delta.dx * 0.65;
          _rxDeg = (_rxDeg - d.delta.dy * 0.45).clamp(12.0, 78.0);
        });
      },
      onPanEnd: (_) {
        setState(() => _dragging = false);
        AppHaptics.l1();
      },
      onDoubleTap: () {
        AppHaptics.l1();
        setState(() {
          _rxDeg = 52;
          _rzDeg = -18;
        });
      },
      child: SizedBox(
        height: 168,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0014)
                ..rotateX(_rxDeg * math.pi / 180)
                ..rotateZ(_rzDeg * math.pi / 180),
              child: SoulRadarChart(axes: widget.axes, size: 146),
            ),
            const SizedBox(height: 4),
            const Text(
              '拖动调整 3D 视角 · 双击复位',
              style: TextStyle(fontSize: 10.5, color: Color(0xFF9CA3AF)),
            ),
          ],
        ),
      ),
    );
  }
}
