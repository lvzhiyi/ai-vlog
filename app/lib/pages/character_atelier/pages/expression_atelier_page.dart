import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';

/// B2 · 情感定妆照工坊 — 1:1 port of `buildB2ExprHtml`.
class ExpressionAtelierPage extends StatefulWidget {
  const ExpressionAtelierPage({super.key, required this.vm});
  final CharacterStudioController vm;

  @override
  State<ExpressionAtelierPage> createState() => _ExpressionAtelierPageState();
}

class _ExpressionAtelierPageState extends State<ExpressionAtelierPage> {
  final Map<String, bool> _generating = {};
  final Map<String, int> _progress = {};
  String? _batchStatus;
  bool _batchRunning = false;
  int _dirty = 0;

  bool get _anyBusy => _batchRunning || _generating.values.any((v) => v);

  Future<void> _regenOne(String key) async {
    if (_generating[key] == true) return;
    final c = widget.vm.activeCharacter;
    if (c == null) return;
    AppHaptics.l1();
    setState(() {
      _generating[key] = true;
      _progress[key] = 8;
    });
    try {
      var job = await widget.vm.startExpressionsGeneration(
        characterId: c.id,
        emotions: [key],
      );
      while (!job.isTerminal && mounted) {
        setState(() => _progress[key] = job.progress.clamp(8, 96));
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (!mounted) return;
        job = await widget.vm.pollAssetJob(job.id, characterId: c.id);
      }
      if (!mounted) return;
      if (job.status == 'completed') {
        setState(() => _progress[key] = 100);
        await widget.vm.refreshActiveCharacter(characterId: c.id);
        if (!mounted) return;
        setState(() => _dirty++);
        AppHaptics.l1();
      } else {
        showMistToast(context, job.errorMessage ?? '重抽失败，请重试');
      }
    } catch (e) {
      if (mounted) showMistToast(context, '生成异常：$e');
    } finally {
      if (mounted) {
        setState(() => _generating[key] = false);
      }
    }
  }

  Future<void> _regenAll() async {
    if (_anyBusy) return;
    AppHaptics.l2();
    setState(() {
      _batchRunning = true;
      _batchStatus = '排队中…';
    });
    try {
      for (var i = 0; i < atelierMoods.length; i++) {
        if (!mounted) return;
        setState(() => _batchStatus = '生成 ${i + 1}/4…');
        await _regenOne(atelierMoods[i].key);
      }
      if (!mounted) return;
      AppHaptics.l3();
      setState(() => _batchStatus = '✓ 4/4 生成完成');
      showMistToast(context, '4 张情感定妆照已全部更新');
    } finally {
      if (mounted) setState(() => _batchRunning = false);
    }
  }

