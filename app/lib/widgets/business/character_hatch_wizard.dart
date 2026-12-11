import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/media/voice_preview_player.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/widgets/business/asset_library_picker.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';
import 'package:ai_vlog_app/widgets/common/tactile_button.dart';

const _fallbackArchetypes = <PersonaArchetype>[
  PersonaArchetype(
    id: 'relaxed_sarcastic',
    name: '松弛吐槽系',
    tagline: '嘴硬心软，吐槽精准，下班后只想摊着唠嗑',
    defaultAxes: PersonalityAxes(
      extroversion: 48,
      warmth: 68,
      chill: 84,
      humor: 78,
    ),
    personalityTraits: ['嘴硬心软很会自我开解', '对生活小物件有执念', '吐槽精准但底色温柔'],
    catchphrases: ['怎么说呢', '讲真', '算了先这样吧'],
    toneStyle: '刚下班对着手机前置镜头随便唠嗑的松弛感',
    worldviewTags: ['把下班后的两小时留给自己'],
    recommendedVoiceIds: ['Vivian', 'Jie'],
  ),
  PersonaArchetype(
    id: 'sunny_chatter',
    name: '元气碎碎念',
    tagline: '分享欲满满，一点小事也能聊得眉飞色舞',
    defaultAxes: PersonalityAxes(
      extroversion: 86,
      warmth: 85,
      chill: 62,
      humor: 74,
    ),
    personalityTraits: ['高能量日常分享欲', '遇到好吃好玩立刻想安利'],
    catchphrases: ['不是我说', '绝了真的', '等下你看'],
    toneStyle: '语速轻快上扬，带着笑意和即兴感叹',
    worldviewTags: ['每天至少收集一件小开心'],
    recommendedVoiceIds: ['Lin', 'Kai'],
  ),
  PersonaArchetype(
    id: 'cool_deadpan',
    name: '冷面毒舌派',
    tagline: '表面冷静克制，一句话能戳中笑点',
    defaultAxes: PersonalityAxes(
      extroversion: 28,
      warmth: 40,
      chill: 88,
      humor: 82,
    ),
    personalityTraits: ['观察力极强言简意赅', '冷幽默反差萌'],
    catchphrases: ['行吧', '懂的都懂', '也不算意外'],
    toneStyle: '语调平缓克制，认真叙述后突然补一句冷笑话',
    worldviewTags: ['远离无效社交消耗'],
    recommendedVoiceIds: ['Su', 'Chen'],
  ),
  PersonaArchetype(
    id: 'gentle_healer',
    name: '温柔治愈系',
    tagline: '像深夜电台一样温和包容',
    defaultAxes: PersonalityAxes(
      extroversion: 44,
      warmth: 92,
      chill: 76,
      humor: 45,
    ),
    personalityTraits: ['细腻敏感共情力强', '说话慢条斯理让人安心'],
    catchphrases: ['慢慢来嘛', '其实挺好的', '辛苦啦'],
    toneStyle: '声音柔和靠近麦克风，带着温暖呼吸感',
    worldviewTags: ['把日常过成小小的仪式感'],
    recommendedVoiceIds: ['Nuan', 'Vivian'],
  ),
];

class CharacterHatchWizard extends StatefulWidget {
  const CharacterHatchWizard({
    super.key,
    required this.vm,
    required this.onCreated,
  });

  final CharacterStudioController vm;
  final VoidCallback onCreated;

  @override
  State<CharacterHatchWizard> createState() => _CharacterHatchWizardState();
}

class _CharacterHatchWizardState extends State<CharacterHatchWizard> {
  final VoicePreviewPlayer _player = VoicePreviewPlayer();
  int _step = 0;

  // Step 1: 灵魂人格
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _cityCtrl = TextEditingController(text: '上海');
  final TextEditingController _jobCtrl = TextEditingController(text: '自由插画师');
  final TextEditingController _inspirationCtrl = TextEditingController();
  final TextEditingController _bioCtrl = TextEditingController();
  final TextEditingController _phrasesCtrl = TextEditingController(
    text: '怎么说呢，讲真，算了先这样吧',
  );
  String _gender = 'female';
  List<PersonaArchetype> _archetypes = _fallbackArchetypes;
  String _archetypeId = 'relaxed_sarcastic';
  PersonalityAxes _axes = const PersonalityAxes();
  List<String> _traits = const ['嘴硬心软很会自我开解', '吐槽精准但底色温柔'];
  String _toneStyle = '刚下班对着手机前置镜头随便唠嗑的松弛感';
  List<String> _worldviewTags = const ['把下班后的两小时留给自己'];
  bool _suggesting = false;

