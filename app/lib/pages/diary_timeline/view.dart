import 'package:ai_vlog_app/widgets/common/app_refresh_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';
import 'package:ai_vlog_app/widgets/common/app_skeleton.dart';
import 'package:ai_vlog_app/widgets/common/tactile_button.dart';
import 'package:ai_vlog_app/widgets/business/diary_ledger.dart';
import 'package:ai_vlog_app/media/diary_media.dart';
import 'package:ai_vlog_app/router/app_routes.dart';
import 'package:ai_vlog_app/pages/diary_timeline/controller.dart';

class DiaryTimelineView extends StatefulWidget {
  const DiaryTimelineView({
    super.key,
    required this.viewModel,
    required this.characterId,
    this.character,
    this.onCommit,
  });
  final DiaryTimelineController viewModel;
  final String? characterId;
  final CharacterDetail? character;
  final Future<void> Function(DiaryEntry)? onCommit;

  @override
  State<DiaryTimelineView> createState() => _DiaryTimelineViewState();
}

class _DiaryTimelineViewState extends State<DiaryTimelineView> {
  final _search = TextEditingController();
  bool _videoOnly = false;
  bool? _committed;

  void _resetFilters() {
    _search.clear();
    _videoOnly = false;
    _committed = null;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _ensureLoaded();
  }

