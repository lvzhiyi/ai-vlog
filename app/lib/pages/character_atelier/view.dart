import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/global/storage/preferences_store.dart';
import 'package:ai_vlog_app/media/voice_preview_player.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/expression_atelier_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/holo_card_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/soul_atelier_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/voice_studio_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/wardrobe_atelier_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/world_atelier_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/pedestal_stage.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/soul_radar.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/pages/hatch_flow/view.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';

class CharacterAtelierView extends StatefulWidget {
  const CharacterAtelierView({
    super.key,
    required this.viewModel,
    required this.onCharacterChanged,
    required this.onHatch,
    required this.onOpenSwitcher,
    this.preferencesStore,
    this.onResumeDraft,
    this.draftTick = 0,
  });

  final CharacterStudioController viewModel;
  final VoidCallback onCharacterChanged;
  final VoidCallback onHatch;
  final VoidCallback onOpenSwitcher;
  final PreferencesStore? preferencesStore;
  final ValueChanged<HatchDraft>? onResumeDraft;
  final int draftTick;

  @override
  State<CharacterAtelierView> createState() => _CharacterAtelierViewState();
}

class _CharacterAtelierViewState extends State<CharacterAtelierView> {
  String _moodKey = 'neutral';
  bool _auditioning = false;
  final VoicePreviewPlayer _voicePlayer = VoicePreviewPlayer();
  HatchDraft? _draft;

  @override
  void initState() {
    super.initState();
    _loadDraft();
  }