  void _openLightbox(CharacterDetail c, AtelierMood mood) {
    AppHaptics.l1();
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '关闭预览',
      barrierColor: const Color(0xEA0D0F13),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, _) => _ExprLightbox(character: c, mood: mood),
    );
  }

  Future<bool> _save() async {
    if (!mounted) return false;
    final c = widget.vm.activeCharacter;
    if (c != null) {
      widget.vm.recordAdjustment(c.id, '更新了情感定妆照（${c.expressionSheets.length}/4）');
    }
    showMistToast(context, '已保存并同步至连续性记忆');
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CharacterStudioController, CharacterStudioState>(
      bloc: widget.vm,
      builder: (context, _) {
        final c = widget.vm.activeCharacter;
        final readyCount = c == null ? 0 : c.expressionSheets.length.clamp(0, 4);
        final statusLabel = _batchStatus ??
            (readyCount >= 4 ? '4 张情感定妆照已就绪' : '已生成 $readyCount/4 张情感定妆照');

        return AtelierDetailScaffold(
          title: '情感定妆照工坊',
          dirtyCount: _dirty,
          onSave: _save,
          children: [
            // Batch header row
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AtelierStyle.ice,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      statusLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AtelierStyle.azure,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _anyBusy ? null : _regenAll,
                    child: Opacity(
                      opacity: _anyBusy ? 0.55 : 1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: AtelierStyle.ink,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '全部重新生成',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // 3D Flip Coverflow (break out of 20px page horizontal padding)
            Transform.translate(
              offset: const Offset(-20, 0),
              child: SizedBox(
                width: MediaQuery.sizeOf(context).width,
                height: 386,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(56, 10, 56, 16),
                  itemCount: atelierMoods.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 16),
                  itemBuilder: (_, i) {
                    final m = atelierMoods[i];
                    final isGen = _generating[m.key] == true;
                    final pct = _progress[m.key] ?? 0;
                    return _FlipExprCard(
                      mood: m,
                      character: c,
                      isGenerating: isGen,
                      progress: pct,
                      onTapZoom: c == null ? null : () => _openLightbox(c, m),
                      onTapRegen: () => _regenOne(m.key),
                    );
                  },
                ),
              ),
            ),
            // Footer tip card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AtelierStyle.softCard(),
              child: const Text(
                '轻点卡片可全屏倾斜预览；对应情绪定妆照会自动绑定为分镜自拍的参考生图锚点。',
                style: TextStyle(
                  fontSize: 12,
                  color: AtelierStyle.muted,
                  height: 1.55,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FlipExprCard extends StatelessWidget {
  const _FlipExprCard({
    required this.mood,
    required this.character,
    required this.isGenerating,
    required this.progress,
    required this.onTapZoom,
    required this.onTapRegen,
  });

  final AtelierMood mood;
  final CharacterDetail? character;
  final bool isGenerating;
  final int progress;
  final VoidCallback? onTapZoom;
  final VoidCallback onTapRegen;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: isGenerating ? math.pi : 0),
      duration: reduce ? Duration.zero : const Duration(milliseconds: 560),
      curve: const Cubic(0.22, 1.12, 0.36, 1),
      builder: (_, angle, _) {
        final showBack = angle >= math.pi / 2;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0011)
            ..rotateY(angle),
          child: SizedBox(
            width: 220,
            height: 360,
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: _buildBack(),
                  )
                : _buildFront(),
          ),
        );
      },
    );
  }

  Widget _buildFront() {
    final c = character;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x240F1C2E),
            blurRadius: 34,
            offset: Offset(0, 16),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: onTapZoom,
            child: c != null
                ? AtelierPortrait.of(c, mood.key)
                : ColoredBox(color: AtelierStyle.box),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.78),
                    Colors.black.withValues(alpha: 0.32),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AtelierMarkLabel(
                          mood.mark,
                          mood.label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          mood.sampleTag,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: onTapRegen,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '重抽',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AtelierStyle.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBack() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 2),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF161A22), Color(0xFF0D0F13)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x240F1C2E),
            blurRadius: 34,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: CircularProgressIndicator(
                    value: (progress / 100).clamp(0.05, 1.0),
                    strokeWidth: 5,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    valueColor: const AlwaysStoppedAnimation(AtelierStyle.sky),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Text(
                  '$progress%',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AtelierStyle.sky,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '重绘「${mood.label}」…',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: 128,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExprLightbox extends StatefulWidget {
  const _ExprLightbox({required this.character, required this.mood});
  final CharacterDetail character;
  final AtelierMood mood;

  @override
  State<_ExprLightbox> createState() => _ExprLightboxState();
}

class _ExprLightboxState extends State<_ExprLightbox> {
  double _rx = 0;
  double _ry = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      onPanUpdate: (d) {
        setState(() {
          _ry = (_ry + d.delta.dx * 0.08).clamp(-10.0, 10.0);
          _rx = (_rx - d.delta.dy * 0.08).clamp(-10.0, 10.0);
        });
      },
      onPanEnd: (_) => setState(() {
        _rx = 0;
        _ry = 0;
      }),
      child: Material(
        color: Colors.transparent,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0011)
                  ..rotateX(_rx * math.pi / 180)
                  ..rotateY(_ry * math.pi / 180),
                child: Container(
                  width: 260,
                  height: 440,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.8),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 42,
                        offset: Offset(0, 18),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: AtelierPortrait.of(widget.character, widget.mood.key),
                ),
              ),
              const SizedBox(height: 16),
              AtelierMarkLabel(
                widget.mood.mark,
                '${widget.mood.label} · ${widget.character.name}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '拖动倾斜检视 · 轻点任意处关闭',
                style: TextStyle(fontSize: 11.5, color: AtelierStyle.faint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
