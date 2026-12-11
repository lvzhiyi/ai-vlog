import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/media/voice_preview_player.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/widgets/business/asset_library_picker.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';

/// B3 · 声线实时调音台 (Obsidian Dark) — 1:1 port of `buildB3VoiceHtml`.
class VoiceStudioPage extends StatefulWidget {
  const VoiceStudioPage({super.key, required this.vm, this.initialMood = 'neutral', this.focusRef = false});
  final CharacterStudioController vm;
  final String initialMood;
  final bool focusRef;

  @override
  State<VoiceStudioPage> createState() => _VoiceStudioPageState();
}

class _Fader {
  const _Fader(this.key, this.label, this.min, this.max, this.step);
  final String key;
  final String label;
  final double min;
  final double max;
  final double step;
}

const _faders = [
  _Fader('speed', '语速', 0.75, 1.35, 0.05),
  _Fader('pitch', '音高', -4, 4, 0.5),
  _Fader('intensity', '表现力', 0, 1, 0.05),
  _Fader('breathiness', '气声', 0, 1, 0.05),
  _Fader('reverb', '混响', 0, 0.8, 0.05),
];

class _VoiceOption {
  const _VoiceOption(this.id, this.desc, this.recommended);
  final String id;
  final String desc;
  final bool recommended;
}

class _VoiceStudioPageState extends State<VoiceStudioPage> with SingleTickerProviderStateMixin {
  final VoicePreviewPlayer _player = VoicePreviewPlayer();
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  final _refKey = GlobalKey();

  late String _voiceId;
  late Map<String, double> _vals;
  late bool _refBound;
  VoiceCatalog? _catalog;
  int _dirty = 0;
  bool _uploadingRef = false;
  String _status = '轻点声线球试听当前调音';

