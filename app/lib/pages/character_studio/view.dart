import 'package:ai_vlog_app/widgets/common/app_refresh_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/media/diary_media.dart';
import 'package:ai_vlog_app/media/voice_preview_player.dart';
import 'package:ai_vlog_app/widgets/business/asset_library_picker.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/expression_atelier_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/voice_studio_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/widgets/business/character_ip_card_sheet.dart';
import 'package:ai_vlog_app/widgets/business/persona_editor_sheet.dart';
import 'package:ai_vlog_app/widgets/business/server_config_sheet.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';
import 'package:ai_vlog_app/widgets/common/app_skeleton.dart';
import 'package:ai_vlog_app/widgets/common/tactile_button.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';

part 'widgets/studio_archives.dart';
part 'widgets/studio_archive_modal.dart';
part 'widgets/studio_loop_deck.dart';
part 'widgets/studio_skeleton.dart';

const _muted = Color(0xff6b7280);
const _inset = EdgeInsets.symmetric(horizontal: 20);

class CharacterStudioView extends StatelessWidget {
  const CharacterStudioView({
    super.key,
    required this.viewModel,
    required this.onCharacterChanged,
    required this.onShoot,
    required this.onHatch,
    this.entries = const [],
  });

  final CharacterStudioController viewModel;
  final VoidCallback onCharacterChanged;
  final ValueChanged<bool> onShoot;
  final VoidCallback onHatch;
  final List<DiaryEntry> entries;

