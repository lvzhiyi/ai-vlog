part of '../view.dart';

Future<void> _openArchive(
  BuildContext context,
  _Archive archive, {
  CharacterStudioController? viewModel,
}) async {
  AppHaptics.l2();
  await Navigator.of(
    context,
  ).push(_ArchiveRoute(archive, viewModel: viewModel));
}

class _ArchiveRoute extends PageRouteBuilder<void> {
  _ArchiveRoute(_Archive archive, {CharacterStudioController? viewModel})
    : super(
        opaque: false,
        barrierDismissible: true,
        barrierLabel: '关闭档案详情',
        barrierColor: const Color(0x520d1520),
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (context, _, _) => Padding(
          padding: EdgeInsets.only(
            top: math.max(56, MediaQuery.paddingOf(context).top + 8),
          ),
          child: _ArchiveModal(archive: archive, viewModel: viewModel),
        ),
        transitionsBuilder: (context, animation, _, child) => SlideTransition(
          position: animation.drive(
            Tween(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).chain(CurveTween(curve: Curves.easeOutCubic)),
          ),
          child: child,
        ),
      );

  @override
  DelegatedTransitionBuilder get delegatedTransition =>
      (context, animation, secondaryAnimation, allowSnapshotting, child) =>
          ScaleTransition(
            scale: secondaryAnimation.drive(
              Tween(
                begin: 1.0,
                end: .955,
              ).chain(CurveTween(curve: Curves.easeOutCubic)),
            ),
            child: child,
          );
}

class _ArchiveModal extends StatefulWidget {
  const _ArchiveModal({required this.archive, this.viewModel});
  final _Archive archive;
  final CharacterStudioController? viewModel;
  @override
  State<_ArchiveModal> createState() => _ArchiveModalState();
}