  @override
  void initState() {
    super.initState();
    final c = widget.vm.activeCharacter;
    final p = c?.voiceParams ?? const VoiceParams();
    _voiceId = c?.voiceId ?? 'Vivian';
    _vals = {
      'speed': p.speed.clamp(0.75, 1.35),
      'pitch': p.pitchSemitones.clamp(-4.0, 4.0),
      'intensity': p.emotionIntensity.clamp(0.0, 1.0),
      'breathiness': p.breathiness.clamp(0.0, 1.0),
      'reverb': p.roomReverb.clamp(0.0, 0.8),
    };
    _refBound = c != null && c.voiceRefAudioUri.trim().isNotEmpty;
    _loadCatalog();
    if (widget.focusRef) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _refKey.currentContext;
        if (ctx != null) Scrollable.ensureVisible(ctx, alignment: 0.5, duration: const Duration(milliseconds: 420));
      });
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    try {
      final cat = await widget.vm.repository.listVoices(archetype: widget.vm.activeCharacter?.personaArchetype);
      if (mounted) setState(() => _catalog = cat);
    } catch (_) {}
  }

  String get _archetype => widget.vm.activeCharacter?.personaArchetype ?? 'relaxed_sarcastic';

  List<_VoiceOption> get _options {
    final remote = _catalog?.voices ?? const <VoiceCatalogItem>[];
    if (remote.isNotEmpty) {
      return [
        for (final v in remote)
          _VoiceOption(
            v.voiceId,
            _shortDesc(v),
            v.recommended || atelierVoiceFor(v.voiceId).rec.contains(_archetype),
          ),
      ];
    }
    return [for (final v in atelierVoices) _VoiceOption(v.id, v.desc, v.rec.contains(_archetype))];
  }

  String _shortDesc(VoiceCatalogItem v) {
    final preset = atelierVoices.where((p) => p.id == v.voiceId);
    if (preset.isNotEmpty) return preset.first.desc;
    final parts = v.name.split('·');
    if (parts.length > 1) return parts.last.trim();
    return v.styleTags.isNotEmpty ? v.styleTags.first : v.description;
  }

  VoiceParams get _params {
    final base = widget.vm.activeCharacter?.voiceParams ?? const VoiceParams();
    return base.copyWith(
      speed: _vals['speed'],
      pitchSemitones: _vals['pitch'],
      emotionIntensity: _vals['intensity'],
      breathiness: _vals['breathiness'],
      roomReverb: _vals['reverb'],
    );
  }

  String _fmt(String key, double v) => switch (key) {
        'speed' => '${v.toStringAsFixed(2)}x',
        'pitch' => '${v >= 0 ? '+' : ''}${v.toStringAsFixed(1)}',
        _ => '${(v * 100).round()}%',
      };

  void _pulseOrb(int ms) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _pulse.duration = Duration(milliseconds: ms);
    _pulse.forward(from: 0);
  }

  Future<void> _audition(String mood, {int pulseMs = 1600}) async {
    _pulseOrb(pulseMs);
    final c = widget.vm.activeCharacter;
    final m = atelierMoods.firstWhere((e) => e.key == mood, orElse: () => atelierMoods.first);
    setState(() => _status = '正在试听 $_voiceId ·「${m.label}」');
    try {
      final phrase = (c != null && c.catchphrases.isNotEmpty) ? c.catchphrases.first : '讲真';
      final res = await widget.vm.repository.previewVoice(
        voiceId: _voiceId,
        text: '$phrase，我是${c?.name ?? '主理人'}，今天在${c?.city ?? '上海'}跟你唠两句。',
        emotion: mood,
        params: _params,
        characterId: c?.id,
      );
      await _player.playUrl(res.audioUrl, speed: _vals['speed']!);
    } catch (_) {
      // Prototype keeps the orb feedback even when synthesis is unavailable.
    } finally {
      if (mounted) setState(() => _status = '轻点声线球试听当前调音');
    }
  }

  Future<void> _record() async {
    if (_uploadingRef) return;
    AppHaptics.l2();
    setState(() => _uploadingRef = true);
    try {
      final sample = await pickVoiceVideoSampleBytes();
      if (sample == null || !mounted) return;
      final updated = await widget.vm.uploadVoiceRef(sample.$1, sample.$2);
      if (!mounted) return;
      if (updated != null) {
        final was = _refBound;
        setState(() {
          _refBound = true;
          _dirty++;
        });
        AppHaptics.l3();
        showMistToast(context, was ? '声纹参考已更新' : '完整度 +8% · 已绑定 24kHz 声纹');
      } else {
        showMistToast(context, '声纹样本上传失败');
      }
    } catch (_) {
      if (mounted) showMistToast(context, '未能读取录制样本');
    } finally {
      if (mounted) setState(() => _uploadingRef = false);
    }
  }

  Future<bool> _save() async {
    final c = widget.vm.activeCharacter;
    if (c == null) return false;
    final updated = await widget.vm.updateProfile(
      CharacterProfilePatch(
        voiceId: _voiceId,
        voiceProvider: _catalog?.provider ?? c.voiceProvider,
        voiceParams: _params,
      ),
      summary: '声线切换为 $_voiceId · 语速 ${_vals['speed']!.toStringAsFixed(2)}x',
    );
    if (!mounted) return false;
    if (updated == null) {
      showMistToast(context, widget.vm.errorMessage ?? '保存失败');
      return false;
    }
    showMistToast(context, '已保存并同步至连续性记忆');
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final opts = _options;
    return AtelierDetailScaffold(
      title: '声线实时调音台',
      dark: true,
      glassHeader: true,
      dirtyCount: _dirty,
      onSave: _save,
      children: [
        // Orb stage
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(child: _orb()),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            _status,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, color: AtelierStyle.sky),
          ),
        ),
        // Cloud preset pills
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '云端预设音色（${opts.length} 款）',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AtelierStyle.faint),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    for (final v in opts) ...[
                      _voicePill(v),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        // Liquid-glass 5 faders
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '液态玻璃五维推子（上下拖动调节）',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFD1D5DB)),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final f in _faders) Expanded(child: _fader(f)),
                ],
              ),
            ],
          ),
        ),
        // Mood audition row
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              for (var i = 0; i < atelierMoods.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _moodPill(atelierMoods[i])),
              ],
            ],
          ),
        ),
        // 10s zero-shot ref
        Container(
          key: _refKey,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '10s 零样本声纹参考',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _refBound ? '✓ 已绑定 · 24kHz 单声道参考' : '未录制 · 绑定后完整度 +8%',
                      style: TextStyle(fontSize: 11.5, color: _refBound ? AtelierStyle.mint : AtelierStyle.faint),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Semantics(
                button: true,
                label: _refBound ? '重录声纹' : '录制声纹',
                child: GestureDetector(
                  onTap: _record,
                  child: Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AtelierStyle.sky, shape: BoxShape.circle),
                    child: _uploadingRef
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AtelierStyle.obsidian),
                          )
                        : Text(
                            _refBound ? '重录' : '录音',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AtelierStyle.obsidian),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _orb() {
    return Semantics(
      button: true,
      label: '播放声线试听',
      child: GestureDetector(
        onTap: () {
          AppHaptics.l2();
          _audition(widget.initialMood);
        },
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (_, _) {
            final active = _pulse.isAnimating;
            final ms = _pulse.value * (_pulse.duration?.inMilliseconds ?? 1600);
            final amp = active ? 0.5 + 0.5 * math.sin(ms * 0.018) : 0.0;
            Widget ring(double inset, double scale, double opacity) => Positioned.fill(
                  left: -inset,
                  top: -inset,
                  right: -inset,
                  bottom: -inset,
                  child: Transform.scale(
                    scale: scale,
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0x578FD2FF)),
                        ),
                      ),
                    ),
                  ),
                );
            return SizedBox(
              width: 184,
              height: 184,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  ring(0, active ? 0.95 + amp * 0.16 : 0.92, active ? 0.45 + amp * 0.45 : 0.4),
                  ring(10, active ? 1.0 + amp * 0.24 : 0.92, active ? 0.3 + amp * 0.35 : 0.4),
                  ring(20, active ? 1.04 + amp * 0.32 : 0.92, active ? 0.18 + amp * 0.25 : 0.4),
                  Transform.scale(
                    scale: 1 + amp * 0.06,
                    child: Container(
                      width: 126,
                      height: 126,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: Alignment(-0.36, -0.44),
                          radius: 0.95,
                          colors: [Color(0xFFE4F5FF), Color(0xFF8FD2FF), Color(0xFF2B8FFF), Color(0xFF0E2240)],
                          stops: [0, 0.32, 0.68, 1],
                        ),
                        boxShadow: [BoxShadow(color: Color(0x6B6EC0FF), blurRadius: 42)],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // inset 0 2px 6px rgba(255,255,255,.72)
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.6), width: 1.5)),
                              ),
                            ),
                          ),
                          const Icon(Icons.play_arrow_rounded, size: 34, color: AtelierStyle.obsidian),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _voicePill(_VoiceOption v) {
    final sel = v.id == _voiceId;
    return GestureDetector(
      onTap: () {
        if (sel) return;
        AppHaptics.l1();
        setState(() {
          _voiceId = v.id;
          _dirty++;
        });
        _audition(widget.initialMood);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? AtelierStyle.sky : Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? Colors.white : Colors.white.withValues(alpha: 0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  v.id,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: sel ? AtelierStyle.obsidian : Colors.white,
                  ),
                ),
                if (v.recommended) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: sel ? AtelierStyle.obsidian : AtelierStyle.sky.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      '推荐',
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AtelierStyle.sky),
                    ),
                  ),
                ],
              ],
            ),
            Text(
              v.desc,
              style: TextStyle(
                fontSize: 10.5,
                color: sel ? AtelierStyle.obsidian.withValues(alpha: 0.8) : AtelierStyle.faint,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fader(_Fader f) {
    final val = _vals[f.key]!;
    final pct = ((val - f.min) / (f.max - f.min)).clamp(0.0, 1.0);
    return Column(
      children: [
        Text(
          _fmt(f.key, val),
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: AtelierStyle.sky,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 6),
        _FaderTrack(
          label: f.label,
          ratio: pct,
          onRatio: (ratio, bucketChanged) {
            var raw = f.min + ratio * (f.max - f.min);
            raw = (raw / f.step).round() * f.step;
            raw = double.parse(raw.clamp(f.min, f.max).toStringAsFixed(2));
            if (bucketChanged) AppHaptics.l1();
            setState(() {
              _vals[f.key] = raw;
              _dirty++;
            });
            if (f.key == 'speed') _player.setSpeedRealtime(raw);
          },
        ),
        const SizedBox(height: 6),
        Text(f.label, style: const TextStyle(fontSize: 10.5, color: AtelierStyle.faint)),
      ],
    );
  }

  Widget _moodPill(AtelierMood m) {
    return GestureDetector(
      onTap: () {
        AppHaptics.l1();
        _audition(m.key, pulseMs: 1400);
      },
      child: Container(
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        ),
        child: AtelierMarkLabel(
          m.mark,
          m.short,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.white),
        ),
      ),
    );
  }
}

