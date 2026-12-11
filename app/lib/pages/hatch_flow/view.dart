import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/global/storage/preferences_store.dart';
import 'package:ai_vlog_app/media/voice_preview_player.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/widgets/business/asset_library_picker.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';

/// Full-screen Cinema Canopy hatch flow (C0-C6) — 1:1 port of `atelier.js`.
class HatchFlowPage extends StatefulWidget {
  final CharacterStudioController viewModel;
  final void Function(CharacterDetail created, {required bool goToShoot}) onDone;
  final PreferencesStore? preferencesStore;
  final HatchDraft? initialDraft;

  const HatchFlowPage({
    super.key,
    required this.viewModel,
    required this.onDone,
    this.preferencesStore,
    this.initialDraft,
  });

  @override
  State<HatchFlowPage> createState() => _HatchFlowPageState();
}

class _HatchFlowPageState extends State<HatchFlowPage>
    with TickerProviderStateMixin {
  int _step = 0;

  // Canopy video player
  VideoPlayerController? _videoCtrl;
  String? _currentVideoAsset;
  bool _videoReady = false;

  late final AnimationController _livePulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final AnimationController _waveCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );

  // C1 Identity (matches createEmptyDraft)
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController(text: '上海');
  String _gender = '女';
  String _ageDisplay = '24–28 岁';
  String _job = '自由插画师';

  // C2 Soul
  List<PersonaArchetype> _archetypes = const [];
  String _archetype = 'relaxed_sarcastic';
  PersonalityAxes _axes = const PersonalityAxes(
    extroversion: 46,
    warmth: 68,
    chill: 84,
    humor: 78,
  );
  final _promptLineCtrl = TextEditingController();
  String _bio = '';
  List<String> _catchphrases = ['讲真', '先这样吧', '问题不大'];
  bool _suggesting = false;

  // C3 Portrait & Outfits
  String _visualTab = 'library'; // library | upload | ai
  String _galleryMode = 'face'; // face | styling | outfits
  String _presetId = 'lin';
  String _presetPoster = 'assets/prototype/linxiaoxia.jpg';
  String _presetVideo = 'assets/prototype/character/hatch_portrait_lin.mp4';
  String? _avatarRefId;
  Uint8List? _avatarBytes;
  String _avatarMime = 'image/jpeg';
  final _appearanceCtrl = TextEditingController();
  List<MediaLibraryItem> _remoteRefs = const [];
  List<MediaLibraryCategory> _outfitCats = const [];
  List<MediaLibraryItem> _remoteOutfits = const [];
  String _activeOutfitCat = '';
  MediaLibraryItem? _selectedOutfit;
  bool _autoExpr = true;

  // C4 Voice
  List<VoiceCatalogItem> _voices = const [];
  String _voiceId = 'Vivian';
  String _voiceProvider = 'qwen';
  double _voiceSpeed = 1.0;
  double _voicePitch = 0.0;
  bool _auditionWave = false;

  // C5 World (Optional Pet + Room Samples/Upload)
  bool _hasPet = true;
  final _petNameCtrl = TextEditingController(text: '麻薯');
  String _petBreed = '银渐层';
  String _petImgAsset = 'assets/prototype/pet_cat_1.png';
  Uint8List? _petPhotoBytes;
  String _petPhotoMime = 'image/jpeg';

  String _roomStyle = '木质复古书桌';
  String _roomImgAsset = 'assets/prototype/mood_desk.png';
  Uint8List? _roomPhotoBytes;
  String _roomPhotoMime = 'image/jpeg';

  final VoicePreviewPlayer _voicePlayer = VoicePreviewPlayer();
  HatchDraft? _savedDraft;

  // C6 Awakening state
  double _progress = 0.14;
  String _statusText = '正在注入灵魂人格与口癖…';
  bool _awakening = false;
  String? _errorText;
  CharacterDetail? _created;

  static const _jobs = [
    '自由插画师',
    '平面设计师',
    '独立咖啡师',
    '胶片摄影师',
    '书店主理人',
    '音乐制作人',
  ];

  static const _ages = ['19–23 岁', '24–28 岁', '29–34 岁', '35+ 岁'];

  static const _portraitPresets = [
    (
      id: 'lin',
      label: '自然邻家',
      gender: '女',
      poster: 'assets/prototype/linxiaoxia.jpg',
      video: 'assets/prototype/character/hatch_portrait_lin.mp4',
    ),
    (
      id: 'male',
      label: '咖啡主理人',
      gender: '男',
      poster: 'assets/prototype/character/char_preset_male.jpg',
      video: 'assets/prototype/character/hatch_portrait_male.mp4',
    ),
    (
      id: 'dusk',
      label: '暮色侧影',
      gender: '女',
      poster: 'assets/prototype/character/char_preset_dusk.jpg',
      video: 'assets/prototype/character/hatch_portrait_dusk.mp4',
    ),
  ];

  static const _roomPresets = [
    ('木质复古书桌', 'assets/prototype/mood_desk.png'),
    ('雨夜暖灯窗台', 'assets/prototype/mood_rain.png'),
    ('阳光森系角落', 'assets/prototype/wardrobe_knit.png'),
  ];

  static const _petPresets = [
    ('银渐层', 'assets/prototype/pet_cat_1.png'),
    ('胖狸花猫', 'assets/prototype/pet_cat_2.png'),
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDraft;
    if (initial != null) {
      _applyDraft(initial, jumpToStep: true);
    } else {
      _syncVideo('assets/prototype/character/hatch_ambient_hero.mp4');
      _loadSavedDraft();
    }
    _loadInitialCatalogs();
  }

  PreferencesStore? _resolvePrefs() {
    if (widget.preferencesStore != null) return widget.preferencesStore;
    try {
      return context.read<PreferencesStore>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadSavedDraft() async {
    final store = _resolvePrefs();
    if (store == null) return;
    try {
      final draft = await store.readHatchDraft();
      if (mounted && draft != null) {
        setState(() => _savedDraft = draft);
      }
    } catch (_) {}
  }

  void _applyDraft(HatchDraft d, {bool jumpToStep = true}) {
    _nameCtrl.text = d.name;
    _cityCtrl.text = d.city;
    _gender = d.gender;
    _ageDisplay = d.ageDisplay;
    _job = d.job;
    _archetype = d.archetype;
    _axes = PersonalityAxes(
      extroversion: d.extroversion,
      warmth: d.warmth,
      chill: d.chill,
      humor: d.humor,
    );
    _promptLineCtrl.text = d.promptLine;
    _bio = d.bio;
    _catchphrases = List<String>.from(d.catchphrases);
    _presetId = d.presetId;
    final preset = _portraitPresets.firstWhere(
      (p) => p.id == _presetId,
      orElse: () => _portraitPresets.first,
    );
    _presetPoster = preset.poster;
    _presetVideo = preset.video;
    _appearanceCtrl.text = d.appearance;
    _avatarRefId = d.avatarRefId;
    _autoExpr = d.autoExpr;
    _voiceId = d.voiceId;
    _voiceProvider = d.voiceProvider;
    _voiceSpeed = d.voiceSpeed;
    _voicePitch = d.voicePitch;
    _hasPet = d.hasPet;
    _petNameCtrl.text = d.petName;
    _petBreed = d.petBreed;
    final petMatch = _petPresets.where((p) => p.$1 == d.petBreed);
    if (petMatch.isNotEmpty) _petImgAsset = petMatch.first.$2;
    _roomStyle = d.roomStyle;
    final roomMatch = _roomPresets.where((r) => r.$1 == d.roomStyle);
    if (roomMatch.isNotEmpty) _roomImgAsset = roomMatch.first.$2;
    if (jumpToStep) {
      _step = d.step.clamp(1, 5);
      _syncVideo(_activeVideoForStep(_step));
    }
  }

  HatchDraft _buildDraftSnapshot() => HatchDraft(
    step: _step.clamp(1, 5),
    name: _nameCtrl.text.trim(),
    city: _cityCtrl.text.trim().isEmpty ? '上海' : _cityCtrl.text.trim(),
    gender: _gender,
    ageDisplay: _ageDisplay,
    job: _job,
    archetype: _archetype,
    extroversion: _axes.extroversion,
    warmth: _axes.warmth,
    chill: _axes.chill,
    humor: _axes.humor,
    promptLine: _promptLineCtrl.text.trim(),
    bio: _bio,
    catchphrases: List<String>.from(_catchphrases),
    presetId: _presetId,
    appearance: _appearanceCtrl.text.trim(),
    avatarRefId: _avatarRefId,
    autoExpr: _autoExpr,
    voiceId: _voiceId,
    voiceProvider: _voiceProvider,
    voiceSpeed: _voiceSpeed,
    voicePitch: _voicePitch,
    hasPet: _hasPet,
    petName: _petNameCtrl.text.trim(),
    petBreed: _petBreed,
    roomStyle: _roomStyle,
  );

  Future<void> _saveDraft() async {
    final store = _resolvePrefs();
    if (store == null) return;
    try {
      await store.writeHatchDraft(_buildDraftSnapshot());
    } catch (_) {}
  }

  Future<void> _clearDraft() async {
    final store = _resolvePrefs();
    if (store == null) return;
    try {
      await store.writeHatchDraft(null);
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allow = !MediaQuery.disableAnimationsOf(context);
    if (allow && !_livePulse.isAnimating) {
      _livePulse.repeat(reverse: true);
    } else if (!allow && _livePulse.isAnimating) {
      _livePulse.stop();
    }
  }

  Future<void> _loadInitialCatalogs() async {
    try {
      final archs = await widget.viewModel.repository.listArchetypes();
      if (mounted && archs.isNotEmpty) {
        setState(() => _archetypes = archs);
      }
    } catch (_) {}
    try {
      final catalog = await widget.viewModel.repository.listVoices(
        archetype: _archetype,
      );
      if (mounted && catalog.voices.isNotEmpty) {
        setState(() {
          _voices = catalog.voices;
          _voiceProvider = catalog.provider;
        });
      }
    } catch (_) {}
    try {
      final refs = await widget.viewModel.repository.listCharacterRefs(limit: 12);
      if (mounted && refs.items.isNotEmpty) {
        setState(() => _remoteRefs = refs.items);
      }
    } catch (_) {}
    try {
      final outfits = await widget.viewModel.repository.listOutfits(limit: 12);
      if (mounted) {
        setState(() {
          _outfitCats = outfits.categories;
          _remoteOutfits = outfits.items;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadOutfitCat(String cat) async {
    setState(() => _activeOutfitCat = cat);
    try {
      final page = await widget.viewModel.repository.listOutfits(
        category: cat,
        limit: 12,
      );
      if (mounted) setState(() => _remoteOutfits = page.items);
    } catch (_) {}
  }

  Future<void> _syncVideo(String assetPath) async {
    if (_currentVideoAsset == assetPath) return;
    _currentVideoAsset = assetPath;
    final old = _videoCtrl;
    _videoCtrl = null;
    if (mounted) setState(() => _videoReady = false);
    await old?.dispose();

    try {
      final ctrl = VideoPlayerController.asset(assetPath);
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.setVolume(0);
      await ctrl.play();
      if (!mounted || _currentVideoAsset != assetPath) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _videoCtrl = ctrl;
        _videoReady = true;
      });
    } catch (_) {
      // Headless/widget test environment safely falls back to poster asset
    }
  }

  String _activeVideoForStep(int step) {
    if (step == 0) return 'assets/prototype/character/hatch_ambient_hero.mp4';
    return _presetVideo;
  }

  @override
  void dispose() {
    _voicePlayer.dispose();
    _videoCtrl?.dispose();
    _livePulse.dispose();
    _waveCtrl.dispose();
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _promptLineCtrl.dispose();
    _appearanceCtrl.dispose();
    _petNameCtrl.dispose();
    super.dispose();
  }

  void _goStep(int next) {
    AppHaptics.l1();
    final clamped = next.clamp(0, 6);
    setState(() => _step = clamped);
    _syncVideo(_activeVideoForStep(clamped));
    if (clamped == 6 && !_awakening && _created == null) {
      _runAwakening();
    }
  }

  Future<void> _confirmClose() async {
    if (_step == 0 || _step == 6) {
      AppHaptics.l1();
      Navigator.of(context).pop(false);
      return;
    }
    AppHaptics.l2();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          '保存为孵化草稿？',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        content: Text(
          '保留当前第 $_step/5 步设定，或放弃本次孵化退出',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12.5, color: AtelierStyle.muted),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowDirection: VerticalDirection.down,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: const Text(
              '放弃本次孵化',
              style: TextStyle(color: Color(0xFFB91C1C)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'save'),
            child: const Text(
              '保存草稿并退出',
              style: TextStyle(
                color: AtelierStyle.azure,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AtelierStyle.ink,
              shape: const StadiumBorder(),
            ),
            onPressed: () => Navigator.pop(ctx, 'continue'),
            child: const Text('继续编辑'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (res == 'save') {
      await _saveDraft();
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } else if (res == 'discard') {
      await _clearDraft();
      if (mounted) {
        Navigator.of(context).pop(false);
      }
    }
  }

  Future<void> _suggestSoul() async {
    if (_suggesting) return;
    setState(() => _suggesting = true);
    AppHaptics.l1();
    try {
      final res = await widget.viewModel.repository.suggestPersona(
        name: _nameCtrl.text.trim().isEmpty ? '林晚' : _nameCtrl.text.trim(),
        ageDisplay: _ageDisplay,
        gender: _gender == '男' ? 'male' : 'female',
        city: _cityCtrl.text.trim().isEmpty ? '上海' : _cityCtrl.text.trim(),
        occupation: _job,
        personaArchetype: _archetype,
        personalityAxes: _axes,
        inspiration: _promptLineCtrl.text.trim(),
      );
      if (mounted) {
        setState(() {
          if (res.bio.isNotEmpty) _bio = res.bio;
          if (res.catchphrases.isNotEmpty) {
            _catchphrases = List<String>.from(res.catchphrases);
          }
        });
        showMistToast(context, '✦ AI 已生成小传与口癖');
      }
    } catch (_) {
      if (mounted) {
        final arch = atelierArchetypeFor(_archetype);
        setState(() {
          _bio =
              '${_nameCtrl.text.trim().isEmpty ? '她' : _nameCtrl.text.trim()}，在${_cityCtrl.text}生活的$_job，${arch.tagline}。';
        });
        showMistToast(context, '已按当前原型补全设定');
      }
    } finally {
      if (mounted) setState(() => _suggesting = false);
    }
  }

  Future<void> _pickLocalImage({
    required void Function(Uint8List, String) onPicked,
  }) async {
    try {
      final picker = ImagePicker();
      final xfile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 88,
      );
      if (xfile == null) return;
      final bytes = await xfile.readAsBytes();
      final lower = xfile.path.toLowerCase();
      final mime = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';
      onPicked(bytes, mime);
    } catch (_) {
      if (mounted) showMistToast(context, '无法打开相册，请检查权限');
    }
  }

  Future<void> _openFullPortraitPicker() async {
    final picked = await showAssetLibraryPickerSheet(
      context,
      title: 'AI 人物库',
      selectedId: _avatarRefId,
      loader: ({category = '', query = '', offset = 0, limit = 36}) =>
          widget.viewModel.repository.listCharacterRefs(
            category: category,
            query: query,
            offset: offset,
            limit: limit,
          ),
      onUploadLocal: (bytes, mime) async {
        setState(() {
          _avatarBytes = Uint8List.fromList(bytes);
          _avatarMime = mime;
          _avatarRefId = null;
        });
      },
    );
    if (picked != null && mounted) {
      setState(() {
        _avatarRefId = picked.id;
        _avatarBytes = null;
      });
      showMistToast(context, '已选定人物参考：${picked.name}');
    }
  }

  Future<void> _previewVoice(String voiceId) async {
    AppHaptics.l1();
    setState(() => _auditionWave = true);
    if (!MediaQuery.disableAnimationsOf(context)) {
      _waveCtrl.repeat(reverse: true);
    }
    try {
      final name =
          _nameCtrl.text.trim().isEmpty ? '你的新伙伴' : _nameCtrl.text.trim();
      final res = await widget.viewModel.repository.previewVoice(
        voiceId: voiceId,
        text: '哈喽，我是$name，今天也在${_cityCtrl.text}准备开拍啦。',
        params: VoiceParams(
          pitchSemitones: _voicePitch,
          speed: _voiceSpeed,
        ),
      );
      if (mounted && res.audioUrl.trim().isNotEmpty) {
        await _voicePlayer.playUrl(res.audioUrl, speed: _voiceSpeed);
      }
      if (mounted) showMistToast(context, '正在试听 $voiceId 声线');
    } catch (_) {
      if (mounted) showMistToast(context, '正在试听 $voiceId 声线');
    } finally {
      Future<void>.delayed(const Duration(milliseconds: 1100), () {
        if (mounted) {
          _waveCtrl.stop();
          setState(() => _auditionWave = false);
        }
      });
    }
  }

  Future<void> _runAwakening() async {
    setState(() {
      _awakening = true;
      _errorText = null;
      _progress = 0.14;
      _statusText = '正在注入灵魂人格与口癖…';
    });

    try {
      final name = _nameCtrl.text.trim().isEmpty ? '林晚' : _nameCtrl.text.trim();
      final city = _cityCtrl.text.trim().isEmpty ? '上海' : _cityCtrl.text.trim();

      final payload = CharacterCreatePayload(
        name: name,
        ageDisplay: _ageDisplay,
        gender: _gender == '男' ? 'male' : 'female',
        city: city,
        occupation: _job,
        personaArchetype: _archetype,
        personalityAxes: _axes,
        bio: _bio.trim().isEmpty ? null : _bio.trim(),
        catchphrases: _catchphrases,
        worldviewTags: [_roomStyle],
        appearancePromptTag: _appearanceCtrl.text.trim().isEmpty
            ? null
            : _appearanceCtrl.text.trim(),
        petName: _hasPet && _petNameCtrl.text.trim().isNotEmpty
            ? _petNameCtrl.text.trim()
            : null,
        voiceId: _voiceId,
        voiceProvider: _voiceProvider,
        voiceParams: VoiceParams(
          pitchSemitones: _voicePitch,
          speed: _voiceSpeed,
        ),
        avatarRefId: _avatarRefId,
        syncWeather: true,
      );

      final ok = await widget.viewModel.createCharacter(payload);
      final activeCharacter = widget.viewModel.activeCharacter;
      if (!mounted) return;
      if (!ok || activeCharacter == null) {
        throw StateError('创建角色失败，请检查网络或表单信息');
      }
      var created = activeCharacter;

      setState(() {
        _progress = 0.52;
        _statusText = '正在锁定形象、房间与伴侣设定…';
      });

      if (_avatarBytes != null) {
        final next = await widget.viewModel.uploadAvatar(
          _avatarBytes!,
          _avatarMime,
          characterId: created.id,
        );
        if (next != null) created = next;
      }

      if (_roomPhotoBytes != null) {
        try {
          final next = await widget.viewModel.uploadSceneImage(
            created.primarySceneId,
            _roomPhotoBytes!,
            _roomPhotoMime,
            characterId: created.id,
          );
          if (next != null) created = next;
        } catch (_) {}
      }

      if (_hasPet && _petPhotoBytes != null) {
        try {
          final next = await widget.viewModel.uploadPetImage(
            _petPhotoBytes!,
            _petPhotoMime,
            characterId: created.id,
          );
          if (next != null) created = next;
        } catch (_) {}
      }

      if (_selectedOutfit != null) {
        try {
          final next = await widget.viewModel.addWardrobeItem(
            name: _selectedOutfit!.name,
            category: _selectedOutfit!.category.isEmpty
                ? 'top'
                : _selectedOutfit!.category,
            outfitRefId: _selectedOutfit!.id,
          );
          if (next != null) created = next;
        } catch (_) {}
      }

      if (_autoExpr) {
        if (mounted) {
          setState(() {
            _progress = 0.84;
            _statusText = '正在校准声线与 4 张情感定妆照…';
          });
        }
        try {
          await widget.viewModel.startExpressionsGeneration(
            characterId: created.id,
          );
        } catch (_) {}
      }

      await _clearDraft();
      if (!mounted) return;
      AppHaptics.l3();
      setState(() {
        _progress = 1.0;
        _statusText = '已唤醒，可以开始拍摄了';
        _created = widget.viewModel.activeCharacter ?? created;
        _awakening = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _awakening = false;
        _errorText = e.toString();
        _statusText = '唤醒过程中遇到一点波折';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final pad = MediaQuery.paddingOf(context);
    final isFull = _step == 0 || _step == 6;
    final canopyHeight = isFull
        ? screenH
        : _step == 3
            ? math.min(268.0, screenH * 0.34)
            : math.min(224.0, screenH * 0.28);

    final arch = atelierArchetypeFor(_archetype);

    return Scaffold(
      backgroundColor: const Color(0xFF080A0E),
      body: Stack(
        children: [
          // Cinema Canopy Video + Poster + Veils
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: canopyHeight,
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 520),
              curve: const Cubic(0.22, 1, 0.36, 1),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_avatarBytes != null)
                    Image.memory(_avatarBytes!, fit: BoxFit.cover)
                  else
                    Image.asset(_presetPoster, fit: BoxFit.cover),
                  if (_videoReady && _videoCtrl != null && _avatarBytes == null)
                    FittedBox(
                      fit: BoxFit.cover,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: _videoCtrl!.value.size.width,
                        height: _videoCtrl!.value.size.height,
                        child: VideoPlayer(_videoCtrl!),
                      ),
                    ),
                  // C2 Archetype Aura Tint
                  if (_step == 2)
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              arch.aura.withValues(alpha: 0.42),
                              Colors.transparent,
                            ],
                            radius: 1.0,
                          ),
                        ),
                      ),
                    ),
                  // Top Veil
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 98,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0xFF080A0E).withValues(alpha: 0.68),
                              const Color(0xFF080A0E).withValues(alpha: 0.28),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Bottom Veil
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: isFull
                            ? const LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  Color(0xFF080A0E),
                                  Color(0xF0080A0E),
                                  Color(0x8F080A0E),
                                  Colors.transparent,
                                ],
                                stops: [0, 0.24, 0.46, 0.74],
                              )
                            : const LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  Color(0xC7080A0E),
                                  Color(0x47080A0E),
                                  Colors.transparent,
                                ],
                                stops: [0, 0.46, 0.76],
                              ),
                      ),
                    ),
                  ),
                  // C3 Live Viewfinder Badge
                  if (_step == 3)
                    Positioned(
                      top: pad.top + 52,
                      right: 20,
                      child: AnimatedBuilder(
                        animation: _livePulse,
                        builder: (_, _) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x75080A0E),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Opacity(
                                opacity: 0.55 + 0.45 * _livePulse.value,
                                child: Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AtelierStyle.sky,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AtelierStyle.sky,
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                '9:16 LIVE',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  // Viewfinder HUD inside Canopy (C1-C5)
                  if (_step >= 1 && _step <= 5)
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 36,
                      child: _buildCinemaHud(),
                    ),
                ],
              ),
            ),
          ),

          // Topbar (hidden on C6)
          if (_step < 6)
            Positioned(
              top: pad.top + 10,
              left: 20,
              right: 20,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _confirmClose,
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.24),
                        ),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (_step >= 1 && _step <= 5) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Row(
                        children: [
                          for (var n = 1; n <= 5; n++) ...[
                            if (n > 1) const SizedBox(width: 6),
                            Expanded(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                height: 3.5,
                                decoration: BoxDecoration(
                                  color: n <= _step
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.28),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$_step/5',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white.withValues(alpha: 0.9),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),

          // Bottom Overlay (C0/C6) or Porcelain Sheet Panel (C1-C5)
          if (_step == 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildC0Overlay(pad),
            )
          else if (_step == 6)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildC6Overlay(pad),
            )
          else
            Positioned(
              top: canopyHeight - 24,
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildPorcelainPanel(pad),
            ),
        ],
      ),
    );
  }

  Widget _buildCinemaHud() {
    final name =
        _nameCtrl.text.trim().isEmpty ? '未命名新角色' : _nameCtrl.text.trim();
    final arch = atelierArchetypeFor(_archetype);
    final voice = atelierVoiceFor(_voiceId);
    final preset = _portraitPresets.firstWhere(
      (p) => p.id == _presetId,
      orElse: () => _portraitPresets.first,
    );

    if (_step == 1) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'CHARACTER PREVIEW',
                  style: TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 1.4,
                    color: AtelierStyle.sky,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Text(
              '${_cityCtrl.text} · $_job',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
        ],
      );
    }

    if (_step == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              arch.name,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AtelierStyle.sky,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '「${arch.sampleLine}」',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.95),
              height: 1.35,
            ),
          ),
        ],
      );
    }

    if (_step == 3) {
      final modeLabel = _visualTab == 'upload'
          ? '自定义写真'
          : _galleryMode == 'styling'
              ? 'AI图库 · 造型'
              : _galleryMode == 'face'
                  ? 'AI图库 · 正脸'
                  : preset.label;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '呼吸感动态定妆',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AtelierStyle.sky,
                  ),
                ),
                Text(
                  modeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          if (_selectedOutfit != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      width: 26,
                      height: 32,
                      color: Colors.white,
                      child: AppNetworkImage(
                        url: _selectedOutfit!.thumbUrl,
                        fit: BoxFit.contain,
                        fallback: const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '已搭衣服',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: AtelierStyle.sky,
                        ),
                      ),
                      Text(
                        _selectedOutfit!.name,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      );
    }

    if (_step == 4) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'VOICE CALIBRATION',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AtelierStyle.sky,
                ),
              ),
              Text(
                '${voice.id} · ${voice.desc}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          AnimatedBuilder(
            animation: _waveCtrl,
            builder: (_, _) => Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 5; i++)
                  Container(
                    width: 2.5,
                    height: _auditionWave
                        ? 6 + 10 * (((_waveCtrl.value + i * 0.2) % 1.0))
                        : 5,
                    margin: const EdgeInsets.only(left: 3),
                    decoration: BoxDecoration(
                      color: AtelierStyle.sky,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    // Step 5 HUD
    final petLabel = _hasPet
        ? '伴侣 ${_petNameCtrl.text.trim().isEmpty ? '麻薯' : _petNameCtrl.text.trim()}'
        : '独居空间';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'WORLD & ARCHIVE',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AtelierStyle.sky,
                ),
              ),
              Text(
                '$name · ${_cityCtrl.text}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                '$_roomStyle · $petLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 36,
                height: 36,
                child: _roomPhotoBytes != null
                    ? Image.memory(_roomPhotoBytes!, fit: BoxFit.cover)
                    : Image.asset(_roomImgAsset, fit: BoxFit.cover),
              ),
            ),
            if (_hasPet) ...[
              const SizedBox(width: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: _petPhotoBytes != null
                      ? Image.memory(_petPhotoBytes!, fit: BoxFit.cover)
                      : Image.asset(_petImgAsset, fit: BoxFit.cover),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildC0Overlay(EdgeInsets pad) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 36 + pad.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.8),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AtelierStyle.sky,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'AI Vlog',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.9),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            '塑造一个有呼吸感的 TA\n住进你的日常镜头',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              height: 1.2,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: () => _goStep(1),
            child: Container(
              width: double.infinity,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x57000000),
                    blurRadius: 28,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: const Text(
                '开始创建角色',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0B0D11),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_savedDraft != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () {
                  AppHaptics.l1();
                  setState(() => _applyDraft(_savedDraft!, jumpToStep: true));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AtelierStyle.sky.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    '继续上次草稿 · 第 ${_savedDraft!.step}/5 步 ›',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AtelierStyle.sky,
                    ),
                  ),
                ),
              ),
            ),
          Text.rich(
            TextSpan(
              text: '约 1 分钟设定 · ',
              style: TextStyle(
                fontSize: 12.5,
                color: Colors.white.withValues(alpha: 0.65),
              ),
              children: [
                TextSpan(
                  text: '随时可存草稿',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPorcelainPanel(EdgeInsets pad) {
    const stepTitles = ['', '身份档案', '灵魂人格', '锁定形象', '声线选择', '世界与总览'];
    final canNext = _step != 1 || _nameCtrl.text.trim().isNotEmpty;

    return Material(
      color: AppTokens.canvas,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      elevation: 10,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  stepTitles[_step],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AtelierStyle.ink,
                  ),
                ),
                if (_step > 1)
                  GestureDetector(
                    onTap: () => _goStep(_step - 1),
                    child: const Text(
                      '‹ 上一步',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AtelierStyle.azure,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
              child: switch (_step) {
                1 => _buildC1Identity(),
                2 => _buildC2Soul(),
                3 => _buildC3Portrait(),
                4 => _buildC4Voice(),
                _ => _buildC5World(),
              },
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 16 + pad.bottom),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [AppTokens.canvas, AppTokens.canvas, Color(0x00F5F7FA)],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!canNext)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      '请先填写角色昵称并完成就地校验',
                      style: TextStyle(fontSize: 11, color: AtelierStyle.muted),
                    ),
                  ),
                GestureDetector(
                  onTap: canNext ? () => _goStep(_step + 1) : null,
                  child: Container(
                    width: double.infinity,
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: canNext ? AtelierStyle.ctaBlue : null,
                      color: canNext ? null : AtelierStyle.disabledBg,
                      border: canNext
                          ? Border.all(color: Colors.white.withValues(alpha: 0.5))
                          : null,
                      boxShadow: canNext
                          ? const [
                              BoxShadow(
                                color: Color(0x576DC0FF),
                                blurRadius: 22,
                                offset: Offset(0, 8),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      _step == 5 ? '✦ 开始唤醒角色' : '下一步',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: canNext ? AtelierStyle.obsidian : AtelierStyle.faint,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildC1Identity() {
    final name = _nameCtrl.text.trim();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AtelierStyle.softCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '角色昵称 *',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AtelierStyle.muted,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _nameCtrl,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AtelierStyle.ink,
            ),
            decoration: InputDecoration(
              hintText: '输入角色昵称（如：林晚）',
              hintStyle: const TextStyle(fontSize: 13.5, color: AtelierStyle.faint),
              isDense: true,
              filled: true,
              fillColor: AtelierStyle.box,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (name.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AtelierStyle.ice,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '✓ 「$name」可用，已同步至镜头预览',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AtelierStyle.azure,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '性别',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AtelierStyle.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 42,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AtelierStyle.dial,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          for (final (val, label) in [('女', '女生'), ('男', '男生')])
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  AppHaptics.l1();
                                  setState(() {
                                    _gender = val;
                                    final preset = val == '男'
                                        ? _portraitPresets[1]
                                        : _portraitPresets[0];
                                    _presetId = preset.id;
                                    _presetPoster = preset.poster;
                                    _presetVideo = preset.video;
                                  });
                                  _syncVideo(_presetVideo);
                                },
                                child: Container(
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _gender == val
                                        ? Colors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    label,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AtelierStyle.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '常驻城市',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AtelierStyle.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _cityCtrl,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AtelierStyle.ink,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: AtelierStyle.box,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            '年龄段',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AtelierStyle.muted,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final a in _ages)
                GestureDetector(
                  onTap: () {
                    AppHaptics.l1();
                    setState(() => _ageDisplay = a);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _ageDisplay == a
                          ? AtelierStyle.ink
                          : AtelierStyle.dial,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      a,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _ageDisplay == a
                            ? Colors.white
                            : AtelierStyle.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            '职业身份',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AtelierStyle.muted,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final j in _jobs)
                GestureDetector(
                  onTap: () {
                    AppHaptics.l1();
                    setState(() => _job = j);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _job == j ? AtelierStyle.ice : AtelierStyle.dial,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color:
                            _job == j ? AtelierStyle.sky : Colors.transparent,
                      ),
                    ),
                    child: Text(
                      j,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color:
                            _job == j ? AtelierStyle.azure : AtelierStyle.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildC2Soul() {
    final archList = _archetypes.isNotEmpty
        ? _archetypes
        : [
            for (final a in atelierArchetypes)
              PersonaArchetype(
                id: a.id,
                name: a.name,
                tagline: a.tagline,
                defaultAxes: const PersonalityAxes(),
              ),
          ];

    return Column(
      children: [
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: archList.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final a = archList[i];
              final sel = a.id == _archetype;
              final proto = atelierArchetypeFor(a.id);
              return GestureDetector(
                onTap: () {
                  AppHaptics.l1();
                  setState(() {
                    _archetype = a.id;
                    _axes = a.defaultAxes;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 124,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: sel ? const Color(0xFFF0F8FF) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: sel ? AtelierStyle.skyMid : AtelierStyle.line,
                      width: 1.5,
                    ),
                    boxShadow: const [AtelierStyle.softShadow],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              proto.aura,
                              proto.aura.withValues(alpha: 0.18),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        a.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AtelierStyle.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AtelierStyle.softCard(),
          child: Column(
            children: [
              _c2Axis('表达外向度', _axes.extroversion, (v) {
                _axes = _axes.copyWith(extroversion: v);
              }),
              _c2Axis('情绪温度', _axes.warmth, (v) {
                _axes = _axes.copyWith(warmth: v);
              }),
              _c2Axis('生活松弛度', _axes.chill, (v) {
                _axes = _axes.copyWith(chill: v);
              }),
              _c2Axis('幽默自嘲感', _axes.humor, (v) {
                _axes = _axes.copyWith(humor: v);
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AtelierStyle.softCard(),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _promptLineCtrl,
                      style: const TextStyle(fontSize: 12, color: AtelierStyle.ink),
                      decoration: InputDecoration(
                        hintText: '一句话灵感（如：爱下雨天煮关东煮）',
                        hintStyle: const TextStyle(
                          fontSize: 11.5,
                          color: AtelierStyle.faint,
                        ),
                        isDense: true,
                        filled: true,
                        fillColor: AtelierStyle.box,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _suggesting ? null : _suggestSoul,
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AtelierStyle.ice,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _suggesting ? '扩写中…' : '✦ AI 扩写',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AtelierStyle.azure,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AtelierStyle.box,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _bio.isEmpty
                          ? '点击「✦ AI 扩写」自动生成灵魂小传、性格特质与口癖'
                          : _bio,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AtelierStyle.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final cp in _catchphrases)
                          GestureDetector(
                            onTap: () =>
                                setState(() => _catchphrases.remove(cp)),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '「$cp」 ×',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AtelierStyle.azure,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _c2Axis(String label, int val, void Function(int) onAssign) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AtelierStyle.ink,
                ),
              ),
              Text(
                '$val',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AtelierStyle.azure,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          PlasmaSlider(
            value: val.toDouble(),
            min: 0,
            max: 100,
            divisions: 20,
            onChanged: (v) => setState(() => onAssign(v.round())),
          ),
        ],
      ),
    );
  }

  Widget _buildC3Portrait() {
    final cats = _outfitCats.isNotEmpty
        ? _outfitCats
        : const [
            MediaLibraryCategory(name: '春', count: 0),
            MediaLibraryCategory(name: '夏', count: 0),
            MediaLibraryCategory(name: '秋', count: 0),
            MediaLibraryCategory(name: '冬', count: 0),
          ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AtelierStyle.softCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 3-tab segmented switch
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AtelierStyle.dial,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                for (final (k, t) in [
                  ('library', 'AI 人物/衣库'),
                  ('upload', '上传照片'),
                  ('ai', 'AI 生成'),
                ])
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        AppHaptics.l1();
                        setState(() => _visualTab = k);
                      },
                      child: Container(
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _visualTab == k
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: _visualTab == k
                              ? const [
                                  BoxShadow(
                                    color: Color(0x0F000000),
                                    blurRadius: 4,
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          t,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _visualTab == k
                                ? AtelierStyle.ink
                                : AtelierStyle.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_visualTab == 'library') ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (k, label, accentBlue) in [
                    (
                      'face',
                      '人物·正脸 (${_portraitPresets.length + _remoteRefs.length})',
                      false,
                    ),
                    ('styling', '人物·造型 (${_remoteRefs.length})', false),
                    ('outfits', '选衣服 (${_remoteOutfits.length})', true),
                  ])
                    GestureDetector(
                      onTap: () {
                        AppHaptics.l1();
                        setState(() => _galleryMode = k);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _galleryMode == k
                              ? (accentBlue
                                  ? AtelierStyle.azure
                                  : AtelierStyle.ink)
                              : (accentBlue
                                  ? AtelierStyle.ice
                                  : AtelierStyle.dial),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _galleryMode == k
                                ? Colors.white
                                : (accentBlue
                                    ? AtelierStyle.azure
                                    : AtelierStyle.muted),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (_galleryMode == 'outfits') ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final c in cats)
                      GestureDetector(
                        onTap: () => _loadOutfitCat(
                          _activeOutfitCat == c.name ? '' : c.name,
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _activeOutfitCat == c.name
                                ? AtelierStyle.ink
                                : AtelierStyle.box,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            c.name,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _activeOutfitCat == c.name
                                  ? Colors.white
                                  : AtelierStyle.muted,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (_remoteOutfits.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    '暂无衣服库推荐，请切换季节或在创建后于衣橱管理添加',
                    style: TextStyle(fontSize: 11.5, color: AtelierStyle.muted),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: math.min(6, _remoteOutfits.length),
                  itemBuilder: (_, idx) {
                    final o = _remoteOutfits[idx];
                    final sel = _selectedOutfit?.id == o.id;
                    return GestureDetector(
                      onTap: () {
                        AppHaptics.l1();
                        setState(() => _selectedOutfit = sel ? null : o);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AtelierStyle.box,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: sel ? AtelierStyle.skyMid : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  color: Colors.white,
                                  width: double.infinity,
                                  child: AppNetworkImage(
                                    url: o.thumbUrl.isNotEmpty
                                        ? o.thumbUrl
                                        : o.imageUrl,
                                    fit: BoxFit.contain,
                                    fallback: Image.asset(
                                      'assets/prototype/wardrobe_knit.png',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Text(
                                sel ? '✓ 已搭' : o.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ] else ...[
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.78,
                children: [
                  for (final p in _portraitPresets)
                    GestureDetector(
                      onTap: () {
                        AppHaptics.l1();
                        setState(() {
                          _presetId = p.id;
                          _presetPoster = p.poster;
                          _presetVideo = p.video;
                          _avatarRefId = null;
                          _avatarBytes = null;
                        });
                        _syncVideo(p.video);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _presetId == p.id && _avatarRefId == null
                                ? AtelierStyle.skyMid
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Expanded(
                              child: Image.asset(
                                p.poster,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter,
                              ),
                            ),
                            Container(
                              width: double.infinity,
                              color: AtelierStyle.box,
                              padding: const EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 4,
                              ),
                              child: Text(
                                '▶ ${p.label}',
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _openFullPortraitPicker,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AtelierStyle.dial,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _avatarRefId != null
                        ? '✓ 已选 AI 人物库参考（点击更换）'
                        : '浏览更多 AI 人物库 (${_remoteRefs.length})',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AtelierStyle.ink,
                    ),
                  ),
                ),
              ),
            ],
          ] else if (_visualTab == 'upload') ...[
            GestureDetector(
              onTap: () => _pickLocalImage(
                onPicked: (bytes, mime) {
                  setState(() {
                    _avatarBytes = bytes;
                    _avatarMime = mime;
                    _avatarRefId = null;
                  });
                  showMistToast(context, '已载入自定义照片并同步到顶部天幕');
                },
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AtelierStyle.box,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFCBD5E1),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      _avatarBytes == null ? '点击选取参考照片' : '✓ 已选取自定义照片（点击更换）',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AtelierStyle.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '支持正脸半身照，立即同步到顶部镜头天幕',
                      style: TextStyle(fontSize: 11, color: AtelierStyle.muted),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            TextField(
              controller: _appearanceCtrl,
              maxLines: 3,
              style: const TextStyle(fontSize: 12.5, color: AtelierStyle.ink),
              decoration: InputDecoration(
                hintText: '描述外貌特征（如：齐肩黑发、戴细框眼镜、穿米色针织衫）',
                hintStyle: const TextStyle(
                  fontSize: 12,
                  color: AtelierStyle.faint,
                ),
                filled: true,
                fillColor: AtelierStyle.box,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => showMistToast(context, '外观提示已保存，唤醒后自动渲染定妆'),
              child: Container(
                width: double.infinity,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: AtelierStyle.ctaBlue,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '生成动态定妆预览',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AtelierStyle.obsidian,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: AtelierStyle.line),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '自动生成 4 张情感照',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AtelierStyle.ink,
                    ),
                  ),
                  Text(
                    '生成日常、笑场、吐槽、委屈四套锚点',
                    style: TextStyle(fontSize: 11, color: AtelierStyle.muted),
                  ),
                ],
              ),
              AtelierToggle(
                value: _autoExpr,
                onChanged: (v) => setState(() => _autoExpr = v),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildC4Voice() {
    final list = _voices.isNotEmpty
        ? _voices
        : [
            for (final v in atelierVoices)
              VoiceCatalogItem(
                voiceId: v.id,
                name: '${v.id} · ${v.desc}',
                recommended: v.rec.contains(_archetype),
                styleTags: [v.desc],
              ),
          ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AtelierStyle.softCard(),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                for (final v in list)
                  Builder(builder: (_) {
                    final sel = v.voiceId == _voiceId;
                    final preset = atelierVoiceFor(v.voiceId);
                    final rec = v.recommended || preset.rec.contains(_archetype);
                    final desc = preset.desc;
                    return GestureDetector(
                      onTap: () {
                        AppHaptics.l1();
                        setState(() => _voiceId = v.voiceId);
                        _previewVoice(v.voiceId);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: sel ? AtelierStyle.ink : AtelierStyle.box,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  v.voiceId,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: sel ? Colors.white : AtelierStyle.ink,
                                  ),
                                ),
                                if (rec) ...[
                                  const SizedBox(width: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AtelierStyle.sky,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Text(
                                      '推荐',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: AtelierStyle.obsidian,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            Text(
                              desc,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: sel
                                    ? AtelierStyle.faint
                                    : AtelierStyle.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '语速调节',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
              Text(
                '${_voiceSpeed.toStringAsFixed(2)}x',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: AtelierStyle.azure,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          PlasmaSlider(
            value: _voiceSpeed,
            min: 0.75,
            max: 1.35,
            divisions: 12,
            onChanged: (v) => setState(() => _voiceSpeed = v),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '音高微调',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
              Text(
                '${_voicePitch >= 0 ? '+' : ''}${_voicePitch.toStringAsFixed(1)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: AtelierStyle.azure,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          PlasmaSlider(
            value: _voicePitch,
            min: -4,
            max: 4,
            divisions: 16,
            onChanged: (v) => setState(() => _voicePitch = v),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _previewVoice(_voiceId),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AtelierStyle.ice,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '专属试音台词',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AtelierStyle.azure,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '「哈喽，我是${_nameCtrl.text.trim().isEmpty ? '你的新伙伴' : _nameCtrl.text.trim()}，今天也在${_cityCtrl.text}准备开拍啦。」',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AtelierStyle.obsidian,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AtelierStyle.ink,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      size: 18,
                      color: Colors.white,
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

  Widget _buildC5World() {
    final arch = atelierArchetypeFor(_archetype);
    final summaryRows = [
      (
        1,
        '身份档案',
        '${_nameCtrl.text.trim().isEmpty ? '未命名' : _nameCtrl.text.trim()} · ${_cityCtrl.text} · $_job',
      ),
      (2, '灵魂原型', '${arch.name} · ${_catchphrases.take(2).join(' / ')}'),
      (
        3,
        '视觉形象',
        _autoExpr ? '已锁定 + 自动生成 4 张情感照' : '已锁定主形象',
      ),
      (4, '声线参数', '$_voiceId · ${_voiceSpeed.toStringAsFixed(2)}x'),
    ];

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: AtelierStyle.softCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '伴侣动物（可选）',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AtelierStyle.ink,
                        ),
                      ),
                      Text(
                        '可做空镜主角与日常互动线索',
                        style: TextStyle(fontSize: 11, color: AtelierStyle.muted),
                      ),
                    ],
                  ),
                  AtelierToggle(
                    value: _hasPet,
                    onChanged: (v) => setState(() => _hasPet = v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_hasPet) ...[
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: _petPhotoBytes != null
                            ? Image.memory(_petPhotoBytes!, fit: BoxFit.cover)
                            : Image.asset(_petImgAsset, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _petNameCtrl,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          hintText: '宠物昵称',
                          isDense: true,
                          filled: true,
                          fillColor: AtelierStyle.box,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final p in _petPresets) ...[
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            AppHaptics.l1();
                            setState(() {
                              _petBreed = p.$1;
                              _petImgAsset = p.$2;
                              _petPhotoBytes = null;
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _petBreed == p.$1 && _petPhotoBytes == null
                                    ? AtelierStyle.skyMid
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                Image.asset(
                                  p.$2,
                                  height: 52,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                                Container(
                                  width: double.infinity,
                                  color: AtelierStyle.box,
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Text(
                                    p.$1,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _pickLocalImage(
                          onPicked: (bytes, mime) {
                            setState(() {
                              _petPhotoBytes = bytes;
                              _petPhotoMime = mime;
                            });
                            showMistToast(context, '已上传自定义宠物照片');
                          },
                        ),
                        child: Container(
                          height: 74,
                          decoration: BoxDecoration(
                            color: AtelierStyle.box,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFCBD5E1),
                              width: 1.5,
                            ),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '+',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AtelierStyle.azure,
                                ),
                              ),
                              Text(
                                '上传宠物',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AtelierStyle.azure,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AtelierStyle.box,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    '已关闭伴侣动物，将以单人独居日常为主视角',
                    style: TextStyle(fontSize: 11.5, color: AtelierStyle.muted),
                  ),
                ),

              const SizedBox(height: 14),
              const Divider(height: 1, color: AtelierStyle.line),
              const SizedBox(height: 10),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '常驻房间场景',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AtelierStyle.ink,
                    ),
                  ),
                  Text(
                    '选默认示例或上传你的房间',
                    style: TextStyle(fontSize: 10.5, color: AtelierStyle.muted),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.55,
                children: [
                  for (final r in _roomPresets)
                    GestureDetector(
                      onTap: () {
                        AppHaptics.l1();
                        setState(() {
                          _roomStyle = r.$1;
                          _roomImgAsset = r.$2;
                          _roomPhotoBytes = null;
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _roomStyle == r.$1 && _roomPhotoBytes == null
                                ? AtelierStyle.skyMid
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Expanded(
                              child: Image.asset(
                                r.$2,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Container(
                              width: double.infinity,
                              color: AtelierStyle.box,
                              padding: const EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 8,
                              ),
                              child: Text(
                                r.$1,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  GestureDetector(
                    onTap: () => _pickLocalImage(
                      onPicked: (bytes, mime) {
                        setState(() {
                          _roomPhotoBytes = bytes;
                          _roomPhotoMime = mime;
                          _roomStyle = '自定义房间';
                        });
                        showMistToast(context, '已上传自定义房间场景');
                      },
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _roomPhotoBytes != null
                            ? AtelierStyle.ice.withValues(alpha: 0.45)
                            : AtelierStyle.box,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _roomPhotoBytes != null
                              ? AtelierStyle.skyMid
                              : const Color(0xFFCBD5E1),
                          width: 1.5,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _roomPhotoBytes != null
                          ? Column(
                              children: [
                                Expanded(
                                  child: Image.memory(
                                    _roomPhotoBytes!,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Container(
                                  width: double.infinity,
                                  color: AtelierStyle.ice,
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: const Text(
                                    '✓ 自定义房间',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AtelierStyle.azure,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '+',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AtelierStyle.azure,
                                  ),
                                ),
                                Text(
                                  '上传我的房间',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AtelierStyle.azure,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Summary card with step jump links
        Container(
          decoration: AtelierStyle.softCard(),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < summaryRows.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AtelierStyle.line),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _goStep(summaryRows[i].$1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          summaryRows[i].$2,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AtelierStyle.muted,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Flexible(
                                child: Text(
                                  summaryRows[i].$3,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AtelierStyle.ink,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                '修改 ›',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AtelierStyle.azure,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildC6Overlay(EdgeInsets pad) {
    final name =
        _nameCtrl.text.trim().isEmpty ? '新伙伴' : _nameCtrl.text.trim();
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 36 + pad.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'CHARACTER AWAKENING',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.6,
              color: AtelierStyle.sky,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _created != null ? '「$name」已就绪' : '正在唤醒「$name」…',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _errorText ?? _statusText,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: _errorText != null
                  ? Colors.redAccent
                  : Colors.white.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 16),
          // 2px slim glowing progress track
          Container(
            width: double.infinity,
            height: 2,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: _progress.clamp(0.05, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AtelierStyle.sky, Colors.white],
                  ),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(color: AtelierStyle.sky, blurRadius: 10),
                  ],
                ),
              ),
            ),
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 20),
            GestureDetector(
              onTap: _runAwakening,
              child: Container(
                width: double.infinity,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '重试唤醒',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0B0D11),
                  ),
                ),
              ),
            ),
          ] else if (_created != null) ...[
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () {
                Navigator.of(context).pop();
                widget.onDone(_created!, goToShoot: false);
              },
              child: Container(
                width: double.infinity,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x57000000),
                      blurRadius: 28,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: const Text(
                  '进入角色工坊',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0B0D11),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () {
                Navigator.of(context).pop();
                widget.onDone(_created!, goToShoot: true);
              },
              child: Container(
                width: double.infinity,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                ),
                child: const Text(
                  '拍第一条 Vlog',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