  @override
  void didUpdateWidget(covariant CharacterAtelierView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.draftTick != widget.draftTick ||
        oldWidget.preferencesStore != widget.preferencesStore) {
      _loadDraft();
    }
  }

  PreferencesStore? _resolvePrefs() {
    if (widget.preferencesStore != null) return widget.preferencesStore;
    try {
      return context.read<PreferencesStore>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadDraft() async {
    final store = _resolvePrefs();
    if (store == null) return;
    try {
      final d = await store.readHatchDraft();
      if (mounted) setState(() => _draft = d);
    } catch (_) {}
  }

  String _formatAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return '刚刚';
    if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
    if (diff.inHours < 24) return '${diff.inHours} 小时前';
    return '${diff.inDays} 天前';
  }

  @override
  void dispose() {
    _voicePlayer.dispose();
    super.dispose();
  }

  int _completeness(CharacterDetail c) {
    var score = 46;
    if (c.bio.trim().length > 10) score += 10;
    if (c.catchphrases.length >= 3) score += 8;
    final exprCount = c.expressionSheets.length.clamp(0, 4);
    score += ((exprCount / 4) * 18).round();
    if (c.voiceRefAudioUri.trim().isNotEmpty) {
      score += 8;
    }
    if (c.pets.isNotEmpty) score += 5;
    if (c.weather.isNotEmpty) score += 5;
    return score.clamp(0, 100);
  }

  String _nextSuggestionText(CharacterDetail c) {
    if (c.voiceRefAudioUri.trim().isEmpty) return '补全声纹参考 +8%';
    if (c.expressionSheets.length < 4) return '补全情感定妆照';
    return '完善人格与衣橱';
  }

  Future<void> _auditionVoice(CharacterDetail c) async {
    AppHaptics.l1();
    setState(() => _auditioning = true);
    showMistToast(context, '正在试听 ${c.name}（${c.voiceId}）');
    try {
      final preview = await widget.viewModel.repository.previewVoice(
        voiceId: c.voiceId,
        emotion: _moodKey,
        text: '哈喽，我是${c.name}，今天也在${c.city}准备开拍啦。',
      );
      if (mounted) {
        await _voicePlayer.playUrl(preview.audioUrl, speed: c.voiceParams.speed);
      }
    } catch (_) {
    } finally {
      if (mounted) {
        Future<void>.delayed(const Duration(milliseconds: 1200), () {
          if (mounted) setState(() => _auditioning = false);
        });
      }
    }
  }

  Future<void> _openBPage(String label, WidgetBuilder builder) async {
    AppHaptics.l2();
    final saved = await pushAtelierPage<bool>(context, builder);
    if (saved == true && mounted) {
      widget.onCharacterChanged();
    }
  }

  void _openSoul() =>
      _openBPage('人格灵魂编辑', (_) => SoulAtelierPage(vm: widget.viewModel));

  void _openExpr() =>
      _openBPage('情感定妆照工坊', (_) => ExpressionAtelierPage(vm: widget.viewModel));

  void _openVoice({bool focusRef = false}) => _openBPage(
        '声线实时调音台',
        (_) => VoiceStudioPage(
          vm: widget.viewModel,
          initialMood: _moodKey,
          focusRef: focusRef,
        ),
      );

  void _openWardrobe() =>
      _openBPage('常驻衣橱管理', (_) => WardrobeAtelierPage(vm: widget.viewModel));

  void _openWorld() =>
      _openBPage('生活世界设置', (_) => WorldAtelierPage(vm: widget.viewModel));

  void _openHolo(CharacterDetail c) {
    AppHaptics.l2();
    pushAtelierPage<void>(
      context,
      (_) => HoloCardPage(character: c, mood: _moodKey),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = math.max(96.0, MediaQuery.paddingOf(context).top + 62);
    return BlocBuilder<CharacterStudioController, CharacterStudioState>(
      bloc: widget.viewModel,
      builder: (context, state) {
        final c = state.activeCharacter;
        final chars = state.characters;
        final activeIdx = c == null
            ? 0
            : chars
                .indexWhere((s) => s.id == c.id)
                .clamp(0, math.max(0, chars.length - 1));
        final mood = atelierMoods.firstWhere(
          (m) => m.key == _moodKey,
          orElse: () => atelierMoods.first,
        );
        final moodIdx = atelierMoods.indexOf(mood);

        return Stack(
          children: [
            ListView(
              padding: EdgeInsets.only(
                top: top,
                bottom: 112 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                if (c != null) ...[
                  AtelierPedestalStage(
                    characters: chars,
                    active: c,
                    moodKey: _moodKey,
                    moodLabel: mood.label,
                    moodMark: mood.mark,
                    archetypeLabel: atelierArchetypeFor(c.personaArchetype).name,
                    voiceLabel: c.voiceId,
                    isAuditioning: _auditioning,
                    sampleLine: atelierArchetypeFor(c.personaArchetype).sampleLine,
                    onSelectCharacter: (id) async {
                      await widget.viewModel.selectCharacter(id);
                      if (mounted) widget.onCharacterChanged();
                    },
                    onTapMood: _openExpr,
                    onTapArchetype: _openSoul,
                    onTapVoice: () => _openVoice(),
                  ),

                  // A2. Identity Row & 4-Way Mood Dial
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      c.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: AtelierStyle.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AtelierStyle.ice,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      'Day ${c.currentDayIndex}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AtelierStyle.azure,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${c.city} · ${c.occupation}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: AtelierStyle.muted,
                              ),
                            ),
                          ],
                        ),
                        if (c.bio.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            c.bio,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AtelierStyle.muted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        // 4-way Mood Dial
                        Container(
                          height: 44,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AtelierStyle.dial,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                          child: LayoutBuilder(
                            builder: (_, box) => Stack(
                              children: [
                                AnimatedAlign(
                                  duration: const Duration(milliseconds: 300),
                                  curve: AtelierStyle.spring,
                                  alignment: Alignment(-1.0 + (moodIdx * 2 / 3), 0),
                                  child: Container(
                                    width: box.maxWidth / 4,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(99),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x140F1C2E),
                                          blurRadius: 10,
                                          offset: Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    for (final m in atelierMoods)
                                      Expanded(
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () {
                                            AppHaptics.l1();
                                            setState(() => _moodKey = m.key);
                                          },
                                          onLongPress: () => _auditionVoice(c),
                                          child: Center(
                                            child: AtelierMarkLabel(
                                              m.mark,
                                              m.short,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: _moodKey == m.key
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                                color: _moodKey == m.key
                                                    ? AtelierStyle.ink
                                                    : AtelierStyle.muted,
                                              ),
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
                        const SizedBox(height: 6),
                        const Center(
                          child: Text(
                            '左右滑展台切角色 · 长按情绪拨盘试听声线',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AtelierStyle.faint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Optional Resume Hatch Draft Banner
                  if (_draft != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: GestureDetector(
                        onTap: () {
                          AppHaptics.l2();
                          final draft = _draft!;
                          if (widget.onResumeDraft != null) {
                            widget.onResumeDraft!(draft);
                          } else {
                            Navigator.of(context)
                                .push(
                                  MaterialPageRoute<void>(
                                    fullscreenDialog: true,
                                    builder: (_) => HatchFlowPage(
                                      viewModel: widget.viewModel,
                                      preferencesStore: _resolvePrefs(),
                                      initialDraft: draft,
                                      onDone: (_, {required bool goToShoot}) {
                                        widget.onCharacterChanged();
                                      },
                                    ),
                                  ),
                                )
                                .then((_) => _loadDraft());
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AtelierStyle.skyMid,
                              width: 1.4,
                            ),
                            boxShadow: const [AtelierStyle.softShadow],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: AtelierStyle.ice,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  LucideIcons.sparkles,
                                  size: 16,
                                  color: AtelierStyle.azure,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '继续孵化 · 第 ${_draft!.step}/5 步',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: AtelierStyle.ink,
                                      ),
                                    ),
                                    Text(
                                      _draft!.name.isNotEmpty
                                          ? '角色「${_draft!.name}」草稿待唤醒'
                                          : '已保留上次孵化设定，点击继续',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AtelierStyle.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Text(
                                '继续 ›',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AtelierStyle.azure,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // A3. Soul Completeness Ring
                  _CompletenessCard(
                    percent: _completeness(c),
                    suggestionText: _nextSuggestionText(c),
                    onTapSuggest: () {
                      if (c.voiceRefAudioUri.trim().isEmpty) {
                        _openVoice(focusRef: true);
                      } else if (c.expressionSheets.length < 4) {
                        _openExpr();
                      } else {
                        _openSoul();
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  // A4. Bento Grid (6 Module Cards)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '角色工坊模块',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AtelierStyle.muted,
                              ),
                            ),
                            Text(
                              '轻点展开精修',
                              style: TextStyle(
                                fontSize: 11,
                                color: AtelierStyle.faint,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // 1. Span-2 Soul Card
                        _BentoCard(
                          onTap: _openSoul,
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    '人格灵魂',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AtelierStyle.ink,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AtelierStyle.ice,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '${atelierArchetypeFor(c.personaArchetype).name} ›',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AtelierStyle.azure,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  SoulRadarChart(
                                    axes: c.personalityAxes,
                                    size: 108,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          atelierArchetypeFor(c.personaArchetype).tagline,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AtelierStyle.muted,
                                            height: 1.35,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            for (final cp in c.catchphrases.take(3))
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AtelierStyle.box,
                                                  borderRadius: BorderRadius.circular(99),
                                                ),
                                                child: Text(
                                                  '「$cp」',
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w500,
                                                    color: AtelierStyle.ink,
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
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        // 2-Col Row: Expressions + Voice Studio
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _BentoCard(
                                onTap: _openExpr,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          '情感定妆照',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: AtelierStyle.ink,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE6F7F2),
                                            borderRadius: BorderRadius.circular(99),
                                          ),
                                          child: Text(
                                            '${c.expressionSheets.length}/4',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF127A62),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    GridView.count(
                                      crossAxisCount: 2,
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      mainAxisSpacing: 6,
                                      crossAxisSpacing: 6,
                                      childAspectRatio: 1.25,
                                      children: [
                                        for (final m in atelierMoods)
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(10),
                                            child: AtelierPortrait.of(
                                              c,
                                              m.key,
                                              compact: true,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _BentoCard(
                                dark: true,
                                onTap: () => _openVoice(),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          '声线调音',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            c.voiceId,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w600,
                                              color: AtelierStyle.sky,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${atelierVoiceFor(c.voiceId).desc} · ${c.voiceRefAudioUri.trim().isNotEmpty ? '24kHz 已绑' : '待录声纹'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AtelierStyle.faint,
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            for (final (idx, h) in const [
                                              8.0,
                                              16.0,
                                              12.0,
                                              18.0,
                                            ].indexed)
                                              Container(
                                                width: 3,
                                                height: h,
                                                margin: const EdgeInsets.only(right: 3),
                                                decoration: BoxDecoration(
                                                  color: idx.isEven
                                                      ? AtelierStyle.sky
                                                      : AtelierStyle.skyMid,
                                                  borderRadius: BorderRadius.circular(99),
                                                ),
                                              ),
                                          ],
                                        ),
                                        GestureDetector(
                                          onTap: () => _auditionVoice(c),
                                          child: Container(
                                            width: 34,
                                            height: 34,
                                            decoration: const BoxDecoration(
                                              color: Colors.white,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.play_arrow_rounded,
                                              size: 18,
                                              color: AtelierStyle.ink,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // 2-Col Row: Wardrobe + Living World
                        Row(
                          children: [
                            Expanded(
                              child: _BentoCard(
                                onTap: _openWardrobe,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          '常驻衣橱',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: AtelierStyle.ink,
                                          ),
                                        ),
                                        Text(
                                          '${c.wardrobe.length} 件 ›',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: AtelierStyle.azure,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      height: 70,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Transform.rotate(
                                            angle: -0.1,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: Colors.white,
                                                  width: 2,
                                                ),
                                                boxShadow: const [AtelierStyle.softShadow],
                                              ),
                                              clipBehavior: Clip.antiAlias,
                                              child: SizedBox(
                                                width: 60,
                                                height: 60,
                                                child: c.wardrobe.isNotEmpty &&
                                                        c.wardrobe[0].refImageUri
                                                            .trim()
                                                            .isNotEmpty
                                                    ? AppNetworkImage(
                                                        url: c.wardrobe[0].refImageUri,
                                                        fit: BoxFit.cover,
                                                        fallback: Image.asset(
                                                          'assets/prototype/wardrobe_knit.png',
                                                          fit: BoxFit.cover,
                                                        ),
                                                      )
                                                    : Image.asset(
                                                        'assets/prototype/wardrobe_knit.png',
                                                        fit: BoxFit.cover,
                                                      ),
                                              ),
                                            ),
                                          ),
                                          Transform.translate(
                                            offset: const Offset(-6, 0),
                                            child: Transform.rotate(
                                              angle: 0.1,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  borderRadius: BorderRadius.circular(14),
                                                  border: Border.all(
                                                    color: Colors.white,
                                                    width: 2,
                                                  ),
                                                  boxShadow: const [AtelierStyle.softShadow],
                                                ),
                                                clipBehavior: Clip.antiAlias,
                                                child: SizedBox(
                                                  width: 60,
                                                  height: 60,
                                                  child: c.wardrobe.length > 1 &&
                                                          c.wardrobe[1].refImageUri
                                                              .trim()
                                                              .isNotEmpty
                                                      ? AppNetworkImage(
                                                          url: c.wardrobe[1].refImageUri,
                                                          fit: BoxFit.cover,
                                                          fallback: Image.asset(
                                                            'assets/prototype/wardrobe_mug.png',
                                                            fit: BoxFit.cover,
                                                          ),
                                                        )
                                                      : Image.asset(
                                                          'assets/prototype/wardrobe_mug.png',
                                                          fit: BoxFit.cover,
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
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _BentoCard(
                                onTap: _openWorld,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          '生活世界',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: AtelierStyle.ink,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AtelierStyle.ice,
                                            borderRadius: BorderRadius.circular(99),
                                          ),
                                          child: Text(
                                            c.weather.isEmpty ? '同步' : c.weather,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: AtelierStyle.azure,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(14),
                                          child: SizedBox(
                                            width: 54,
                                            height: 54,
                                            child: c.primaryPetImageUrl.isNotEmpty
                                                ? AppNetworkImage(
                                                    url: c.primaryPetImageUrl,
                                                    fit: BoxFit.cover,
                                                    fallback: Image.asset(
                                                      'assets/prototype/pet_cat_1.png',
                                                      fit: BoxFit.cover,
                                                    ),
                                                  )
                                                : (c.pets.isEmpty &&
                                                        c.primarySceneImageUrl.isNotEmpty)
                                                    ? AppNetworkImage(
                                                        url: c.primarySceneImageUrl,
                                                        fit: BoxFit.cover,
                                                        fallback: Image.asset(
                                                          'assets/prototype/mood_desk.png',
                                                          fit: BoxFit.cover,
                                                        ),
                                                      )
                                                    : Image.asset(
                                                        c.pets.isNotEmpty
                                                            ? 'assets/prototype/pet_cat_1.png'
                                                            : 'assets/prototype/mood_desk.png',
                                                        fit: BoxFit.cover,
                                                      ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                c.pets.isNotEmpty
                                                    ? c.pets.first.name
                                                    : '独居空间',
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: AtelierStyle.ink,
                                                ),
                                              ),
                                              Text(
                                                c.pets.isNotEmpty
                                                    ? c.pets.first.species
                                                    : c.city,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  color: AtelierStyle.muted,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                c.worldviewTags.isNotEmpty
                                                    ? c.worldviewTags.first
                                                    : '木质复古书桌',
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  color: AtelierStyle.faint,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // 6. Span-2 Holographic IP Card
                        _BentoCard(
                          dark: true,
                          holoBand: true,
                          onTap: () => _openHolo(c),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'HOLOGRAPHIC IP ARCHIVE',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        letterSpacing: 1.2,
                                        color: AtelierStyle.sky,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${c.name} · 360° 全息身份卡',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      '支持 360° 拖拽检视与双面翻转导出',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFFD1D5DB),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.25),
                                  ),
                                ),
                                child: const Text(
                                  '✦',
                                  style: TextStyle(fontSize: 15, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // A5. Recent Adjustments Timeline (`最近调整`)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '最近调整',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AtelierStyle.muted,
                              ),
                            ),
                            Text(
                              '支持一键撤销',
                              style: TextStyle(
                                fontSize: 11,
                                color: AtelierStyle.faint,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Builder(
                          builder: (_) {
                            final adjustments =
                                widget.viewModel.adjustmentsFor(c.id);
                            if (adjustments.isEmpty) {
                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                decoration: AtelierStyle.softCard(),
                                child: const Text(
                                  '暂无最近调整记录，点击上方模块精修后将同步显示在这里',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AtelierStyle.muted,
                                  ),
                                ),
                              );
                            }
                            return Container(
                              decoration: AtelierStyle.softCard(),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  for (var i = 0;
                                      i < math.min(3, adjustments.length);
                                      i++) ...[
                                    if (i > 0)
                                      const Divider(
                                        height: 1,
                                        color: AtelierStyle.line,
                                      ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  adjustments[i].text,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w500,
                                                    color: AtelierStyle.ink,
                                                  ),
                                                ),
                                                Text(
                                                  _formatAgo(
                                                    adjustments[i].createdAt,
                                                  ),
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    color: AtelierStyle.faint,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          if (adjustments[i].undoable)
                                            GestureDetector(
                                              onTap: () async {
                                                AppHaptics.l1();
                                                final adj = adjustments[i];
                                                final ok = await widget.viewModel
                                                    .undoAdjustment(
                                                  c.id,
                                                  adj.id,
                                                );
                                                if (!context.mounted) return;
                                                if (ok) {
                                                  widget.onCharacterChanged();
                                                  showMistToast(
                                                    context,
                                                    '已撤销并恢复：${adj.text}',
                                                  );
                                                } else {
                                                  showMistToast(
                                                    context,
                                                    '撤销失败，请重试',
                                                  );
                                                }
                                              },
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AtelierStyle.dial,
                                                  borderRadius:
                                                      BorderRadius.circular(999),
                                                ),
                                                child: const Text(
                                                  '撤销',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: AtelierStyle.ink,
                                                  ),
                                                ),
                                              ),
                                            )
                                          else
                                            const Text(
                                              '已记录',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                color: AtelierStyle.faint,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),

            // Fixed Top Bar
            Positioned(
              left: 20,
              right: 20,
              top: MediaQuery.paddingOf(context).top + 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Material(
                    color: Colors.white.withValues(alpha: 0.94),
                    shape: const StadiumBorder(),
                    elevation: 1,
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: widget.onOpenSwitcher,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              '角色',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${activeIdx + 1}/${math.max(1, chars.length)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AtelierStyle.muted,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              LucideIcons.chevronDown,
                              size: 14,
                              color: AtelierStyle.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Material(
                    color: AtelierStyle.ink,
                    shape: const CircleBorder(
                      side: BorderSide(color: AtelierStyle.sky, width: 1.2),
                    ),
                    elevation: 3,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        AppHaptics.l2();
                        widget.onHatch();
                      },
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          LucideIcons.plus,
                          size: 19,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CompletenessCard extends StatelessWidget {
  const _CompletenessCard({
    required this.percent,
    required this.suggestionText,
    required this.onTapSuggest,
  });
  final int percent;
  final String suggestionText;
  final VoidCallback onTapSuggest;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AtelierStyle.softCard(),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: CustomPaint(
                painter: _RingPainter(percent / 100),
                child: Center(
                  child: Text(
                    '$percent%',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'IP 灵魂完整度 $percent%',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AtelierStyle.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: onTapSuggest,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AtelierStyle.ice,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        suggestionText,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AtelierStyle.azure,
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
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 4;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = AtelierStyle.line,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = AtelierStyle.plasma,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}

class _BentoCard extends StatelessWidget {
  const _BentoCard({
    required this.child,
    required this.onTap,
    this.dark = false,
    this.holoBand = false,
  });

  final Widget child;
  final VoidCallback onTap;
  final bool dark;
  final bool holoBand;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTokens.cardRadius),
          gradient: dark
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF171A21), Color(0xFF0D0F13)],
                )
              : null,
          color: dark ? null : Colors.white,
          boxShadow: const [AtelierStyle.softShadow],
          border: Border.all(
            color: dark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.94),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (holoBand)
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 0.52,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: SweepGradient(
                          colors: [
                            AtelierStyle.sky.withValues(alpha: 0.35),
                            const Color(0x55C4B5FD),
                            const Color(0x55A7F3D0),
                            const Color(0x4AFDE68A),
                            AtelierStyle.sky.withValues(alpha: 0.35),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}
