import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';
export 'package:skeletonizer/skeletonizer.dart' show Bone;

/// A single loading region owns the shimmer for all its explicit bones.
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({
    super.key,
    required this.label,
    required this.child,
    this.enabled = true,
  });
  final String label;
  final Widget child;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    const base = Color(0xffe6ecf3);
    return Semantics(
      label: enabled ? label : null,
      liveRegion: enabled,
      child: Skeletonizer.zone(
        enabled: enabled,
        effect: MediaQuery.disableAnimationsOf(context)
            ? const SolidColorEffect(color: base)
            : const ShimmerEffect(
                baseColor: base,
                highlightColor: Color(0xfff2f6fa),
                duration: Duration(milliseconds: 1150),
              ),
        child: child,
      ),
    );
  }
}