  // Step 2: 形象与四情感照
  MediaLibraryItem? _selectedRef;
  Uint8List? _localAvatarBytes;
  String? _localAvatarMime;
  final TextEditingController _appearanceCtrl = TextEditingController(
    text: '25岁东亚年轻人，自然日常素颜感，微微凌乱的碎发，松弛居家气质',
  );
  bool _autoGenerateExpressions = true;

  // Step 3: 声线与实时调音台
  VoiceCatalog? _voiceCatalog;
  String _voiceId = 'Vivian';
  VoiceParams _voiceParams = const VoiceParams();
  final TextEditingController _auditionCtrl = TextEditingController(
    text: '怎么说呢，我是新来的主理人，以后每天对着镜头跟你随便唠两句。',
  );
  String _auditionEmotion = 'neutral';
  bool _synthesizing = false;

  // Step 4: 生活世界
  final TextEditingController _petCtrl = TextEditingController();
  bool _syncWeather = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPresets();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _jobCtrl.dispose();
    _inspirationCtrl.dispose();
    _bioCtrl.dispose();
    _phrasesCtrl.dispose();
    _appearanceCtrl.dispose();
    _auditionCtrl.dispose();
    _petCtrl.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadPresets() async {
    try {
      final archs = await widget.vm.repository.listArchetypes();
      final voices = await widget.vm.repository.listVoices(
        archetype: _archetypeId,
      );
      if (!mounted) return;
      setState(() {
        if (archs.isNotEmpty) _archetypes = archs;
        _voiceCatalog = voices;
      });
    } catch (_) {}
  }

  Future<void> _reloadVoicesForArchetype() async {
    try {
      final voices = await widget.vm.repository.listVoices(
        archetype: _archetypeId,
      );
      if (mounted) setState(() => _voiceCatalog = voices);
    } catch (_) {}
  }

  void _applyArchetype(PersonaArchetype arch) {
    setState(() {
      _archetypeId = arch.id;
      _axes = arch.defaultAxes;
      if (arch.personalityTraits.isNotEmpty) _traits = arch.personalityTraits;
      if (arch.catchphrases.isNotEmpty) {
        _phrasesCtrl.text = arch.catchphrases.join('，');
      }
      if (arch.toneStyle.isNotEmpty) _toneStyle = arch.toneStyle;
      if (arch.worldviewTags.isNotEmpty) _worldviewTags = arch.worldviewTags;
      if (arch.recommendedVoiceIds.isNotEmpty) {
        _voiceId = arch.recommendedVoiceIds.first;
      }
      if (_nameCtrl.text.trim().isNotEmpty && arch.auditionTemplate.isNotEmpty) {
        _auditionCtrl.text = arch.auditionTemplate
            .replaceAll('{name}', _nameCtrl.text.trim())
            .replaceAll('{city}', _cityCtrl.text.trim());
      }
    });
    unawaited(_reloadVoicesForArchetype());
  }

