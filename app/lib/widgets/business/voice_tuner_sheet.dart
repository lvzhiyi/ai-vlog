import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/media/voice_preview_player.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/widgets/business/asset_library_picker.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';
import 'package:ai_vlog_app/widgets/common/tactile_button.dart';

Future<void> showVoiceTunerSheet(
  BuildContext context, {
  required CharacterStudioController vm,
}) => showMorphingSheet<void>(
  context,
  title: '角色声线工坊 & 实时调音台',
  builder: (_, _) => _VoiceTunerBody(vm: vm),
);

class _VoiceTunerBody extends StatefulWidget {
  const _VoiceTunerBody({required this.vm});
  final CharacterStudioController vm;

  @override
  State<_VoiceTunerBody> createState() => _VoiceTunerBodyState();
}

class _VoiceTunerBodyState extends State<_VoiceTunerBody> {
  final VoicePreviewPlayer _player = VoicePreviewPlayer();
  late final TextEditingController _textController;

  VoiceCatalog? _catalog;
  bool _loadingCatalog = true;
  bool _synthesizing = false;
  bool _saving = false;
  bool _uploadingRef = false;
  Timer? _debounce;

  late String _voiceId;
  late VoiceParams _params;
  String _emotion = 'neutral';
  VoicePreviewResult? _lastPreview;

  @override
  void initState() {
    super.initState();
    final c = widget.vm.activeCharacter;
    _voiceId = c?.voiceId ?? 'Vivian';
    _params = c?.voiceParams ?? const VoiceParams();
    final phrase = (c != null && c.catchphrases.isNotEmpty)
        ? c.catchphrases.first
        : '怎么说呢';
    _textController = TextEditingController(
      text: '$phrase，我是${c?.name ?? '主理人'}，今天在${c?.city ?? '上海'}对着镜头跟你唠两句。',
    );
    _loadCatalog();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _textController.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    final c = widget.vm.activeCharacter;
    try {
      final catalog = await widget.vm.repository.listVoices(
        archetype: c?.personaArchetype,
      );
      if (mounted) {
        setState(() {
          _catalog = catalog;
          _loadingCatalog = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingCatalog = false);
    }
  }

  void _scheduleSynthesis() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _playPreview);
  }

  Future<void> _playPreview() async {
    if (_synthesizing) return;
    setState(() => _synthesizing = true);
    try {
      final res = await widget.vm.repository.previewVoice(
        voiceId: _voiceId,
        text: _textController.text.trim(),
        emotion: _emotion,
        params: _params,
        characterId: widget.vm.activeCharacter?.id,
      );
      if (!mounted) return;
      setState(() => _lastPreview = res);
      await _player.playUrl(res.audioUrl, speed: _params.speed);
    } catch (e) {
      if (mounted) showMistToast(context, '试听合成失败：$e');
    } finally {
      if (mounted) setState(() => _synthesizing = false);
    }
  }

