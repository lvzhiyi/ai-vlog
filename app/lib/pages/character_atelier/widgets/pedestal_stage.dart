import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';

class AtelierPedestalStage extends StatefulWidget {
  const AtelierPedestalStage({
    super.key,
    required this.characters,
    required this.active,
    required this.moodKey,
    required this.moodLabel,
    this.moodMark = AtelierMark.daily,
    required this.archetypeLabel,
    required this.voiceLabel,
    required this.onSelectCharacter,
    required this.onTapMood,
    required this.onTapArchetype,
    required this.onTapVoice,
    this.isAuditioning = false,
    this.sampleLine = '',
  });

  final List<CharacterSummary> characters;
  final CharacterDetail? active;
  final String moodKey;
  final String moodLabel;
  final AtelierMark moodMark;
  final String archetypeLabel;
  final String voiceLabel;
  final Future<void> Function(String) onSelectCharacter;
  final VoidCallback onTapMood;
  final VoidCallback onTapArchetype;
  final VoidCallback onTapVoice;
  final bool isAuditioning;
  final String sampleLine;

  @override
  State<AtelierPedestalStage> createState() => _AtelierPedestalStageState();
}

class _AtelierPedestalStageState extends State<AtelierPedestalStage>
    with TickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );
  late final AnimationController _slide = AnimationController(
    vsync: this,
    lowerBound: -1,
    upperBound: 1,
    value: 0,
  );
  bool _flipped = false;
  bool _settling = false;

  @override
  void didUpdateWidget(AtelierPedestalStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active?.id != widget.active?.id) {
      _slide.value = 0;
      _flipped = false;
    }
  }

  Future<void> _settle(int step) async {
    if (_settling) return;
    final chars = widget.characters;
    final index = chars.indexWhere((c) => c.id == widget.active?.id);
    if (index < 0 || chars.length < 2) return;
    final target = chars[(index + step) % chars.length].id;
    _settling = true;
    try {
      final duration = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220);
      await _slide
          .animateTo(
            step.toDouble(),
            duration: duration,
            curve: Curves.easeOutCubic,
          )
          .orCancel;
      if (step != 0 && mounted) {
        AppHaptics.l1();
        await widget.onSelectCharacter(target);
        // Let the parent's new active character reach didUpdateWidget first.
        await WidgetsBinding.instance.endOfFrame;
        if (mounted && _slide.value != 0) {
          await _slide
              .animateTo(0, duration: duration, curve: Curves.easeOutCubic)
              .orCancel;
        }
      }
    } on TickerCanceled {
      // The stage was disposed or the active character changed externally.
    } finally {
      _settling = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allow = !MediaQuery.disableAnimationsOf(context);
    if (allow && !_float.isAnimating) {
      _float.repeat(reverse: true);
    } else if (!allow && _float.isAnimating) {
      _float.stop();
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chars = widget.characters;
    final activeId = widget.active?.id;
    final activeIdx = chars.indexWhere((c) => c.id == activeId);
    final idx = activeIdx < 0 ? 0 : activeIdx;
    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = math.max(1.0, constraints.maxWidth / 2 - 87);
        return SizedBox(
          height: 368,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragUpdate: chars.length < 2
                ? null
                : (details) {
                    if (_settling) return;
                    _slide.value = (_slide.value - details.delta.dx / spacing)
                        .clamp(-1.0, 1.0);
                  },
            onHorizontalDragEnd: chars.length < 2
                ? null
                : (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    final step = velocity.abs() > 400
                        ? -velocity.sign.toInt()
                        : _slide.value.abs() >= 0.35
                        ? _slide.value.sign.toInt()
                        : 0;
                    _settle(step);
                  },
            onHorizontalDragCancel: chars.length < 2 ? null : () => _settle(0),
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Brushed Titanium & Frosted Glass Pedestal
                Positioned(
                  bottom: 0,
                  child: SizedBox(
                    width: 300,
                    height: 112,
                    child: CustomPaint(painter: _PedestalPainter()),
                  ),
                ),
                // Pulsing Floor Shadow
                AnimatedBuilder(
                  animation: _float,
                  builder: (_, _) {
                    final t = Curves.easeInOut.transform(_float.value);
                    final scale = 1.0 - t * 0.08;
                    return Positioned(
                      bottom: 52,
                      child: Transform.scale(
                        scale: scale,
                        child: Container(
                          width: 152,
                          height: 22,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0D1520)
                                    .withValues(alpha: 0.2),
                                blurRadius: 14,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_slide, _float]),
                    builder: (context, _) {
                      final page = _slide.value;
                      final slots =
                          [
                            if (chars.length > 1 && page < 0) -2,
                            if (chars.length > 1) -1,
                            0,
                            if (chars.length > 1) 1,
                            if (chars.length > 1 && page > 0) 2,
                          ]..sort(
                            (a, b) =>
                                (b - page).abs().compareTo((a - page).abs()),
                          );
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          for (final slot in slots)
                            _portraitSlot(slot, idx, page, spacing),
                        ],
                      );
                    },
                  ),
                ),
                // 3 Z-depth Floating Glass Capsules
                Positioned(
                  left: 16,
                  top: 34,
                  child: _OrbitGlassPill(
                    label: widget.moodLabel,
                    mark: widget.moodMark,
                    onTap: widget.onTapMood,
                  ),
                ),
                Positioned(
                  right: 16,
                  top: 230,
                  child: _OrbitGlassPill(
                    dotColor: const Color(0xFF2B8FFF),
                    label: widget.archetypeLabel,
                    onTap: widget.onTapArchetype,
                  ),
                ),
                Positioned(
                  left: 20,
                  bottom: 72,
                  child: _OrbitGlassPill(
                    label: widget.voiceLabel,
                    hasWave: true,
                    onTap: widget.onTapVoice,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _portraitSlot(int slot, int index, double page, double spacing) {
    final distance = slot - page;
    final depth = distance.abs().clamp(0.0, 1.0);
    final fade = (2 - distance.abs()).clamp(0.0, 1.0);
    final chars = widget.characters;
    final summary = chars.isEmpty ? null : chars[(index + slot) % chars.length];
    final scale = 1 - 0.34 * depth;
    return Transform(
      key: ValueKey(slot),
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..translateByDouble(
          distance * spacing,
          -26 - 18 * depth - 6 * (1 - depth) * math.sin(_float.value * math.pi),
          0,
          1,
        )
        ..setEntry(3, 2, 0.0012)
        ..rotateY(-distance.clamp(-1.0, 1.0) * 0.45)
        ..scaleByDouble(scale, scale, 1, 1),
      child: Opacity(
        opacity: (1 - 0.44 * depth) * fade,
        child: GestureDetector(
          onTap: () {
            if (_settling) return;
            if (slot != 0) {
              _settle(slot.sign);
            } else {
              AppHaptics.l1();
              setState(() => _flipped = !_flipped);
            }
          },
          child: ImageFiltered(
            enabled: depth > 0,
            imageFilter: ImageFilter.blur(
              sigmaX: 1.8 * depth,
              sigmaY: 1.8 * depth,
            ),
            child: slot == 0 || summary == null
                ? _MainPortraitCard(
                    character: widget.active,
                    moodKey: widget.moodKey,
                    moodLabel: widget.moodLabel,
                    archetypeLabel: widget.archetypeLabel,
                    sampleLine: widget.sampleLine,
                    flipped: _flipped,
                    isAuditioning: widget.isAuditioning,
                  )
                : _SideCard(character: summary),
          ),
        ),
      ),
    );
  }
}

class _MainPortraitCard extends StatelessWidget {
  const _MainPortraitCard({
    required this.character,
    required this.moodKey,
    required this.moodLabel,
    required this.archetypeLabel,
    required this.sampleLine,
    required this.flipped,
    required this.isAuditioning,
  });
  final CharacterDetail? character;
  final String moodKey;
  final String moodLabel;
  final String archetypeLabel;
  final String sampleLine;
  final bool flipped;
  final bool isAuditioning;

  @override
  Widget build(BuildContext context) {
    final c = character;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final quote = sampleLine.isNotEmpty
        ? sampleLine
        : atelierArchetypeFor(c?.personaArchetype ?? 'relaxed_sarcastic')
              .sampleLine;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: flipped ? math.pi : 0),
      duration: reduce ? Duration.zero : const Duration(milliseconds: 560),
      curve: const Cubic(0.22, 1.12, 0.36, 1),
      builder: (_, angle, _) {
        final showBack = angle >= math.pi / 2;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0011)
            ..rotateY(angle),
          child: Container(
            width: 184,
            height: 276,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F1C2E).withValues(alpha: 0.16),
                  blurRadius: 30,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Colors.white, Color(0xFFF0F8FF)],
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${c?.name ?? '角色'} · $archetypeLabel',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AtelierStyle.azure,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '「$quote」',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AtelierStyle.ink,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      if (c != null)
                        AtelierPortrait.of(c, moodKey)
                      else
                        const ColoredBox(color: AtelierStyle.ice),
                      if (isAuditioning)
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xCC0D1520),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.graphic_eq_rounded,
                                  size: 13,
                                  color: AtelierStyle.sky,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    '正在试听「$moodLabel」声线…',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _SideCard extends StatelessWidget {
  const _SideCard({required this.character});
  final CharacterSummary character;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 184,
      height: 276,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.72),
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: AtelierPortrait(
        name: character.name,
        mood: 'neutral',
        imageUrl: character.avatarUrl,
        city: character.city,
        compact: true,
      ),
    );
  }
}

