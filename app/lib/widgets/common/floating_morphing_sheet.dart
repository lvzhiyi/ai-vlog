import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';

typedef SheetDrill = void Function(String, WidgetBuilder);
typedef SheetContent = Widget Function(BuildContext, SheetDrill);

class SheetBackdrop extends StatefulWidget {
  const SheetBackdrop({super.key, required this.child});
  final Widget child;
  @override
  State<SheetBackdrop> createState() => _BackdropState();
}

class _BackdropState extends State<SheetBackdrop> {
  int count = 0;
  void change(int delta) {
    if (mounted) setState(() => count += delta);
  }

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: count > 0 ? 0.955 : 1,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    child: widget.child,
  );
}

Future<T?> showMorphingSheet<T>(
  BuildContext context, {
  required String title,
  required SheetContent builder,
  double horizontalPadding = 18,
}) async {
  final backdrop = context.findAncestorStateOfType<_BackdropState>();
  backdrop?.change(1);
  AppHaptics.l2();
  try {
    return await showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x470d1520),
      builder: (_) => _Panel(title, builder, horizontalPadding),
    );
  } finally {
    backdrop?.change(-1);
    AppHaptics.l2();
  }
}

class _Panel extends StatefulWidget {
  const _Panel(this.title, this.builder, this.horizontalPadding);
  final double horizontalPadding;
  final String title;
  final SheetContent builder;
  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  final pages = <(String, WidgetBuilder)>[];
  bool forward = true;
  int revision = 0;
  void drill(String title, WidgetBuilder builder) {
    forward = true;
    revision++;
    AppHaptics.l2();
    setState(() => pages.add((title, builder)));
  }

  void back() {
    if (pages.isEmpty) return;
    forward = false;
    revision++;
    AppHaptics.l1();
    setState(pages.removeLast);
  }

  @override
  Widget build(BuildContext context) {
    final page = pages.lastOrNull;
    return PopScope(
      canPop: pages.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && pages.isNotEmpty) back();
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          10,
          8,
          10,
          10 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTokens.sheetRadius),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 9),
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xffdce2ea),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: pages.isEmpty
                            ? null
                            : IconButton(
                                onPressed: back,
                                tooltip: '返回',
                                icon: const Icon(LucideIcons.chevronLeft, size: 20),
                              ),
                      ),
                      Expanded(
                        child: Text(
                          page?.$1 ?? widget.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '关闭',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(LucideIcons.x, size: 20),
                      ),
                    ],
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        widget.horizontalPadding,
                        8,
                        widget.horizontalPadding,
                        18,
                      ),
                      child: AnimatedSize(
                        duration: const Duration(milliseconds: 550),
                        curve: _SheetSpring(),
                        alignment: Alignment.topCenter,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          layoutBuilder: (current, outgoing) => ClipRect(
                            child: Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                for (final old in outgoing)
                                  Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    child: IgnorePointer(
                                      child: ExcludeSemantics(child: old),
                                    ),
                                  ),
                                ?current,
                              ],
                            ),
                          ),
                          transitionBuilder: (child, animation) =>
                              AnimatedBuilder(
                                animation: animation,
                                child: child,
                                builder: (_, body) {
                                  final incoming =
                                      child.key == ValueKey(revision);
                                  final sign =
                                      (forward ? 1.0 : -1.0) *
                                      (incoming ? 1 : -1);
                                  return FractionalTranslation(
                                    translation: Offset(
                                      sign * .20 * (1 - animation.value),
                                      0,
                                    ),
                                    child: Opacity(
                                      opacity: animation.value,
                                      child: body,
                                    ),
                                  );
                                },
                              ),
                          child: KeyedSubtree(
                            key: ValueKey(revision),
                            child: page == null
                                ? widget.builder(context, drill)
                                : page.$2(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetSpring extends Curve {
  final simulation = SpringSimulation(
    const SpringDescription(mass: 1, stiffness: 320, damping: 28),
    0,
    1,
    0,
  );
  @override
  double transformInternal(double t) => simulation.x(t * .55);
}
