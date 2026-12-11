import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';
import 'package:ai_vlog_app/pages/profile/view.dart';

import 'package:ai_vlog_app/router/app_routes.dart';
import 'package:ai_vlog_app/global/storage/preferences_store.dart';
import 'package:ai_vlog_app/pages/profile/controller.dart';
import 'package:ai_vlog_app/data/character/character_repository.dart';
import 'package:ai_vlog_app/data/diary_entry/diary_repository.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';

import 'controller.dart';

import 'package:ai_vlog_app/pages/character_atelier/view.dart';
import 'package:ai_vlog_app/pages/hatch_flow/view.dart';
import 'package:ai_vlog_app/pages/character_studio/view.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/pages/daily_create/view.dart';
import 'package:ai_vlog_app/pages/daily_create/controller.dart';
import 'package:ai_vlog_app/pages/diary_timeline/view.dart';
import 'package:ai_vlog_app/pages/diary_timeline/controller.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.characterRepository,
    required this.diaryRepository,
  });

  final CharacterRepository characterRepository;
  final DiaryRepository diaryRepository;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final CharacterStudioController _studioVm;
  late final DailyCreateController _dailyVm;
  late final DiaryTimelineController _timelineVm;
  late final _home = HomeController(
    _studioVm,
    _dailyVm,
    _timelineVm,
    widget.diaryRepository,
  );
  int _tabIndex = 0;
  int _draftTick = 0;
  late final _avatar = CreatorAvatar(context.read<PreferencesStore>());

  @override
  void initState() {
    super.initState();
    _studioVm = CharacterStudioController(
      repository: widget.characterRepository,
    );
    _dailyVm = DailyCreateController(repository: widget.diaryRepository);
    _timelineVm = DiaryTimelineController(repository: widget.diaryRepository);
    _avatar.restore();
    _home.initialize();
  }

  @override
  void dispose() {
    _avatar.close();
    _studioVm.close();
    _dailyVm.close();
    _timelineVm.close();
    super.dispose();
  }

  void _shoot(bool auto) {
    _dailyVm.setMode(auto ? 'auto' : 'manual');
    setState(() => _tabIndex = 2);
  }

  Future<void> _hatch(BuildContext context, {HatchDraft? draft}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => HatchFlowPage(
          viewModel: _studioVm,
          preferencesStore: context.read<PreferencesStore>(),
          initialDraft: draft,
          onDone: (_, {required bool goToShoot}) {
            _home.onCharacterChanged();
            if (mounted) {
              setState(() => _tabIndex = goToShoot ? 2 : 1);
            }
          },
        ),
      ),
    );
    if (mounted) {
      setState(() => _draftTick++);
    }
  }

  void _switcher(BuildContext ctx) {
    showMorphingSheet(
      ctx,
      title: '切换主理人',
      builder: (context, drill) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('每位数字角色拥有独立的记忆账本与环境氛围'),
          for (final c in _studioVm.characters)
            ListTile(
              leading: _person(c, 34),
              title: Text(c.name),
              subtitle: Text('${c.city} · Day ${c.currentDayIndex}'),
              trailing: c.id == _studioVm.activeCharacter?.id
                  ? const Icon(LucideIcons.circleCheck, color: AppTokens.azure, size: 20)
                  : null,
              onTap: () async {
                AppHaptics.l1();
                Navigator.pop(context);
                if (c.id == _studioVm.activeCharacter?.id) return;
                await _studioVm.selectCharacter(c.id);
                if (!mounted) return;
                if (_studioVm.activeCharacter?.id == c.id) {
                  _home.onCharacterChanged();
                } else if (ctx.mounted) {
                  showMistToast(ctx, '角色切换失败，请重试');
                }
              },
            ),
          ListTile(
            leading: const Icon(LucideIcons.circlePlus, size: 21),
            title: const Text('孵化新角色'),
            onTap: () {
              Navigator.of(context).pop();
              _hatch(ctx);
            },
          ),
        ],
      ),
    );
  }

  Widget _bar(BuildContext ctx) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Semantics(
        button: true,
        label: '个人中心',
        child: GestureDetector(
          onTap: () {
            AppHaptics.l1();
            ProfileRoute((avatar: _avatar, vm: _studioVm, onHatch: _hatch))
                .push<void>(ctx);
          },
          child: BlocBuilder<CreatorAvatar, String>(
            bloc: _avatar,
            builder: (_, v) => creatorOrb(v, 40),
          ),
        ),
      ),
      Semantics(
        label: '切换角色',
        button: true,
        child: SizedBox(
          key: const ValueKey('character-capsule'),
          width: 72,
          height: 48,
          child: Material(
            color: Colors.white,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _switcher(ctx),
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    const SizedBox(width: 14),
                    const Icon(
                      LucideIcons.users,
                      size: 19,
                      color: AppTokens.ink,
                    ),
                    const SizedBox(width: 6),
                    _CharacterDial(
                      characters: _studioVm.characters,
                      current: _studioVm.activeCharacter?.id,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<CharacterStudioController, CharacterStudioState>(
    bloc: _studioVm,
    builder: (_, _) {
      final c = _studioVm.activeCharacter;
      return AmbientMistScaffold(
        index: _tabIndex,
        onTab: (i) => setState(() => _tabIndex = i),
        tint:
            c == null ||
                _studioVm.characters.indexWhere((s) => s.id == c.id).isEven
            ? const Color(0x708accff)
            : const Color(0x668ecdba),
        toolbar: _tabIndex == 0 ? Builder(builder: _bar) : null,
        body: IndexedStack(
          index: _tabIndex,
          children: [
            TickerMode(
              enabled: _tabIndex == 0,
              child: Builder(
                builder: (ctx) =>
                    BlocBuilder<DiaryTimelineController, DiaryTimelineState>(
                      bloc: _timelineVm,
                      builder: (_, _) => CharacterStudioView(
                        viewModel: _studioVm,
                        onCharacterChanged: _home.onCharacterChanged,
                        onShoot: _shoot,
                        onHatch: () => _hatch(ctx),
                        entries: _timelineVm.entries,
                      ),
                    ),
              ),
            ),
            TickerMode(
              enabled: _tabIndex == 1,
              child: Builder(
                builder: (ctx) => CharacterAtelierView(
                  viewModel: _studioVm,
                  onCharacterChanged: _home.onCharacterChanged,
                  onOpenSwitcher: () => _switcher(ctx),
                  onHatch: () => _hatch(ctx),
                  onResumeDraft: (draft) => _hatch(ctx, draft: draft),
                  draftTick: _draftTick,
                ),
              ),
            ),
            TickerMode(
              enabled: _tabIndex == 2,
              child: DailyCreateView(
                key: ValueKey(c?.id),
                viewModel: _dailyVm,
                character: c,
                onCommitted: _home.onEntryCommitted,
              ),
            ),
            TickerMode(
              enabled: _tabIndex == 3,
              child: DiaryTimelineView(
                viewModel: _timelineVm,
                onCommit: (entry) async {
                  await _home.commitTimeline(entry);
                  if (mounted) AppHaptics.l3();
                },
                characterId: c?.id,
                character: c,
              ),
            ),
          ],
        ),
      );
    },
  );
}

Widget _person(CharacterSummary c, double size) {
  final url = c.avatarUrl;
  final fallback = c.name == '林小夏'
      ? Image.asset('assets/prototype/linxiaoxia.jpg', fit: BoxFit.cover)
      : ColoredBox(
          color: AppTokens.ice,
          child: Center(child: Text(c.name.characters.take(1).toString())),
        );
  return ClipOval(
    child: SizedBox.square(
      dimension: size,
      child: url == null || url.isEmpty
          ? fallback
          : AppNetworkImage(url: url, fit: BoxFit.cover, fallback: fallback),
    ),
  );
}

class _CharacterDial extends StatefulWidget {
  const _CharacterDial({required this.characters, required this.current});
  final List<CharacterSummary> characters;
  final String? current;
  @override
  State<_CharacterDial> createState() => _CharacterDialState();
}

class _CharacterDialState extends State<_CharacterDial>
    with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  );
  Timer? _hold;
  int _center = 0;
  bool _allowMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _allowMotion =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    _reset();
  }

  @override
  void didUpdateWidget(_CharacterDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.current != oldWidget.current ||
        widget.characters != oldWidget.characters) {
      _reset();
    }
  }

  void _reset() {
    _hold?.cancel();
    _slide.reset();
    final index = widget.characters.indexWhere((c) => c.id == widget.current);
    _center = index < 0 ? 0 : index;
    if (_allowMotion && widget.characters.length > 1) _schedule();
  }

  void _schedule() {
    _hold = Timer(const Duration(milliseconds: 1500), () async {
      try {
        await _slide.forward(from: 0).orCancel;
      } on TickerCanceled {
        return;
      }
      if (!mounted) return;
      setState(() {
        _center = (_center + 1) % widget.characters.length;
      });
      _slide.reset();
      _schedule();
    });
  }

  @override
  void dispose() {
    _hold?.cancel();
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final characters = widget.characters;
    if (characters.isEmpty) return const Icon(LucideIcons.userRound, size: 20);
    return SizedBox(
      width: 28,
      height: 48,
      child: AnimatedBuilder(
        animation: _slide,
        builder: (_, _) {
          final progress = Curves.easeInOutCubic.transform(_slide.value);
          return Stack(
            children: [
              for (int slot = -1; slot <= 2; slot++)
                if (characters.length > 1 || slot == 0)
                  _avatarAt(
                    slot - progress,
                    characters[(_center + slot) % characters.length],
                  ),
            ],
          );
        },
      ),
    );
  }

  Widget _avatarAt(double offset, CharacterSummary character) {
    final depth = offset.abs().clamp(0.0, 1.0);
    final blur = depth * 1.2;
    return Positioned(
      left: depth * 5,
      top: 13 + offset * 25,
      child: ImageFiltered(
        enabled: depth > 0,
        imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: _person(character, 22),
      ),
    );
  }
}
