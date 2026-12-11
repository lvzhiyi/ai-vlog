import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:haze/haze.dart';

ImageFilter frostedFilter(double radius, double saturation) {
  final blur = ImageFilter.blur(
    sigmaX: radius,
    sigmaY: radius,
    tileMode: TileMode.clamp,
  );
  if ((saturation - 1).abs() < 0.001) return blur;
  final r = .2126 * (1 - saturation);
  final g = .7152 * (1 - saturation);
  final b = .0722 * (1 - saturation);
  return ImageFilter.compose(
    outer: ColorFilter.matrix([
      r + saturation,
      g,
      b,
      0,
      0,
      r,
      g + saturation,
      b,
      0,
      0,
      r,
      g,
      b + saturation,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
    ]),
    inner: blur,
  );
}

/// Smooth variable-radius progressive blur backed by a GPU fragment shader
/// under Impeller, with a clean gradient wash melting into the scene.
class ProgressiveFrost extends StatelessWidget {
  const ProgressiveFrost({
    super.key,
    required this.edge,
    required this.radius,
    required this.solidUntil,
    required this.tint,
    this.saturation = 1,
  });

  final AxisDirection edge;
  final double radius, solidUntil, saturation;
  final Gradient tint;

  HazeEdge get _hazeEdge => switch (edge) {
    AxisDirection.down => HazeEdge.top,
    AxisDirection.up => HazeEdge.bottom,
    AxisDirection.right => HazeEdge.left,
    AxisDirection.left => HazeEdge.right,
  };

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (ImageFilter.isShaderFilterSupported)
            Haze(edge: _hazeEdge, sigma: radius)
          else
            ClipRect(
              child: BackdropFilter(
                filter: frostedFilter(radius * .45, saturation),
                child: const SizedBox.expand(),
              ),
            ),
          DecoratedBox(decoration: BoxDecoration(gradient: tint)),
        ],
      ),
    );
  }
}
