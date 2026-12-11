import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/soul_radar.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';

/// B6 · 全息 IP 档案卡 — 1:1 port of `buildB6HoloHtml`.
class HoloCardPage extends StatefulWidget {
  const HoloCardPage({super.key, required this.character, this.mood = 'neutral'});
  final CharacterDetail character;
  final String mood;

  @override
  State<HoloCardPage> createState() => _HoloCardPageState();
}

class _HoloCardPageState extends State<HoloCardPage> {
  final GlobalKey _cardKey = GlobalKey();
  double _yawDeg = 0;
  bool _flipped = false;
  bool _savingImage = false;

  Future<Uint8List?> _captureCardPng() async {
    final boundary =
        _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }

  Future<void> _saveImage() async {
    if (_savingImage) return;
    AppHaptics.l2();
    if (kIsWeb) {
      showMistToast(context, '请在手机端保存图片到相册');
      return;
    }
    setState(() => _savingImage = true);
    try {
      final png = await _captureCardPng();
      if (png == null || png.isEmpty) {
        if (mounted) showMistToast(context, '截图生成失败，请重试');
        return;
      }
      await Gal.putImageBytes(
        png,
        name: 'ai_vlog_${widget.character.id}_ip_card',
      );
      if (mounted) {
        AppHaptics.l3();
        showMistToast(context, '已保存高清 IP 档案卡至相册');
      }
    } catch (_) {
      if (mounted) showMistToast(context, '保存相册失败，请检查相册权限');
    } finally {
      if (mounted) setState(() => _savingImage = false);
    }
  }

  Future<void> _shareCard() async {
    AppHaptics.l2();
    final c = widget.character;
    final arch = atelierArchetypeFor(c.personaArchetype);
    final phrases = c.catchphrases.take(3).map((e) => '「$e」').join(' · ');
    final summary = [
      '✦ AI Vlog IP 档案卡｜${c.name} · Day ${c.currentDayIndex}',
      '${c.city} · ${c.occupation} · ${arch.name}',
      if (c.bio.isNotEmpty) c.bio,
      if (phrases.isNotEmpty) '口癖：$phrases',
      '声线：${c.voiceId}（${atelierVoiceFor(c.voiceId).desc}）',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: summary));
    if (mounted) showMistToast(context, '已复制角色 IP 档案卡名片，可直接粘贴分享');
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.character;
    final norm = ((_yawDeg % 360) + 360) % 360;
    final showBack = norm > 90 && norm < 270;

    return AtelierDetailScaffold(
      title: '全息 IP 档案卡',
      dark: true,
      showFooter: false,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 18),
          child: Center(
            child: GestureDetector(
              onHorizontalDragUpdate: (d) {
                setState(() => _yawDeg += d.delta.dx * 0.75);
              },
              onTap: () {
                AppHaptics.l1();
                setState(() {
                  _flipped = !_flipped;
                  _yawDeg = _flipped ? 180 : 0;
                });
              },
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: _yawDeg),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                builder: (_, yaw, _) {
                  final angle = yaw * math.pi / 180;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0011)
                      ..rotateY(angle),
                    child: RepaintBoundary(
                      key: _cardKey,
                      child: Container(
                        width: 266,
                        height: 396,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.42),
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x73000000),
                            blurRadius: 60,
                            offset: Offset(0, 26),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (!showBack)
                            _FrontFace(character: c, mood: widget.mood)
                          else
                            Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()..rotateY(math.pi),
                              child: _BackFace(character: c),
                            ),
                          IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: SweepGradient(
                                  startAngle: angle,
                                  colors: const [
                                    Color(0x3D8FD2FF),
                                    Color(0x2EF472B6),
                                    Color(0x28FBBF24),
                                    Color(0x3034D399),
                                    Color(0x3D8FD2FF),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 16),
          child: Text(
            '左右拖动 360° 旋转检视 · 轻点卡片翻面',
            textAlign: TextAlign.center,
            style: TextStyle(color: AtelierStyle.faint, fontSize: 11.5),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: _savingImage ? null : _saveImage,
                child: Container(
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: AtelierStyle.ctaBlue,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x576DC0FF),
                        blurRadius: 22,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Text(
                    _savingImage ? '保存中…' : '保存图片',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AtelierStyle.obsidian,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: _shareCard,
                child: Container(
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                  ),
                  child: const Text(
                    '分享 IP 卡',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FrontFace extends StatelessWidget {
  const _FrontFace({required this.character, required this.mood});
  final CharacterDetail character;
  final String mood;

  @override
  Widget build(BuildContext context) {
    final arch = atelierArchetypeFor(character.personaArchetype);
    return Stack(
      fit: StackFit.expand,
      children: [
        AtelierPortrait.of(character, mood),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0xD9000000), Color(0x66000000), Colors.transparent],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI VLOG IP ARCHIVE',
                  style: TextStyle(
                    color: AtelierStyle.sky,
                    fontSize: 10.5,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      character.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Day ${character.currentDayIndex}',
                      style: const TextStyle(
                        color: AtelierStyle.sky,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${arch.name} · ${character.city}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BackFace extends StatelessWidget {
  const _BackFace({required this.character});
  final CharacterDetail character;

  @override
  Widget build(BuildContext context) {
    final cp = character.catchphrases;
    final voice = atelierVoiceFor(character.voiceId);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B2029), Color(0xFF0E1015)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SOUL SPECTRUM',
                style: TextStyle(
                  color: AtelierStyle.sky,
                  fontSize: 11,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${character.name} · 人格与声线参数',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SoulRadarChart(
            axes: character.personalityAxes,
            size: 140,
            dark: true,
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (final c in cp.take(3))
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '「$c」',
                    style: const TextStyle(color: AtelierStyle.sky, fontSize: 11),
                  ),
                ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('主理音色', style: TextStyle(color: AtelierStyle.faint, fontSize: 11.5)),
                    Text(
                      '${voice.id} · ${voice.desc}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('语速 / 音高', style: TextStyle(color: AtelierStyle.faint, fontSize: 11.5)),
                    Text(
                      '${character.voiceParams.speed.toStringAsFixed(2)}x / ${character.voiceParams.pitchSemitones >= 0 ? '+' : ''}${character.voiceParams.pitchSemitones.toStringAsFixed(1)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
