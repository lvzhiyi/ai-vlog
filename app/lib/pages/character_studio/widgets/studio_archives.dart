part of '../view.dart';

enum _ArchiveKind { standard, mood, wardrobe, scenes, expressions, persona }

class _Archive {
  const _Archive({
    required this.title,
    required this.summary,
    required this.badge,
    required this.photos,
    required this.icon,
    required this.metrics,
    required this.details,
    this.kind = _ArchiveKind.standard,
  });
  final String title, summary, badge;
  final (String, String) photos;
  final IconData icon;
  final Map<String, String> metrics;
  final List<String> details;
  final _ArchiveKind kind;
}

const _deskPhotos = ('mood_desk.png', 'mood_rain.png');
List<Map> _records(dynamic value) =>
    value is List ? value.whereType<Map>().toList() : [];
List<String> _strings(dynamic value) => value is List
    ? value.whereType<String>().where((s) => s.trim().isNotEmpty).toList()
    : [];
String _join(Iterable<String> values) =>
    values.where((s) => s.trim().isNotEmpty).join(' · ');

_Archive _moodArchive(CharacterDetail c) => _Archive(
  kind: _ArchiveKind.mood,
  title: '情绪与声线基线',
  summary: _join([c.weather, c.physicalMood]),
  badge: '声线 ${c.voiceId}',
  photos: _deskPhotos,
  icon: LucideIcons.audioLines,
  metrics: {'常驻城市': c.city, '气温': '${c.temperatureC}°', '声线': c.voiceId},
  details: [
    c.physicalMood,
    _join([c.currentDate, c.weather]),
    if (c.coreProfile['speech_habits'] case {'tone_style': final String tone})
      tone,
  ],
);

List<_Archive> _profileArchives(CharacterDetail c) {
  final wardrobe = c.wardrobe;
  final profile = c.coreProfile;
  final habits = profile['speech_habits'];
  final phrases = _strings(habits is Map ? habits['catchphrases'] : null);
  final traits = _strings(profile['personality_traits']);
  final anchors = profile['visual_anchors'];
  final rooms = _records(anchors is Map ? anchors['home_scenes'] : null);
  final memory = c.continuityState['episodic_memory'];
  final milestones = _records(memory is Map ? memory['milestones'] : null);
  final recent = _records(memory is Map ? memory['recent_days'] : null);

  final wardrobePhotos = wardrobe
      .map((w) => w.refImageUri)
      .where((uri) => resolveApiUrl(uri) != null)
      .toList();
  final scenePhotos = rooms
      .map((r) => '${r['ref_image_uri'] ?? ''}')
      .where((uri) => resolveApiUrl(uri) != null)
      .toList();

  final exprPhotos = c.expressionSheets.values
      .map((e) => e.imageUrl)
      .where((uri) => resolveApiUrl(uri) != null)
      .toList();

  return [
    _Archive(
      kind: _ArchiveKind.expressions,
      title: '喜怒哀乐情感照',
      summary: c.expressionSheets.isEmpty
          ? '点击生成 4 张同脸情绪定妆照，用于主页互动与分镜参照'
          : _join(c.expressionSheets.values.map((e) => e.label)),
      badge: '${c.expressionSheets.length}/4 张',
      photos: (
        exprPhotos.isNotEmpty ? exprPhotos[0] : _deskPhotos.$1,
        exprPhotos.length > 1 ? exprPhotos[1] : _deskPhotos.$2,
      ),
      icon: LucideIcons.smile,
      metrics: {
        '已生成': '${c.expressionSheets.length}/4',
        '当前情绪': c.preferredExpressionKey,
        '主理人': c.name,
      },
      details: [
        if (c.expressionSheets.isEmpty)
          '尚未生成 4 张情感定妆照，点击下方按钮立即绘制'
        else
          for (final item in c.expressionSheets.values)
            '${item.label}（${item.key}）· ${item.subtitle}',
      ],
    ),
    for (final pet in c.pets)
      _Archive(
        title: _join([
          pet.name,
          switch (pet.species) {
            'cat' => '猫咪',
            'dog' => '狗狗',
            _ => pet.species,
          },
        ]),
        summary: pet.recentStatus,
        badge: '伴侣动物',
        photos: pet.species == 'cat'
            ? ('pet_cat_1.png', 'pet_cat_2.png')
            : _deskPhotos,
        icon: LucideIcons.pawPrint,
        metrics: {
          '名字': pet.name,
          '主理人': c.name,
          '记录日': 'Day ${c.currentDayIndex}',
        },
        details: [pet.recentStatus],
      ),
    _Archive(
      kind: _ArchiveKind.wardrobe,
      title: '衣橱与常驻物件',
      summary: wardrobe.isEmpty ? '暂无常驻物件' : _join(wardrobe.map((e) => e.name)),
      badge: '${wardrobe.length} 件',
      photos: (
        wardrobePhotos.isNotEmpty ? wardrobePhotos[0] : 'wardrobe_knit.png',
        wardrobePhotos.length > 1
            ? wardrobePhotos[1]
            : wardrobePhotos.isNotEmpty
            ? wardrobePhotos[0]
            : 'wardrobe_mug.png',
      ),
      icon: LucideIcons.shirt,
      metrics: {
        '物件': '${wardrobe.length} 件',
        '累计出镜': '${wardrobe.fold<int>(0, (n, i) => n + i.wearCount)} 次',
        '主理人': c.name,
      },
      details: [
        for (final item in wardrobe)
          _join([
            item.name,
            '使用 ${item.wearCount} 次',
            if (item.lastWornDay != null) '上次 Day ${item.lastWornDay}',
            item.originNote,
          ]),
      ],
    ),
    _moodArchive(c),
    if (rooms.isNotEmpty)
      _Archive(
        kind: _ArchiveKind.scenes,
        title: '常驻房间',
        summary: _join(rooms.map((e) => '${e['name'] ?? ''}')),
        badge: '${rooms.length} 个场景',
        photos: (
          scenePhotos.isNotEmpty ? scenePhotos[0] : _deskPhotos.$1,
          scenePhotos.length > 1 ? scenePhotos[1] : _deskPhotos.$2,
        ),
        icon: LucideIcons.armchair,
        metrics: {'场景数': '${rooms.length}', '城市': c.city, '主理人': c.name},
        details: [
          for (final r in rooms)
            _join(['${r['name'] ?? ''}', '${r['visual_prompt_tag'] ?? ''}']),
        ],
      ),
      _Archive(
        kind: _ArchiveKind.persona,
        title: '性格与 IP 灵魂',
        summary: c.bio.isNotEmpty ? c.bio : _join([...traits, ...phrases]),
        badge: '角色灵魂',
        photos: ('wardrobe_mug.png', 'mood_desk.png'),
        icon: LucideIcons.messageCircle,
        metrics: {
          '性格标签': '${traits.length}',
          '常用口癖': '${phrases.length}',
          '声线': c.voiceId,
        },
        details: [
          if (c.bio.isNotEmpty) c.bio,
          ...traits,
          ...phrases.map((s) => '「$s」'),
        ],
      ),
    if (milestones.isNotEmpty)
      _Archive(
        title: '成长里程碑',
        summary: '${milestones.last['event'] ?? ''}',
        badge: '${milestones.length} 次记录',
        photos: _deskPhotos,
        icon: LucideIcons.flag,
        metrics: {
          '里程碑': '${milestones.length}',
          '养成日': 'Day ${c.currentDayIndex}',
          '主理人': c.name,
        },
        details: [
          for (final m in milestones.reversed)
            'Day ${m['day_index']} · ${m['event'] ?? ''}',
        ],
      ),
    for (final r in recent.reversed)
      _Archive(
        title: 'Day ${r['day_index']} 记忆切片',
        summary: '${r['summary'] ?? ''}',
        badge: '已写入记忆',
        photos: _deskPhotos,
        icon: LucideIcons.bookmark,
        metrics: {
          '记录日': 'Day ${r['day_index']}',
          '日期': '${r['date'] ?? '—'}',
          '主理人': c.name,
        },
        details: ['${r['summary'] ?? ''}', '${r['mood_tag'] ?? ''}'],
      ),
  ];
}