  Future<void> _aiSuggestPersona() async {
    if (_suggesting) return;
    final name = _nameCtrl.text.trim().isEmpty
        ? '新主理人'
        : _nameCtrl.text.trim();
    setState(() {
      _suggesting = true;
      _error = null;
    });
    try {
      final sug = await widget.vm.repository.suggestPersona(
        name: name,
        gender: _gender,
        city: _cityCtrl.text.trim().isEmpty ? '上海' : _cityCtrl.text.trim(),
        occupation: _jobCtrl.text.trim().isEmpty
            ? '自由创作者'
            : _jobCtrl.text.trim(),
        personaArchetype: _archetypeId,
        personalityAxes: _axes,
        inspiration: _inspirationCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _axes = sug.personalityAxes;
        _bioCtrl.text = sug.bio;
        _traits = sug.personalityTraits;
        _phrasesCtrl.text = sug.catchphrases.join('，');
        _toneStyle = sug.toneStyle;
        _worldviewTags = sug.worldviewTags;
        _appearanceCtrl.text = sug.appearancePromptTag;
        _voiceId = sug.recommendedVoiceId;
        _auditionCtrl.text = sug.auditionLine;
      });
      AppHaptics.l2();
      showMistToast(context, '已按性格原型生成角色设定与试音台词');
      unawaited(_reloadVoicesForArchetype());
    } catch (e) {
      if (mounted) showMistToast(context, 'AI 扩写失败：$e');
    } finally {
      if (mounted) setState(() => _suggesting = false);
    }
  }

  Future<void> _pickFromLibrary() async {
    final picked = await showAssetLibraryPickerSheet(
      context,
      title: '从 AI Studio 人物库选形象',
      loader: widget.vm.repository.listCharacterRefs,
      categoryLabels: const {'face': '人脸参考', 'styling': '造型参考'},
      selectedId: _selectedRef?.id,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedRef = picked;
        _localAvatarBytes = null;
        _localAvatarMime = null;
      });
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final picked = await pickGalleryImageBytes();
      if (picked == null || !mounted) return;
      setState(() {
        _localAvatarBytes = Uint8List.fromList(picked.$1);
        _localAvatarMime = picked.$2;
        _selectedRef = null;
      });
    } catch (_) {
      if (mounted) showMistToast(context, '未能读取所选照片');
    }
  }

  Future<void> _auditionVoice() async {
    if (_synthesizing) return;
    setState(() => _synthesizing = true);
    try {
      final res = await widget.vm.repository.previewVoice(
        voiceId: _voiceId,
        text: _auditionCtrl.text.trim(),
        emotion: _auditionEmotion,
        params: _voiceParams,
      );
      if (!mounted) return;
      await _player.playUrl(res.audioUrl, speed: _voiceParams.speed);
    } catch (e) {
      if (mounted) showMistToast(context, '试听合成失败：$e');
    } finally {
      if (mounted) setState(() => _synthesizing = false);
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    final name = _nameCtrl.text.trim();
    final city = _cityCtrl.text.trim();
    final job = _jobCtrl.text.trim();
    if (name.isEmpty || city.isEmpty || job.isEmpty) {
      setState(() {
        _step = 0;
        _error = '请填写角色昵称、城市和职业';
      });
      return;
    }
    if (widget.vm.characters.any((c) => c.name == name)) {
      setState(() {
        _step = 0;
        _error = '已存在同名角色，请换一个昵称';
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final phrases = _phrasesCtrl.text
        .split(RegExp(r'[，,、]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final ok = await widget.vm.createCharacter(
      CharacterCreatePayload(
        name: name,
        gender: _gender,
        city: city,
        occupation: job,
        personaArchetype: _archetypeId,
        personalityAxes: _axes,
        bio: _bioCtrl.text.trim(),
        personalityTraits: _traits,
        catchphrases: phrases.isEmpty ? null : phrases,
        toneStyle: _toneStyle,
        worldviewTags: _worldviewTags,
        appearancePromptTag: _appearanceCtrl.text.trim(),
        petName: _petCtrl.text.trim(),
        voiceId: _voiceId,
        voiceProvider: _voiceCatalog?.provider ?? 'fish_audio',
        voiceParams: _voiceParams,
        avatarRefId: _localAvatarBytes == null ? _selectedRef?.id : null,
        syncWeather: _syncWeather,
      ),
    );
    if (ok && _localAvatarBytes != null && _localAvatarMime != null) {
      await widget.vm.uploadAvatar(_localAvatarBytes!, _localAvatarMime!);
    }
    if (ok && _autoGenerateExpressions) {
      final createdId = widget.vm.activeCharacter?.id;
      if (createdId != null) {
        unawaited(_triggerInitialExpressions(createdId));
      }
    }

    if (ok) {
      widget.onCreated();
      if (mounted) {
        AppHaptics.l3();
        showMistToast(
          context,
          _autoGenerateExpressions
              ? '已孵化「$name」，4 张情感定妆照正在后台绘制'
              : '已创建新角色「$name」',
        );
        Navigator.pop(context);
      }
    } else if (mounted) {
      setState(() {
        _busy = false;
        _error = widget.vm.errorMessage ?? '创建角色失败';
      });
    }
  }

  Future<void> _triggerInitialExpressions(String characterId) async {
    try {
      var job = await widget.vm.startExpressionsGeneration(
        characterId: characterId,
      );
      for (var i = 0; i < 20 && !job.isTerminal; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        job = await widget.vm.pollAssetJob(job.id, characterId: characterId);
      }
      if (job.status == 'completed') {
        await widget.vm.refreshActiveCharacter(characterId: characterId);
      }
    } catch (_) {}
  }

  bool get _canNextFromStep0 {
    final name = _nameCtrl.text.trim();
    return name.isNotEmpty &&
        _cityCtrl.text.trim().isNotEmpty &&
        _jobCtrl.text.trim().isNotEmpty &&
        !widget.vm.characters.any((c) => c.name == name);
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.78;
    const labels = ['1 灵魂', '2 形象', '3 声线', '4 世界'];
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (var i = 0; i < labels.length; i++) ...[
                  Expanded(
                    child: GestureDetector(
                      onTap: _busy
                          ? null
                          : () {
                              if (i == 0 || _canNextFromStep0) {
                                setState(() => _step = i);
                              }
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: _step == i
                              ? AppTokens.azure
                              : i < _step
                              ? AppTokens.ice
                              : AppTokens.box,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          labels[i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _step == i
                                ? Colors.white
                                : i < _step
                                ? AppTokens.azure
                                : AppTokens.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (i < labels.length - 1) const SizedBox(width: 6),
                ],
              ],
            ),
            const SizedBox(height: 14),
            if (_step == 0) _buildStepSoul(),
            if (_step == 1) _buildStepVisual(),
            if (_step == 2) _buildStepVoice(),
            if (_step == 3) _buildStepWorld(),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                if (_step > 0) ...[
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => setState(() => _step--),
                    icon: const Icon(LucideIcons.chevronLeft, size: 16),
                    label: const Text('上一步'),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: _step < 3
                      ? TactileButton(
                          label: '下一步：${labels[_step + 1].split(' ').last}',
                          icon: LucideIcons.chevronRight,
                          dark: true,
                          onTap: (_step == 0 && !_canNextFromStep0)
                              ? null
                              : () {
                                  AppHaptics.l1();
                                  setState(() => _step++);
                                },
                        )
                      : TactileButton(
                          label: _busy ? '正在孵化角色 IP…' : '创建并唤醒角色',
                          icon: LucideIcons.sparkles,
                          dark: true,
                          onTap: _busy ? null : _submit,
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepSoul() {
    final name = _nameCtrl.text.trim();
    final duplicate = name.isNotEmpty &&
        widget.vm.characters.any((c) => c.name == name);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _nameCtrl,
          decoration: const InputDecoration(labelText: '角色昵称 *'),
          onChanged: (_) => setState(() {}),
        ),
        if (name.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              duplicate ? '已存在同名角色，请换一个昵称' : '✓ 昵称可用',
              style: TextStyle(
                fontSize: 11.5,
                color: duplicate ? Colors.red : AppTokens.azure,
              ),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _cityCtrl,
                decoration: const InputDecoration(labelText: '常驻城市'),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                controller: _jobCtrl,
                decoration: const InputDecoration(labelText: '职业身份'),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (final (g, label) in const [
              ('female', '女生'),
              ('male', '男生'),
              ('non_binary', '中性气质'),
            ])
              ChoiceChip(
                label: Text(label, style: const TextStyle(fontSize: 12)),
                selected: _gender == g,
                onSelected: (_) => setState(() => _gender = g),
              ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          '选择性格原型',
          style: TextStyle(
            fontSize: 12,
            color: AppTokens.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final arch in _archetypes)
              ChoiceChip(
                label: Text(arch.name, style: const TextStyle(fontSize: 12)),
                selected: _archetypeId == arch.id,
                onSelected: (_) {
                  AppHaptics.l1();
                  _applyArchetype(arch);
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _inspirationCtrl,
                decoration: const InputDecoration(
                  labelText: '一句话灵感（可选）',
                  hintText: '如：爱熬夜画画但发誓戒奶茶',
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _suggesting ? null : _aiSuggestPersona,
              icon: const Icon(LucideIcons.sparkles, size: 15),
              label: Text(_suggesting ? '扩写中…' : 'AI 扩写'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _phrasesCtrl,
          decoration: const InputDecoration(labelText: '专属口癖（逗号分隔）'),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _bioCtrl,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'IP 性格小传（可留空或点击 AI 扩写）'),
        ),
      ],
    );
  }

  Widget _buildStepVisual() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppTokens.box,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              ClipOval(
                child: SizedBox.square(
                  dimension: 56,
                  child: _localAvatarBytes != null
                      ? Image.memory(_localAvatarBytes!, fit: BoxFit.cover)
                      : _selectedRef != null
                      ? AppNetworkImage(
                          url: _selectedRef!.thumbUrl,
                          fit: BoxFit.cover,
                          fallback: const ColoredBox(
                            color: AppTokens.ice,
                            child: Icon(
                              LucideIcons.userRound,
                              color: AppTokens.azure,
                            ),
                          ),
                        )
                      : const ColoredBox(
                          color: AppTokens.ice,
                          child: Icon(
                            LucideIcons.userRound,
                            color: AppTokens.azure,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      avatar: const Icon(LucideIcons.scanFace, size: 15),
                      label: Text(
                        _selectedRef != null ? '已选人物库形象' : '人物库选形象',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: _busy ? null : _pickFromLibrary,
                    ),
                    ActionChip(
                      avatar: const Icon(LucideIcons.images, size: 15),
                      label: Text(
                        _localAvatarBytes != null ? '已选相册图' : '相册选图',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: _busy ? null : _pickFromGallery,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _appearanceCtrl,
          maxLines: 2,
          decoration: const InputDecoration(labelText: '外貌与气质描述词'),
        ),
        const SizedBox(height: 10),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: _autoGenerateExpressions,
          onChanged: (v) => setState(() => _autoGenerateExpressions = v),
          title: const Text(
            '孵化后自动生成 4 张情感定妆照',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          subtitle: const Text(
            '自动绘制日常、开心、无语吐槽、疲惫委屈 4 套表情照，提升主页与视频表情一致性',
            style: TextStyle(fontSize: 11.5, color: AppTokens.muted),
          ),
        ),
      ],
    );
  }

  Widget _buildStepVoice() {
    final voices = _voiceCatalog?.voices ?? const <VoiceCatalogItem>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (voices.isNotEmpty) ...[
          const Text(
            '匹配音色（★ 为当前性格推荐）',
            style: TextStyle(
              fontSize: 12,
              color: AppTokens.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final v in voices)
                ChoiceChip(
                  label: Text(
                    '${v.recommended ? '★ ' : ''}${v.name}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  selected: _voiceId == v.voiceId,
                  onSelected: (_) {
                    AppHaptics.l1();
                    setState(() {
                      _voiceId = v.voiceId;
                      _voiceParams = v.defaultParams;
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        TextFormField(
          controller: _auditionCtrl,
          maxLines: 2,
          decoration: const InputDecoration(labelText: '试音台词'),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (final (k, l) in const [
              ('neutral', '日常'),
              ('happy', '开心'),
              ('annoyed', '吐槽'),
              ('sad', '委屈'),
            ])
              ChoiceChip(
                label: Text(l, style: const TextStyle(fontSize: 11.5)),
                selected: _auditionEmotion == k,
                onSelected: (_) => setState(() => _auditionEmotion = k),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('语速', style: TextStyle(fontSize: 12)),
            Text(
              '${_voiceParams.speed.toStringAsFixed(2)}x',
              style: const TextStyle(fontSize: 11.5, color: AppTokens.azure),
            ),
          ],
        ),
        Slider(
          value: _voiceParams.speed.clamp(0.75, 1.35),
          min: 0.75,
          max: 1.35,
          activeColor: AppTokens.azure,
          onChanged: (v) {
            setState(() => _voiceParams = _voiceParams.copyWith(speed: v));
            _player.setSpeedRealtime(v);
          },
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('音高微调', style: TextStyle(fontSize: 12)),
            Text(
              '${_voiceParams.pitchSemitones >= 0 ? '+' : ''}${_voiceParams.pitchSemitones.toStringAsFixed(1)} st',
              style: const TextStyle(fontSize: 11.5, color: AppTokens.azure),
            ),
          ],
        ),
        Slider(
          value: _voiceParams.pitchSemitones.clamp(-4.0, 4.0),
          min: -4.0,
          max: 4.0,
          activeColor: AppTokens.azure,
          onChanged: (v) => setState(
            () => _voiceParams = _voiceParams.copyWith(pitchSemitones: v),
          ),
        ),
        OutlinedButton.icon(
          onPressed: _synthesizing ? null : _auditionVoice,
          icon: const Icon(LucideIcons.play, size: 15),
          label: Text(_synthesizing ? '正在合成试听…' : '试听当前声线'),
        ),
      ],
    );
  }

  Widget _buildStepWorld() {
    final archName = _archetypes
        .firstWhere(
          (a) => a.id == _archetypeId,
          orElse: () => _archetypes.first,
        )
        .name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _petCtrl,
          decoration: const InputDecoration(labelText: '伴侣宠物昵称（选填，如：煤球）'),
        ),
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: _syncWeather,
          onChanged: (v) => setState(() => _syncWeather = v),
          title: const Text(
            '自动同步城市实时天气',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          subtitle: const Text(
            '角色会根据当地天气与温度自动调整日常穿搭和吐槽内容',
            style: TextStyle(fontSize: 11.5, color: AppTokens.muted),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTokens.box,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xffe5e7eb)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'IP 档案预览 · ${_nameCtrl.text.trim()}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_cityCtrl.text.trim()} · ${_jobCtrl.text.trim()} · $archName',
                style: const TextStyle(fontSize: 12, color: AppTokens.muted),
              ),
              const SizedBox(height: 6),
              Text(
                '声线：$_voiceId（${_voiceParams.speed.toStringAsFixed(2)}x） · '
                '${_autoGenerateExpressions ? '将生成 4 张喜怒哀乐情感照' : '暂不生成情感照'}',
                style: const TextStyle(fontSize: 12, color: AppTokens.azure),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
