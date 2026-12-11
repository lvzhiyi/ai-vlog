import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';
import 'package:ai_vlog_app/widgets/common/progressive_frost.dart';

class AmbientMistScaffold extends StatelessWidget {
  const AmbientMistScaffold({
    super.key,
    required this.index,
    required this.onTab,
    required this.body,
    this.toolbar,
    this.tint = const Color(0x708accff),
  });
  final int index;
  final ValueChanged<int> onTab;
  final Widget body;
  final Widget? toolbar;
  final Color tint;
  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final navHeight = math.max(
      52.0,
      28 + MediaQuery.textScalerOf(context).scale(15),
    );
    final topSurface = Color.alphaBlend(tint, AppTokens.canvas);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: index == 2
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SheetBackdrop(
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedContainer(
                duration: reducedMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, .40, 1],
                    colors: [topSurface, AppTokens.canvas, AppTokens.canvas],
                  ),
                ),
              ),
              body,
              if (toolbar != null)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: AmbientGlassBar(
                    top: true,
                    height: safe.top + 50,
                    surfaceColor: topSurface,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: toolbar,
                      ),
                    ),
                  ),
                ),
              if (MediaQuery.viewInsetsOf(context).bottom == 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AmbientGlassBar(
                    top: false,
                    height: navHeight + 12 + safe.bottom,
                    surfaceColor: AppTokens.canvas,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                        child: LayoutBuilder(
                          builder: (context, box) => Stack(
                            children: [
                              AnimatedAlign(
                                duration: reducedMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 160),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment(-1.0 + (index * 2 / 3), 0),
                                child: Container(
                                  width: box.maxWidth / 4,
                                  height: navHeight,
                                  decoration: BoxDecoration(
                                    color: AppTokens.ice,
                                    borderRadius: BorderRadius.circular(99),
                                    boxShadow: const [AppTokens.shadow],
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  for (int i = 0; i < 4; i++)
                                    Expanded(
                                      child: Semantics(
                                        selected: i == index,
                                        button: true,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(
                                            99,
                                          ),
                                          onTap: () {
                                            if (index != i) {
                                              AppHaptics.l1();
                                              onTab(i);
                                            }
                                          },
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                [
                                                  LucideIcons.house,
                                                  LucideIcons.sparkles,
                                                  LucideIcons.video,
                                                  LucideIcons.bookOpen,
                                                ][i],
                                                size: 21,
                                                color: i == index
                                                    ? AppTokens.ink
                                                    : AppTokens.muted,
                                              ),
                                              Text(
                                                ['主页', '角色', '拍摄', '日记'][i],
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: i == index
                                                      ? AppTokens.ink
                                                      : AppTokens.muted,
                                                  fontWeight: i == index
                                                      ? FontWeight.bold
                                                      : FontWeight.normal,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AmbientGlassBar extends StatelessWidget {
  const AmbientGlassBar({
    super.key,
    required this.top,
    required this.height,
    required this.surfaceColor,
    required this.child,
  });
  final bool top;
  final double height;
  final Color surfaceColor;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final total = height + (top ? 18.0 : 24.0);
    return SizedBox(
      height: total,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ProgressiveFrost(
            edge: top ? AxisDirection.down : AxisDirection.up,
            radius: top ? 16 : 18,
            solidUntil: top ? .45 : .42,
            tint: LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              stops: top
                  ? const [0.0, 0.42, 0.76, 1.0]
                  : const [0.0, 0.42, 0.76, 1.0],
              colors: top
                  ? [
                      surfaceColor.withValues(alpha: .88),
                      surfaceColor.withValues(alpha: .60),
                      surfaceColor.withValues(alpha: .16),
                      surfaceColor.withValues(alpha: 0),
                    ]
                  : [
                      surfaceColor.withValues(alpha: .95),
                      surfaceColor.withValues(alpha: .74),
                      surfaceColor.withValues(alpha: .24),
                      surfaceColor.withValues(alpha: 0),
                    ],
            ),
          ),
          Align(
            alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
            child: SizedBox(height: height, child: child),
          ),
        ],
      ),
    );
  }
}

OverlayEntry? _activeToast;
void showMistToast(BuildContext context, String message) {
  _activeToast?.remove();
  _activeToast?.dispose();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _DropToast(
      message: message,
      onDone: () {
        if (identical(_activeToast, entry)) {
          _activeToast = null;
          entry.remove();
          entry.dispose();
        }
      },
    ),
  );
  _activeToast = entry;
  Overlay.of(context, rootOverlay: true).insert(entry);
}

class _DropToast extends StatefulWidget {
  const _DropToast({required this.message, required this.onDone});
  final String message;
  final VoidCallback onDone;
  @override
  State<_DropToast> createState() => _DropToastState();
}

class _DropToastState extends State<_DropToast>
    with SingleTickerProviderStateMixin {
  late final motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    reverseDuration: const Duration(milliseconds: 220),
  );
  Timer? hold;
  @override
  void initState() {
    super.initState();
    motion.forward().then((_) {
      if (!mounted) return;
      hold = Timer(const Duration(milliseconds: 2300), () {
        motion.reverse().then((_) {
          if (mounted) widget.onDone();
        });
      });
    });
  }

  @override
  void dispose() {
    hold?.cancel();
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: 16,
    right: 16,
    top: MediaQuery.paddingOf(context).top + 10,
    child: IgnorePointer(
      child: Center(
        child: AnimatedBuilder(
          animation: motion,
          builder: (_, child) {
            final t = motion.status == AnimationStatus.reverse
                ? Curves.easeOut.transform(motion.value)
                : Curves.easeOutBack.transform(motion.value);
            return Transform.translate(
              offset: Offset(0, -84 * (1 - t)),
              child: Transform.scale(
                scale: .86 + .14 * t,
                child: Opacity(opacity: motion.value, child: child),
              ),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Material(
                color: const Color(0xf018191c),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 14,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.circleCheck,
                        color: Color(0xff2ac769),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.message,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