  @override
  void didUpdateWidget(DiaryTimelineView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.characterId != widget.characterId) _resetFilters();
    if (oldWidget.characterId != widget.characterId ||
        oldWidget.viewModel != widget.viewModel) {
      _ensureLoaded();
    }
  }

  void _ensureLoaded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = widget.characterId;
      if (id != null && widget.viewModel.characterId != id) {
        widget.viewModel.loadEntries(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final id = widget.characterId;
    final character = widget.character?.id == id ? widget.character : null;
    return SafeArea(
      child: BlocBuilder<DiaryTimelineController, DiaryTimelineState>(
        bloc: vm,
        builder: (context, _) {
          final allEntries = id != null && id == vm.characterId
              ? vm.entries
              : const <DiaryEntry>[];
          final loading =
              id != null &&
              (id != vm.characterId || (vm.isLoading && allEntries.isEmpty));
          final error = id != null && id == vm.characterId
              ? vm.errorMessage
              : null;
          final query = _search.text.trim().toLowerCase();
          final day = RegExp(r'^(?:day\s*|第\s*)?(\d+)\s*(?:天)?$')
              .firstMatch(query)
              ?.group(1);
          final dayIndex = int.tryParse(day ?? '');
          final dateQuery = query.replaceAll(RegExp(r'[./]'), '-');
          final entries = allEntries
              .where((entry) {
                if (_videoOnly && diaryVideoUri(entry.videoUrl) == null) {
                  return false;
                }
                if (_committed != null &&
                    (entry.status == 'committed') != _committed) {
                  return false;
                }
                return query.isEmpty ||
                    entry.title.toLowerCase().contains(query) ||
                    entry.entryDate.contains(dateQuery) ||
                    entry.dayIndex == dayIndex;
              })
              .toList(growable: false);
          Widget body(ScrollPhysics physics) => CustomScrollView(
            key: PageStorageKey('diary-$id'),
            physics: physics,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              character == null
                                  ? '角色连载'
                                  : '${character.name}的连载',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTokens.muted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              '日记',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTokens.ink,
                                fontSize: 24,
                              ),
                            ),
                          ],
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppTokens.ice,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          child: Text(
                            loading ? '… 篇' : '${entries.length} 篇',
                            style: const TextStyle(
                              color: AppTokens.azure,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (allEntries.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _search,
                          textInputAction: TextInputAction.search,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: '搜索标题、日期或 Day 3',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _search.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: '清除搜索',
                                    onPressed: () => setState(_search.clear),
                                    icon: const Icon(Icons.close),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          children: [
                            FilterChip(
                              label: const Text('有成片'),
                              selected: _videoOnly,
                              onSelected: (value) =>
                                  setState(() => _videoOnly = value),
                            ),
                            for (final committed in [false, true])
                              FilterChip(
                                label: Text(committed ? '已写入记忆' : '待写入'),
                                selected: _committed == committed,
                                onSelected: (value) => setState(
                                  () => _committed = value ? committed : null,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              if (allEntries.isNotEmpty && entries.isEmpty)
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      const Text('没有符合条件的日记'),
                      TextButton(
                        onPressed: () => setState(_resetFilters),
                        child: const Text('清除搜索和筛选'),
                      ),
                    ],
                  ),
                ),
              if (error != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Column(
                      children: [
                        Text(error),
                        const SizedBox(height: 8),
                        TactileButton(
                          label: '重新加载',
                          dark: true,
                          onTap: () => vm.loadEntries(id!),
                        ),
                      ],
                    ),
                  ),
                ),
              if (loading || entries.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: loading ? 3 : entries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (loading) {
                        return const AppSkeleton(
                          label: '日记加载中',
                          child: _TimelineSkeleton(),
                        );
                      }
                      final entry = entries[index];
                      return _EntryCard(
                        portrait: character?.name == '林小夏',
                        avatarUrl: character?.avatarUrl,
                        entry: entry,
                        onTap: () {
                          AppHaptics.l2();
                          PlayerRoute(
                            entryId: entry.id,
                            $extra: (
                              onCommit: widget.onCommit == null
                                  ? null
                                  : () => widget.onCommit!(entry),
                              entry: entry,
                              character: character,
                            ),
                          ).push<void>(context);
                        },
                      );
                    },
                  ),
                ),
              if (!loading && error == null && allEntries.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 64, 28, 0),
                    child: Column(
                      children: [
                        const Icon(
                          LucideIcons.bookOpen,
                          color: AppTokens.azure,
                          size: 32,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          id == null ? '请先选择角色' : '还没有日记视频，去「拍摄」给角色写第一条碎碎念吧。',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppTokens.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 110)),
            ],
          );
          return id == null
              ? body(const AlwaysScrollableScrollPhysics())
              : AppRefreshView(
                  onRefresh: () => vm.loadEntries(id),
                  builder: body,
                );
        },
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entry,
    required this.portrait,
    this.avatarUrl,
    required this.onTap,
  });
  final bool portrait;
  final String? avatarUrl;
  final DiaryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final videoAvailable = diaryVideoUri(entry.videoUrl) != null;
    final coverUrl = resolveApiUrl(entry.coverImageUrl) != null
        ? entry.coverImageUrl
        : resolveApiUrl(avatarUrl) != null
        ? avatarUrl
        : null;
    final fallbackCover = Image.asset(
      portrait
          ? 'assets/prototype/linxiaoxia.jpg'
          : 'assets/prototype/mood_desk.png',
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [AppTokens.shadow],
      ),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 64,
                    height: 108,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        coverUrl != null
                            ? AppNetworkImage(
                                url: coverUrl,
                                fit: BoxFit.cover,
                                fallback: fallbackCover,
                              )
                            : fallbackCover,
                        Center(
                          child: CircleAvatar(
                            radius: 15,
                            backgroundColor: Colors.black54,
                            child: Icon(
                              videoAvailable
                                  ? LucideIcons.play
                                  : LucideIcons.bookOpen,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        runSpacing: 3,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Day ${entry.dayIndex} · ${entry.entryDate.length == 10 ? entry.entryDate.substring(5).replaceAll('-', '.') : entry.entryDate}',
                            style: const TextStyle(
                              color: AppTokens.muted,
                              fontSize: 12,
                            ),
                          ),
                          DiaryStatusChip(entry.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        entry.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTokens.ink,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${entry.totalDurationSec.toStringAsFixed(0)}s · ${entry.shots.length} 镜',
                        style: const TextStyle(
                          color: AppTokens.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelineSkeleton extends StatelessWidget {
  const _TimelineSkeleton();
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
    ),
    child: const Padding(
      padding: EdgeInsets.all(12),
      child: Row(
        children: [
          Bone(width: 64, height: 108),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Bone(width: 88, height: 12),
                SizedBox(height: 10),
                Bone(width: double.infinity, height: 16),
                SizedBox(height: 10),
                Bone(width: 68, height: 12),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