class _OrbitGlassPill extends StatelessWidget {
  const _OrbitGlassPill({
    required this.label,
    required this.onTap,
    this.dotColor,
    this.mark,
    this.hasWave = false,
  });

  final String label;
  final VoidCallback onTap;
  final Color? dotColor;
  final AtelierMark? mark;
  final bool hasWave;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppHaptics.l1();
        onTap();
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: Colors.white.withValues(alpha: 0.94)),
              boxShadow: const [AppTokens.shadow],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (mark != null) ...[mark!.badge(), const SizedBox(width: 5)],
                if (dotColor != null) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.ink,
                  ),
                ),
                if (hasWave) ...[
                  const SizedBox(width: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final h in const [5.0, 10.0, 7.0])
                        Container(
                          width: 2.5,
                          height: h,
                          margin: const EdgeInsets.only(left: 2),
                          decoration: BoxDecoration(
                            color: AppTokens.azure,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PedestalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Brushed titanium cylinder
    final bodyRect = Rect.fromLTWH(w * 0.16, h * 0.42, w * 0.68, h * 0.44);
    final bodyPath = Path()
      ..moveTo(bodyRect.left, bodyRect.top)
      ..lineTo(bodyRect.left, bodyRect.bottom - 14)
      ..quadraticBezierTo(
        w * 0.5,
        bodyRect.bottom + 14,
        bodyRect.right,
        bodyRect.bottom - 14,
      )
      ..lineTo(bodyRect.right, bodyRect.top)
      ..close();
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF9BA4B2),
            Color(0xFFEAEFF5),
            Color(0xFFFFFFFF),
            Color(0xFFB3BCC8),
            Color(0xFF8C95A2),
          ],
        ).createShader(bodyRect),
    );

    // Frosted glass top disc
    final topRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.40),
      width: w * 0.66,
      height: 36,
    );
    canvas.drawOval(
      topRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xEEFFFFFF), Color(0xCCE8F4FF), Color(0xBB9BD2FF)],
        ).createShader(topRect),
    );
    canvas.drawOval(
      topRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