class _ArchiveModalState extends State<_ArchiveModal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1120),
  )..forward();
  bool _busy = false;

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  _Archive _resolveArchive(CharacterDetail? c) {
    if (c == null || widget.archive.kind == _ArchiveKind.standard) {
      return widget.archive;
    }
    return switch (widget.archive.kind) {
      _ArchiveKind.mood => _moodArchive(c),
      _ArchiveKind.wardrobe =>
        _profileArchives(
          c,
        ).firstWhere((a) => a.kind == _ArchiveKind.wardrobe, orElse: () => widget.archive),
      _ArchiveKind.scenes =>
        _profileArchives(
          c,
        ).firstWhere((a) => a.kind == _ArchiveKind.scenes, orElse: () => widget.archive),
      _ArchiveKind.expressions =>
        _profileArchives(c).firstWhere(
          (a) => a.kind == _ArchiveKind.expressions,
          orElse: () => widget.archive,
        ),
      _ArchiveKind.persona =>
        _profileArchives(
          c,
        ).firstWhere((a) => a.kind == _ArchiveKind.persona, orElse: () => widget.archive),
      _ArchiveKind.standard => widget.archive,
    };
  }

  Future<void> _syncWeather(CharacterStudioController vm) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = await vm.syncActiveWeather();
      if (!mounted) return;
      showMistToast(
        context,
        updated != null
            ? '已同步 ${updated.city} 实时天气：${updated.weather} ${updated.temperatureC}°'
            : '天气同步失败，请稍后重试',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addOutfitFromLibrary(CharacterStudioController vm) async {
    final picked = await showAssetLibraryPickerSheet(
      context,
      title: '从 AI Studio 服装库添置穿搭',
      loader: vm.repository.listOutfits,
    );
    if (picked == null || !mounted) return;

    var itemName = picked.name;
    var category = 'top';
    final confirmed = await showMorphingSheet<bool>(
      context,
      title: '确认添置穿搭',
      builder: (ctx, _) => StatefulBuilder(
        builder: (_, setInner) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 54,
                    height: 72,
                    child: AppNetworkImage(
                      url: picked.thumbUrl,
                      fallback: const ColoredBox(color: AppTokens.ice),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    initialValue: itemName,
                    decoration: const InputDecoration(labelText: '单品名称'),
                    onChanged: (v) => itemName = v,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [
                for (final (val, label) in [
                  ('top', '上装'),
                  ('outerwear', '外套'),
                  ('full_outfit', '连衣裙/套装'),
                  ('accessory', '配饰'),
                ])
                  ChoiceChip(
                    label: Text(label, style: const TextStyle(fontSize: 12)),
                    selected: category == val,
                    onSelected: (_) => setInner(() => category = val),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TactileButton(
              label: '添置到衣橱',
              dark: true,
              onTap: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted || itemName.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final updated = await vm.addWardrobeItem(
        name: itemName.trim(),
        category: category,
        seasonFit: picked.seasonFit.isEmpty ? null : picked.seasonFit,
        outfitRefId: picked.id,
      );
      if (mounted) {
        showMistToast(
          context,
          updated != null ? '已添置「${itemName.trim()}」' : '添置失败，请重试',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rebindWardrobeImage(
    CharacterStudioController vm,
    WardrobeItem item,
  ) async {
    final picked = await showAssetLibraryPickerSheet(
      context,
      title: '为「${item.name}」更换参考图',
      loader: vm.repository.listOutfits,
      onUploadLocal: (bytes, mime) async {
        final updated = await vm.uploadWardrobeImage(item.itemId, bytes, mime);
        if (updated == null) {
          throw StateError(vm.errorMessage ?? '上传失败');
        }
        if (mounted) showMistToast(context, '单品参考图已更新');
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final updated = await vm.bindWardrobeImageFromLibrary(
        item.itemId,
        picked.id,
      );
      if (mounted) {
        showMistToast(
          context,
          updated != null ? '单品参考图已更新' : '更新失败，请重试',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _uploadSceneImage(
    CharacterStudioController vm,
    String sceneId,
    String sceneName,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked = await pickGalleryImageBytes();
      if (picked == null || !mounted) return;
      final updated = await vm.uploadSceneImage(sceneId, picked.$1, picked.$2);
      if (mounted) {
        showMistToast(
          context,
          updated != null ? '已更新「$sceneName」底图' : '上传失败，请重试',
        );
      }
    } catch (_) {
      if (mounted) showMistToast(context, '未能读取所选图片');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _stage(int startMs, Widget child) {
    final progress = _reveal.drive(
      CurveTween(
        curve: Interval(
          startMs / 1120,
          (startMs + 500) / 1120,
          curve: Curves.easeOutCubic,
        ),
      ),
    );
    return FadeTransition(
      opacity: progress,
      child: AnimatedBuilder(
        animation: progress,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, (1 - progress.value) * 18),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    if (vm == null) return _buildBody(context, widget.archive, null, null);
    return BlocBuilder<CharacterStudioController, CharacterStudioState>(
      bloc: vm,
      builder: (context, state) => _buildBody(
        context,
        _resolveArchive(state.activeCharacter),
        vm,
        state.activeCharacter,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    _Archive a,
    CharacterStudioController? vm,
    CharacterDetail? c,
  ) {
    final lines = a.details.where((s) => s.trim().isNotEmpty);
    final rooms = c == null
        ? const <Map>[]
        : _records(
            c.coreProfile['visual_anchors'] is Map
                ? (c.coreProfile['visual_anchors'] as Map)['home_scenes']
                : null,
          );
    return Material(
      color: const Color(0xfff7f8fa),
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 10, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '今日档案',
                    style: TextStyle(
                      fontSize: 12,
                      color: _muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: '关闭档案详情',
                    onPressed: () {
                      AppHaptics.l1();
                      Navigator.pop(context);
                    },
                    icon: const Icon(LucideIcons.x, size: 18),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTokens.ink,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: [
                  _stage(80, _PhotoPair(photos: a.photos)),
                  _stage(
                    220,
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        children: [
                          const Text(
                            '角色档案',
                            style: TextStyle(color: _muted, fontSize: 11),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            a.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            a.summary,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _muted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _stage(
                    360,
                    Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 12),
                          padding: const EdgeInsets.fromLTRB(6, 24, 6, 14),
                          decoration: BoxDecoration(
                            color: const Color(0xffeceff4),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final metric in a.metrics.entries)
                                Expanded(
                                  child: Column(
                                    children: [
                                      Text(
                                        metric.value.isEmpty
                                            ? '—'
                                            : metric.value,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        metric.key,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: _muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        _Badge(a.badge, bright: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _stage(
                    500,
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                '档案明细',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              if (a.kind == _ArchiveKind.mood && vm != null)
                                TextButton.icon(
                                  onPressed: _busy
                                      ? null
                                      : () => _syncWeather(vm),
                                  icon: const Icon(LucideIcons.refreshCw, size: 15),
                                  label: Text(
                                    _busy ? '同步中…' : '同步实时天气',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (a.kind == _ArchiveKind.wardrobe &&
                              vm != null &&
                              c != null) ...[
                            if (c.wardrobe.isEmpty)
                              const Text(
                                '暂无常驻物件',
                                style: TextStyle(color: _muted),
                              ),
                            for (final item in c.wardrobe)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: SizedBox(
                                        width: 40,
                                        height: 52,
                                        child:
                                            resolveApiUrl(item.refImageUri) !=
                                                null
                                            ? AppNetworkImage(
                                                url: item.refImageUri,
                                                fallback: const ColoredBox(
                                                  color: AppTokens.ice,
                                                ),
                                              )
                                            : const ColoredBox(
                                                color: AppTokens.ice,
                                                child: Icon(
                                                  LucideIcons.shirt,
                                                  size: 18,
                                                  color: AppTokens.azure,
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            '使用 ${item.wearCount} 次 · ${item.originNote}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: _muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _rebindWardrobeImage(vm, item),
                                      child: const Text(
                                        '换图',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: '删除单品',
                                      icon: const Icon(
                                        LucideIcons.trash2,
                                        size: 18,
                                        color: _muted,
                                      ),
                                      onPressed: _busy
                                          ? null
                                          : () async {
                                              setState(() => _busy = true);
                                              try {
                                                await vm.deleteWardrobeItem(
                                                  item.itemId,
                                                );
                                              } finally {
                                                if (mounted) {
                                                  setState(() => _busy = false);
                                                }
                                              }
                                            },
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _addOutfitFromLibrary(vm),
                                icon: const Icon(LucideIcons.plus, size: 17),
                                label: const Text('从服装库添置穿搭'),
                              ),
                            ),
                          ] else if (a.kind == _ArchiveKind.scenes &&
                              vm != null &&
                              rooms.isNotEmpty) ...[
                            for (final r in rooms)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: SizedBox(
                                        width: 44,
                                        height: 58,
                                        child:
                                            resolveApiUrl(
                                                  '${r['ref_image_uri'] ?? ''}',
                                                ) !=
                                                null
                                            ? AppNetworkImage(
                                                url:
                                                    '${r['ref_image_uri'] ?? ''}',
                                                fallback: const ColoredBox(
                                                  color: AppTokens.ice,
                                                ),
                                              )
                                            : const ColoredBox(
                                                color: AppTokens.ice,
                                                child: Icon(
                                                  LucideIcons.armchair,
                                                  size: 18,
                                                  color: AppTokens.azure,
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${r['name'] ?? ''}',
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            '${r['visual_prompt_tag'] ?? ''}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: _muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _uploadSceneImage(
                                              vm,
                                              '${r['scene_id'] ?? 'scene_desk_01'}',
                                              '${r['name'] ?? '场景'}',
                                            ),
                                      child: const Text(
                                        '上传底图',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ] else ...[
                            if (lines.isEmpty)
                              const Text(
                                '暂无详细记录',
                                style: TextStyle(color: _muted),
                              ),
                            for (final line in lines)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      LucideIcons.circleCheck,
                                      color: AppTokens.azure,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          line,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            height: 1.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (vm != null && a.kind == _ArchiveKind.mood) ...[
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      pushAtelierPage<void>(
                                        context,
                                        (_) => VoiceStudioPage(vm: vm),
                                      );
                                    },
                                    icon: const Icon(
                                      LucideIcons.slidersHorizontal,
                                      size: 16,
                                    ),
                                    label: const Text('打开声线工坊与实时调音台'),
                                  ),
                                ),
                              ] else if (vm != null &&
                                  a.kind == _ArchiveKind.expressions) ...[
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      pushAtelierPage<void>(
                                        context,
                                        (_) => ExpressionAtelierPage(vm: vm),
                                      );
                                    },
                                    icon: const Icon(
                                      LucideIcons.smile,
                                      size: 16,
                                    ),
                                    label: const Text('管理 4 张喜怒哀乐情感照'),
                                  ),
                                ),
                              ] else if (vm != null &&
                                  a.kind == _ArchiveKind.persona) ...[
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      showPersonaEditorSheet(context, vm: vm);
                                    },
                                    icon: const Icon(
                                      LucideIcons.sparkles,
                                      size: 16,
                                    ),
                                    label: const Text('编辑性格原型与 IP 灵魂'),
                                  ),
                                ),
                              ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _stage(
              620,
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                child: SizedBox(
                  width: double.infinity,
                  child: TactileButton(
                    label: '返回主页',
                    dark: true,
                    onTap: () => Navigator.pop(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPair extends StatelessWidget {
  const _PhotoPair({required this.photos});
  final (String, String) photos;
  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: 256,
      height: 174,
      child: Stack(
        children: [
          for (final right in [false, true])
            Positioned(
              left: right ? null : 6,
              right: right ? 6 : null,
              top: right ? 12 : 6,
              child: Transform.rotate(
                angle: (right ? 2.6 : -3.5) * math.pi / 180,
                child: Material(
                  elevation: right ? 8 : 5,
                  shadowColor: Colors.black38,
                  borderRadius: BorderRadius.circular(8),
                  clipBehavior: Clip.antiAlias,
                  child: SizedBox(
                    width: right ? 136 : 132,
                    height: right ? 158 : 156,
                    child: _StudioPhoto(right ? photos.$2 : photos.$1),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