_Archive _entryArchive(DiaryEntry e) {
  final cover = e.coverImageUrl;
  return _Archive(
    title: e.title.isEmpty ? 'Day ${e.dayIndex} 日记' : e.title,
    summary: e.diffSummary.isEmpty ? e.userInput : e.diffSummary,
    badge: 'Day ${e.dayIndex}',
    photos: (cover ?? 'mood_rain.png', 'mood_desk.png'),
    icon: LucideIcons.bookOpen,
    metrics: {
      '分镜': '${e.shots.length}',
      '时长': '${e.totalDurationSec.round()} 秒',
      '日期': e.entryDate,
    },
    details: [
      e.userInput,
      for (final shot in e.shots)
        _join([
          '镜头 ${shot.shotIndex}',
          shot.subtitleText.isEmpty ? shot.dialogueWithTags : shot.subtitleText,
        ]),
    ],
  );
}

class _ArchiveRail extends StatelessWidget {
  const _ArchiveRail({
    required this.character,
    required this.entries,
    required this.viewModel,
  });
  final CharacterDetail character;
  final List<DiaryEntry> entries;
  final CharacterStudioController viewModel;

  @override
  Widget build(BuildContext context) {
    final cards = _profileArchives(character);
    final scaler = MediaQuery.textScalerOf(context);
    return SizedBox(
      height: 153 + scaler.scale(38),
      child: ListView.separated(
        key: PageStorageKey('archives-${character.id}'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
        itemCount: cards.length + entries.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final item = i < cards.length
              ? cards[i]
              : _entryArchive(entries[i - cards.length]);
          return Semantics(
            button: true,
            label: '${item.title}，${item.badge}，${item.summary}',
            onTap: () => _openArchive(context, item, viewModel: viewModel),
            excludeSemantics: true,
            child: Material(
              elevation: 1,
              shadowColor: const Color(0x220f1c2e),
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _openArchive(context, item, viewModel: viewModel),
                child: SizedBox(
                  width: 214,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 102,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _StudioPhoto(item.photos.$1),
                            Positioned(
                              top: 10,
                              right: 10,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 180,
                                ),
                                child: _Badge(item.badge),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 11,
                              backgroundColor: AppTokens.ice,
                              child: Icon(
                                item.icon,
                                size: 13,
                                color: AppTokens.azure,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                          child: Text(
                            item.summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              height: 1.3,
                              color: _muted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StudioPhoto extends StatelessWidget {
  const _StudioPhoto(this.src);
  final String src;
  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(
      color: AppTokens.ice,
      child: Center(child: Icon(LucideIcons.image, color: AppTokens.azure)),
    );
    if (resolveApiUrl(src) != null) {
      return AppNetworkImage(
        url: src,
        fit: BoxFit.cover,
        fallback: placeholder,
      );
    }
    return Image.asset(
      'assets/prototype/$src',
      fit: BoxFit.cover,
      cacheWidth: 640,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, {this.bright = false});
  final String text;
  final bool bright;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: bright ? AppTokens.azure : AppTokens.ice,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: bright ? Colors.white : AppTokens.azure,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