  @override
  Widget build(BuildContext context) {
    Future<void> refresh() async {
      await viewModel.loadInitial();
      if (context.mounted && viewModel.errorMessage == null) {
        onCharacterChanged();
      }
    }

    return BlocBuilder<CharacterStudioController, CharacterStudioState>(
      bloc: viewModel,
      builder: (context, _) {
        final c = viewModel.activeCharacter;
        final history = entries.where((e) => e.characterId == c?.id).toList()
          ..sort((a, b) => b.dayIndex.compareTo(a.dayIndex));
        // Leave breathing room below the fixed 50 dp toolbar, including on
        // devices with a taller status bar or display cutout.
        final top = math.max(104.0, MediaQuery.paddingOf(context).top + 70);
        return AppRefreshView(
          onRefresh: refresh,
          topInset: top,
          builder: (physics) => ListView(
            key: PageStorageKey('studio-${c?.id}'),
            physics: physics,
            padding: EdgeInsets.only(
              top: top,
              bottom: 110 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              if (viewModel.errorMessage != null)
                Padding(
                  padding: _inset,
                  child: Column(
                    children: [
                      const Icon(LucideIcons.cloudOff, color: _muted),
                      const SizedBox(height: 8),
                      Text(
                        viewModel.errorMessage!,
                        textAlign: TextAlign.center,
                      ),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: viewModel.isLoading ? null : refresh,
                            child: const Text('重试连接'),
                          ),
                          TextButton(
                            onPressed: viewModel.isLoading
                                ? null
                                : () => showServerConfigSheet(
                                    context,
                                    onSaved: refresh,
                                  ),
                            child: const Text('配置后端地址'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (c != null) ...[
                _StudioHero(
                  character: c,
                  viewModel: viewModel,
                  onEditAvatar: () => _pickCharacterAvatar(context, viewModel),
                  onOpenMood: () => _openArchive(
                    context,
                    _moodArchive(c),
                    viewModel: viewModel,
                  ),
                ),
                Padding(
                  padding: _inset,
                  child: Row(
                    children: [
                      Expanded(
                        child: TactileButton(
                          label: '拍今日 Vlog',
                          icon: LucideIcons.video,
                          dark: false,
                          onTap: () => onShoot(false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TactileButton(
                          label: 'AI 提案',
                          icon: LucideIcons.sparkles,
                          dark: true,
                          onTap: () => onShoot(true),
                        ),
                      ),
                    ],
                  ),
                ),
                const _SectionHeading('今日档案', '左滑查看更多'),
                _ArchiveRail(
                  character: c,
                  entries: history,
                  viewModel: viewModel,
                ),
                _SectionHeading('待续线索', c.openLoops.length > 1 ? '左右滑动翻阅' : ''),
                Padding(
                  padding: _inset,
                  child: _LoopDeck(
                    key: ValueKey(c.id),
                    character: c,
                    entries: history,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Text(
                    '连续性记忆引擎已同步 · v${c.diaryVersion}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: _muted),
                  ),
                ),
              ] else if (viewModel.isLoading) ...[
                const _StudioSkeleton(),
              ] else if (viewModel.errorMessage == null)
                Padding(
                  padding: _inset,
                  child: Column(
                    children: [
                      const Icon(
                        LucideIcons.sparkles,
                        size: 36,
                        color: AppTokens.azure,
                      ),
                      const SizedBox(height: 16),
                      const Text('从第一位数字角色开始'),
                      const SizedBox(height: 14),
                      TactileButton(
                        label: '孵化新角色',
                        dark: false,
                        onTap: onHatch,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

Future<void> _pickCharacterAvatar(
  BuildContext context,
  CharacterStudioController vm,
) async {
  final picked = await showAssetLibraryPickerSheet(
    context,
    title: '更换主理人形象参考图',
    loader: vm.repository.listCharacterRefs,
    categoryLabels: const {'face': '人脸参考', 'styling': '造型参考'},
    onUploadLocal: (bytes, mime) async {
      final updated = await vm.uploadAvatar(bytes, mime);
      if (updated == null) {
        throw StateError(vm.errorMessage ?? '头像上传失败');
      }
      if (context.mounted) showMistToast(context, '主理人头像已更新');
    },
  );
  if (picked == null || !context.mounted) return;
  final updated = await vm.setAvatarFromLibrary(picked.id);
  if (context.mounted) {
    showMistToast(context, updated != null ? '主理人头像已更新' : '更新失败，请重试');
  }
}

class _StudioHero extends StatefulWidget {
  const _StudioHero({
    required this.character,
    required this.viewModel,
    required this.onEditAvatar,
    required this.onOpenMood,
  });
  final CharacterDetail character;
  final CharacterStudioController viewModel;
  final VoidCallback onEditAvatar;
  final VoidCallback onOpenMood;

  @override
  State<_StudioHero> createState() => _StudioHeroState();
}

class _StudioHeroState extends State<_StudioHero> {
  final VoicePreviewPlayer _greetPlayer = VoicePreviewPlayer();
  bool _greetingBusy = false;

  @override
  void dispose() {
    _greetPlayer.dispose();
    super.dispose();
  }

  Future<void> _playGreeting(CharacterDetail c) async {
    if (_greetingBusy) return;
    setState(() => _greetingBusy = true);
    try {
      final phrase = c.catchphrases.isNotEmpty ? c.catchphrases.first : '怎么说呢';
      final text = c.physicalMood.trim().isNotEmpty
          ? '$phrase，我是${c.name}。今天${c.city}${c.weather}，${c.physicalMood}。'
          : '$phrase，我是${c.name}，今天在${c.city}跟你打个招呼。';
      final res = await widget.viewModel.repository.previewVoice(
        voiceId: c.voiceId,
        text: text,
        emotion: c.preferredExpressionKey,
        params: c.voiceParams,
        characterId: c.id,
      );
      if (!mounted) return;
      await _greetPlayer.playUrl(res.audioUrl, speed: c.voiceParams.speed);
    } catch (_) {
      if (mounted) showMistToast(context, '暂无法试听语音');
    } finally {
      if (mounted) setState(() => _greetingBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.character;
    final heroUrl = c.activeHeroImageUrl;
    final mood = [
      c.weather,
      c.physicalMood,
    ].where((s) => s.isNotEmpty).join(' · ');
    final fallbackAvatar = c.name == '林小夏'
        ? Image.asset('assets/prototype/linxiaoxia.jpg', fit: BoxFit.cover)
        : ColoredBox(
            color: AppTokens.ice,
            child: Center(
              child: Text(
                c.name.characters.take(1).toString(),
                style: const TextStyle(
                  color: AppTokens.azure,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          );
    final avatar = GestureDetector(
      onTap: widget.onEditAvatar,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [AppTokens.shadow],
            ),
            clipBehavior: Clip.antiAlias,
            child: resolveApiUrl(heroUrl) != null
                ? AppNetworkImage(
                    url: heroUrl!,
                    fit: BoxFit.cover,
                    fallback: fallbackAvatar,
                  )
                : fallbackAvatar,
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xffe5e7eb)),
              ),
              child: const Icon(
                LucideIcons.pencil,
                size: 10.5,
                color: AppTokens.ink,
              ),
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: avatar),
          const SizedBox(height: 8),
          Text(
            [
              c.name,
              '${c.city} ${c.temperatureC}°',
            ].where((s) => s.isNotEmpty).join(' · '),
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12.5),
          ),
          if (c.occupation.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              c.occupation,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _muted,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 360),
            transitionBuilder: (child, animation) => AnimatedBuilder(
              animation: animation,
              child: child,
              builder: (context, child) => Opacity(
                opacity: animation.value,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, .0015)
                    ..rotateX((1 - animation.value) * math.pi / 2),
                  child: child,
                ),
              ),
            ),
            child: Text(
              'Day ${c.currentDayIndex}',
              key: ValueKey(c.currentDayIndex),
              style: const TextStyle(
                color: AppTokens.ink,
                fontSize: 48,
                height: 1.12,
                fontWeight: FontWeight.bold,
                letterSpacing: -1.45,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: Colors.white.withValues(alpha: .8),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: widget.onOpenMood,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppTokens.blue,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        mood.isEmpty ? '情绪与声线基线' : mood,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      LucideIcons.chevronRight,
                      size: 14,
                      color: _muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _StudioActionGrid(
            children: [
              _HeroAction(
                icon: LucideIcons.smile,
                label: c.expressionSheets.isEmpty
                    ? '情感定妆照'
                    : '情感照 (${c.expressionSheets.length}/4)',
                onTap: () => pushAtelierPage<void>(
                  context,
                  (_) => ExpressionAtelierPage(vm: widget.viewModel),
                ),
              ),
              _HeroAction(
                icon: LucideIcons.audioLines,
                label: _greetingBusy ? '发声中…' : '打招呼试听',
                onTap: () => _playGreeting(c),
              ),
              _HeroAction(
                icon: LucideIcons.slidersHorizontal,
                label: '声线调音',
                onTap: () => pushAtelierPage<void>(
                  context,
                  (_) => VoiceStudioPage(vm: widget.viewModel),
                ),
              ),
              _HeroAction(
                icon: LucideIcons.idCard,
                label: 'IP档案卡',
                onTap: () => showCharacterIpCardSheet(
                  context,
                  character: c,
                  vm: widget.viewModel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StudioActionGrid extends StatelessWidget {
  const _StudioActionGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: .78),
    borderRadius: BorderRadius.circular(16),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            constraints.maxWidth >=
                MediaQuery.textScalerOf(context).scale(12) * 24
            ? 4
            : 2;
        return Wrap(
          children: [
            for (final child in children)
              SizedBox(width: constraints.maxWidth / columns, child: child),
          ],
        );
      },
    ),
  );
}

class _HeroAction extends StatelessWidget {
  const _HeroAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: () {
      AppHaptics.l1();
      onTap();
    },
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppTokens.azure),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppTokens.ink,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title, this.hint);
  final String title, hint;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: _muted,
            ),
          ),
        ),
        Text(hint, style: const TextStyle(fontSize: 11, color: _muted)),
      ],
    ),
  );
}