/// `.fader-track`: 44×132 frosted vertical track, bottom gradient fill, 5 ticks.
class _FaderTrack extends StatefulWidget {
  const _FaderTrack({required this.label, required this.ratio, required this.onRatio});
  final String label;
  final double ratio;
  final void Function(double ratio, bool bucketChanged) onRatio;

  @override
  State<_FaderTrack> createState() => _FaderTrackState();
}

class _FaderTrackState extends State<_FaderTrack> {
  static const _h = 132.0;
  int _bucket = -1;

  void _update(double dy) {
    final ratio = (1 - dy / _h).clamp(0.0, 1.0);
    final b = (ratio * 8).floor();
    final changed = b != _bucket;
    _bucket = b;
    widget.onRatio(ratio, changed);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      slider: true,
      label: widget.label,
      value: '${(widget.ratio * 100).round()}%',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (d) => _update(d.localPosition.dy),
        onVerticalDragUpdate: (d) => _update(d.localPosition.dy),
        onTapDown: (d) => _update(d.localPosition.dy),
        child: Container(
          width: 44,
          height: _h,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: (_h - 2) * widget.ratio,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xD98FD2FF), Color(0x732B8FFF)],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                top: 10,
                bottom: 10,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    5,
                    (_) => Container(width: 12, height: 1, color: Colors.white.withValues(alpha: 0.24)),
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