  Future<void> _uploadVoiceRef() async {
    if (_uploadingRef) return;
    setState(() => _uploadingRef = true);
    try {
      final sample = await pickVoiceVideoSampleBytes();
      if (sample == null || !mounted) return;
      final updated = await widget.vm.uploadVoiceRef(sample.$1, sample.$2);
      if (!mounted) return;
      if (updated != null) {
        setState(() => _params = updated.voiceParams);
        AppHaptics.l3();
        showMistToast(context, '已提取 24kHz 声纹参考样本并激活克隆通道');
      } else {
        showMistToast(context, '声纹样本上传失败');
      }
    } catch (_) {
      if (mounted) showMistToast(context, '未能读取录制样本');
    } finally {
      if (mounted) setState(() => _uploadingRef = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final c = widget.vm.activeCharacter;
    if (c == null) return;
    setState(() => _saving = true);
    try {
      final updated = await widget.vm.updateProfile(
        CharacterProfilePatch(
          voiceId: _voiceId,
          voiceProvider: _catalog?.provider ?? c.voiceProvider,
          voiceParams: _params,
        ),
      );
      if (!mounted) return;
      if (updated != null) {
        AppHaptics.l3();
        showMistToast(context, '已保存「$_voiceId」声线与调音参数');
        Navigator.pop(context);
      } else {
        showMistToast(context, widget.vm.errorMessage ?? '保存失败');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.vm.activeCharacter;
    final maxH = MediaQuery.sizeOf(context).height * 0.78;
    final providerLabel = switch (_catalog?.provider ?? 'mock') {
      'volcengine' => '火山引擎 · 豆包大模型 TTS',
      'fish_audio' => 'Fish Audio 云端声线',
      'openai_compat' => 'OpenAI 兼容云端 TTS',
      'gemini' => 'Gemini 高表现力 TTS',
      _ => '离线模拟调音（可配置云端 Key）',
    };

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTokens.ice,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.audioLines,
                        size: 13,
                        color: AppTokens.azure,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        providerLabel,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTokens.azure,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (c != null && c.hasVoiceCloneRef)
                  const Text(
                    '已绑定克隆声纹',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xff256c47),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loadingCatalog)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else if (_catalog != null) ...[
              const Text(
                '选择基础音色（按性格自动推荐）',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTokens.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 86,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _catalog!.voices.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final v = _catalog!.voices[index];
                    final selected = v.voiceId == _voiceId;
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        AppHaptics.l1();
                        setState(() {
                          _voiceId = v.voiceId;
                          _params = v.defaultParams.copyWith(
                            cloneReady: _params.cloneReady,
                          );
                        });
                        _playPreview();
                      },
                      child: Container(
                        width: 158,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: selected ? AppTokens.ice : AppTokens.box,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? AppTokens.azure
                                : const Color(0xffe5e7eb),
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    v.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: selected
                                          ? AppTokens.azure
                                          : AppTokens.ink,
                                    ),
                                  ),
                                ),
                                if (v.recommended)
                                  const Icon(
                                    LucideIcons.sparkles,
                                    size: 12,
                                    color: AppTokens.azure,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              v.styleTags.take(2).join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTokens.muted,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              v.ageRange,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppTokens.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _textController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: '试音台词（拖动下方滑块可实时重听）',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (key, label) in const [
                  ('neutral', '日常松弛'),
                  ('happy', '开心笑意'),
                  ('annoyed', '无奈吐槽'),
                  ('sad', '疲惫委屈'),
                  ('warm', '深夜治愈'),
                ])
                  ChoiceChip(
                    label: Text(label, style: const TextStyle(fontSize: 12)),
                    selected: _emotion == key,
                    onSelected: (_) {
                      AppHaptics.l1();
                      setState(() => _emotion = key);
                      _playPreview();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            _SliderRow(
              label: '语速',
              valueText: '${_params.speed.toStringAsFixed(2)}x',
              value: _params.speed,
              min: 0.75,
              max: 1.35,
              onChanged: (v) {
                setState(() => _params = _params.copyWith(speed: v));
                _player.setSpeedRealtime(v);
              },
              onChangeEnd: (_) => _scheduleSynthesis(),
            ),
            _SliderRow(
              label: '音高明亮度',
              valueText:
                  '${_params.pitchSemitones >= 0 ? '+' : ''}${_params.pitchSemitones.toStringAsFixed(1)} st',
              value: _params.pitchSemitones,
              min: -4.0,
              max: 4.0,
              onChanged: (v) =>
                  setState(() => _params = _params.copyWith(pitchSemitones: v)),
              onChangeEnd: (_) => _scheduleSynthesis(),
            ),
            _SliderRow(
              label: '情绪表现力',
              valueText: '${(_params.emotionIntensity * 100).round()}%',
              value: _params.emotionIntensity,
              min: 0.0,
              max: 1.0,
              onChanged: (v) => setState(
                () => _params = _params.copyWith(emotionIntensity: v),
              ),
              onChangeEnd: (_) => _scheduleSynthesis(),
            ),
            _SliderRow(
              label: '房间收音质感',
              valueText: '${(_params.roomReverb * 100).round()}%',
              value: _params.roomReverb,
              min: 0.0,
              max: 0.8,
              onChanged: (v) =>
                  setState(() => _params = _params.copyWith(roomReverb: v)),
              onChangeEnd: (_) => _scheduleSynthesis(),
            ),
            if (_lastPreview != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '试听已生成（${_lastPreview!.durationSec}s · ${_lastPreview!.providerUsed}'
                  '${_lastPreview!.fallbackUsed ? ' 降级试音' : ''}）',
                  style: const TextStyle(fontSize: 11.5, color: AppTokens.azure),
                ),
              ),
            ValueListenableBuilder<String?>(
              valueListenable: _player.error,
              builder: (_, err, _) => err == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        err,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTokens.muted,
                        ),
                      ),
                    ),
            ),
            Row(
              children: [
                Expanded(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _player.isPlaying,
                    builder: (_, playing, _) => OutlinedButton.icon(
                      onPressed: _synthesizing
                          ? null
                          : playing
                          ? _player.stop
                          : _playPreview,
                      icon: Icon(
                        playing ? LucideIcons.square : LucideIcons.play,
                        size: 15,
                      ),
                      label: Text(
                        _synthesizing
                            ? '合成中…'
                            : playing
                            ? '停止试听'
                            : '立即试听',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _uploadingRef ? null : _uploadVoiceRef,
                  icon: const Icon(LucideIcons.mic, size: 15),
                  label: Text(_uploadingRef ? '提取中…' : '录制克隆声纹'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TactileButton(
              label: _saving ? '保存中…' : '应用并保存声线设定',
              icon: LucideIcons.check,
              dark: true,
              onTap: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.onChangeEnd,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          Text(
            valueText,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppTokens.azure,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 3,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        ),
        child: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          activeColor: AppTokens.azure,
          inactiveColor: AppTokens.ice,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
      ),
    ],
  );
}
