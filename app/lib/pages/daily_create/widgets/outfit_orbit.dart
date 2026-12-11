import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/media/diary_media.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';
import 'package:ai_vlog_app/widgets/common/progressive_frost.dart';

class OutfitOrbit extends StatefulWidget {
  const OutfitOrbit({
    super.key,
    required this.items,
    required this.selected,
    required this.onToggle,
  });
  final List<WardrobeItem> items;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  @override
  State<OutfitOrbit> createState() => _OrbitState();
}

class _OrbitState extends State<OutfitOrbit> with TickerProviderStateMixin {
  late final spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 17453),
  )..repeat();
  late final glide = AnimationController.unbounded(vsync: this);

  @override
  void dispose() {
    spin.dispose();
    glide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox(height: 94, child: Center(child: Text('今日轻装上阵')));
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) {
        spin.stop();
        glide.stop();
      },
      onHorizontalDragUpdate: (d) => glide.value += d.delta.dx * .011,
      onHorizontalDragCancel: () => spin.repeat(),
      onHorizontalDragEnd: (d) {
        spin.repeat();
        glide.animateTo(
          glide.value + (d.primaryVelocity ?? 0) * .0007,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
        );
      },
      child: SizedBox(
        height: 94,
        child: LayoutBuilder(
          builder: (_, box) {
            final rx = math.min(124.0, box.maxWidth * 124 / 390);
            return AnimatedBuilder(
              animation: Listenable.merge([spin, glide]),
              builder: (_, _) {
                final count = widget.items.length;
                final phase = .25 + spin.value * math.pi * 2 + glide.value;
                final angles = [
                  for (var i = 0; i < count; i++)
                    (
                      widget.items[i],
                      count == 1 ? 0.0 : phase + i * 2 * math.pi / count,
                    ),
                ]..sort((a, b) => math.cos(a.$2).compareTo(math.cos(b.$2)));
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    for (final (item, angle) in angles)
                      Transform.translate(
                        key: ValueKey(item.itemId),
                        offset: Offset(
                          math.sin(angle) * rx,
                          math.cos(angle) * 17,
                        ),
                        child: Center(child: _pill(item, angle, box.maxWidth)),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _pill(WardrobeItem item, double angle, double stageWidth) {
    final depth = math.cos(angle);
    final scale = .72 + (depth + 1) * .18;
    final blur = math.max(0.0, (.2 - depth) * 2.5);
    final selected = widget.selected.contains(item.itemId);
    final icon = switch (item.category) {
      'mug_or_prop' => LucideIcons.coffee,
      'bag' => LucideIcons.shoppingBag,
      'glasses' => LucideIcons.glasses,
      _ => LucideIcons.shirt,
    };
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 1 / 760)
        ..rotateY(math.sin(angle) * math.pi / 6)
        ..scaleByDouble(scale, scale, 1, 1),
      child: Opacity(
        opacity: .56 + (depth + 1) * .22,
        child: ImageFiltered(
          enabled: blur > .08,
          imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: BackdropFilter(
              filter: frostedFilter(18, 1.4),
              child: Semantics(
                button: true,
                selected: selected,
                label: item.name,
                child: Material(
                  color: selected
                      ? const Color(0xe62c89ed)
                      : const Color(0x33ffffff),
                  shape: const StadiumBorder(
                    side: BorderSide(color: Color(0xb0ffffff)),
                  ),
                  child: InkWell(
                    onTap: () {
                      AppHaptics.l1();
                      widget.onToggle(item.itemId);
                    },
                    child: Container(
                      height: 40,
                      constraints: BoxConstraints(maxWidth: stageWidth * .43),
                      padding: const EdgeInsets.only(left: 12, right: 15),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (resolveApiUrl(item.refImageUri) != null)
                            ClipOval(
                              child: SizedBox.square(
                                dimension: 22,
                                child: AppNetworkImage(
                                  url: item.refImageUri,
                                  fit: BoxFit.cover,
                                  fallback: Icon(
                                    icon,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            )
                          else
                            Icon(icon, size: 14, color: Colors.white),
                          const SizedBox(width: 7),
                          Flexible(
                            child: ExcludeSemantics(
                              child: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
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
            ),
          ),
        ),
      ),
    );
  }
}
