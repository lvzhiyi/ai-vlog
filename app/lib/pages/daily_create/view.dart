import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/media/diary_media.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/app_network_image.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';
import 'package:ai_vlog_app/widgets/common/app_skeleton.dart';
import 'package:ai_vlog_app/widgets/common/tactile_button.dart';
import 'package:ai_vlog_app/widgets/business/diary_ledger.dart';
import 'package:ai_vlog_app/router/app_routes.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/atelier_shell.dart';
import 'package:ai_vlog_app/pages/daily_create/controller.dart';
import 'package:ai_vlog_app/pages/daily_create/widgets/outfit_orbit.dart';

class DailyCreateView extends StatefulWidget {
  const DailyCreateView({
    super.key,
    required this.viewModel,
    required this.character,
    required this.onCommitted,
  });
  final DailyCreateController viewModel;
  final CharacterDetail? character;
  final ValueChanged<CharacterDetail> onCommitted;
  @override
  State<DailyCreateView> createState() => _CreateState();
}

class _CreateState extends State<DailyCreateView> {
  DailyCreateController get vm => widget.viewModel;
  late final prompt = TextEditingController(text: vm.prompt);
  final scroll = ScrollController();
  bool collapsed = false;
  bool _mentionOpen = false;
  String _mentionCategory = '全部';
  String _mentionQuery = '';
  final List<_MentionItem> _attachedMentions = [];
  @override
  void dispose() {
    prompt.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _onPromptChanged(String v) {
    vm.prompt = v;
    final cursor = prompt.selection.baseOffset;
    final prefix = cursor >= 0 && cursor <= v.length
        ? v.substring(0, cursor)
        : v;
    final match = RegExp(r'@([^\s@]*)$').firstMatch(prefix);
    setState(() {
      if (match != null) {
        _mentionOpen = true;
        _mentionQuery = match.group(1) ?? '';
      } else {
        _mentionOpen = false;
        _mentionQuery = '';
      }
    });
  }

  void _triggerMentionFromButton() {
    AppHaptics.l1();
    if (_mentionOpen) {
      setState(() => _mentionOpen = false);
      return;
    }
    final text = prompt.text;
    final cursor = prompt.selection.baseOffset;
    final pos = cursor >= 0 && cursor <= text.length ? cursor : text.length;
    final updated = '${text.substring(0, pos)}@${text.substring(pos)}';
    vm.prompt = updated;
    prompt.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: pos + 1),
    );
    setState(() {
      _mentionOpen = true;
      _mentionQuery = '';
    });
  }

  List<_MentionItem> _mentionItems(CharacterDetail? c) {
    final items = <_MentionItem>[];
    final sheets = c?.expressionSheets ?? const <String, ExpressionSheetItem>{};
    if (sheets.isNotEmpty) {
      for (final s in sheets.values.take(6)) {
        final mood = atelierMoods.where((m) => m.key == s.key);
        items.add(_MentionItem(
          cat: '情感照',
          label: s.label,
          desc: '${c?.name ?? '角色'} · ${mood.isNotEmpty ? mood.first.sampleTag : '情绪定妆照'}',
          mark: mood.isNotEmpty ? mood.first.mark : AtelierMark.daily,
          imgUrl: s.imageUrl.isNotEmpty ? s.imageUrl : c?.avatarUrl,
          fallbackAsset:
              c?.name == '林小夏' ? 'assets/prototype/linxiaoxia.jpg' : null,
        ));
      }
    } else {
      for (final m in atelierMoods) {
        items.add(_MentionItem(
          cat: '情感照',
          label: m.label,
          desc: '${c?.name ?? '角色'} · ${m.sampleTag}',
          mark: m.mark,
          imgUrl: c?.avatarUrl,
          fallbackAsset:
              c?.name == '林小夏' ? 'assets/prototype/linxiaoxia.jpg' : null,
        ));
      }
    }
    for (final p in c?.pets ?? const <PetInfo>[]) {
      items.add(_MentionItem(
        cat: '宠物',
        label: p.name,
        desc: '${p.species} · 出镜互动',
        mark: AtelierMark.pet,
        fallbackAsset: 'assets/prototype/pet_cat_1.png',
      ));
    }
    for (var i = 0; i < (c?.wardrobe.length ?? 0); i++) {
      final w = c!.wardrobe[i];
      items.add(_MentionItem(
        cat: '衣橱',
        label: w.name,
        desc: '已出现 ${w.wearCount} 次 · 穿搭/道具',
        mark: AtelierMark.outfit,
        imgUrl: w.refImageUri.isNotEmpty ? w.refImageUri : null,
        fallbackAsset: i.isEven
            ? 'assets/prototype/wardrobe_knit.png'
            : 'assets/prototype/wardrobe_mug.png',
        outfitId: w.itemId,
      ));
    }
    final tags = c?.worldviewTags ?? const <String>[];
    if (tags.isNotEmpty) {
      for (final tag in tags) {
        items.add(_MentionItem(
          cat: '房间',
          label: tag,
          desc: '${c?.city ?? '城市'}常驻拍摄空间',
          mark: AtelierMark.room,
          fallbackAsset: 'assets/prototype/mood_desk.png',
        ));
      }
    } else {
      items.add(_MentionItem(
        cat: '房间',
        label: '木质复古书桌',
        desc: '${c?.city ?? '城市'}常驻拍摄空间',
        mark: AtelierMark.room,
        fallbackAsset: 'assets/prototype/mood_desk.png',
      ));
    }
    for (final p in c?.catchphrases ?? const <String>[]) {
      items.add(_MentionItem(
        cat: '口癖',
        label: p,
        desc: '${c?.name ?? '角色'}常用口头禅',
        mark: AtelierMark.dialogue,
      ));
    }
    return items;
  }

  void _insertMention(_MentionItem item) {
    AppHaptics.l1();
    final text = prompt.text;
    final cursor = prompt.selection.baseOffset;
    final pos = cursor >= 0 && cursor <= text.length ? cursor : text.length;
    final prefix = text.substring(0, pos);
    final suffix = text.substring(pos);
    final token = '@${item.label} ';
    final match = RegExp(r'@([^\s@]*)$').firstMatch(prefix);
    final newPrefix = match != null
        ? '${prefix.substring(0, match.start)}$token'
        : '$prefix$token';
    final updated = '$newPrefix$suffix';
    vm.prompt = updated;
    prompt.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: newPrefix.length),
    );
    if (item.outfitId != null && !vm.selectedOutfitIds.contains(item.outfitId)) {
      vm.toggleItemSelection(item.outfitId!);
    }
    setState(() {
      _mentionOpen = false;
      _mentionQuery = '';
      if (!_attachedMentions.any((m) => m.label == item.label)) {
        _attachedMentions.add(item);
      }
    });
  }

  Widget _buildMentionPicker(CharacterDetail? c) {
    final all = _mentionItems(c);
    final q = _mentionQuery.toLowerCase();
    final filtered = all.where((item) {
      final catOk = _mentionCategory == '全部' || item.cat == _mentionCategory;
      final qOk =
          q.isEmpty ||
          item.label.toLowerCase().contains(q) ||
          item.cat.toLowerCase().contains(q);
      return catOk && qOk;
    }).toList();

    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white),
        boxShadow: const [
          BoxShadow(
            color: Color(0x330D1520),
            blurRadius: 44,
            offset: Offset(0, 18),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AtelierStyle.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '关联「${c?.name ?? '角色'}」的角色要素',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AtelierStyle.ink,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _mentionOpen = false),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Text(
                          '✕',
                          style: TextStyle(
                            fontSize: 12,
                            color: AtelierStyle.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final cat in ['全部', '情感照', '宠物', '衣橱', '房间', '口癖'])
                        GestureDetector(
                          onTap: () => setState(() => _mentionCategory = cat),
                          child: Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _mentionCategory == cat
                                  ? AtelierStyle.ink
                                  : AtelierStyle.dial,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              cat,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _mentionCategory == cat
                                    ? Colors.white
                                    : AtelierStyle.muted,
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
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  '没有匹配的角色元素',
                  style: TextStyle(fontSize: 12, color: AtelierStyle.faint),
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 210),
              child: ListView.separated(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: filtered.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AtelierStyle.line),
                itemBuilder: (_, i) {
                  final item = filtered[i];
                  return Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: () => _insertMention(item),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            _mentionThumb(item, 36, 10),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '@${item.label}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: AtelierStyle.ink,
                                    ),
                                  ),
                                  Text(
                                    item.desc,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: AtelierStyle.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AtelierStyle.dial,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                item.cat,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AtelierStyle.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _mentionThumb(_MentionItem item, double size, double radius) {
    final hasNet = item.imgUrl != null && item.imgUrl!.isNotEmpty;
    final hasAsset = item.fallbackAsset != null;
    if (hasNet || hasAsset) {
      final fb = hasAsset
          ? Image.asset(item.fallbackAsset!, fit: BoxFit.cover)
          : Center(
              child: item.mark.badge(size: size * .78),
            );
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          width: size,
          height: size,
          color: AtelierStyle.dial,
          child: hasNet
              ? AppNetworkImage(
                  url: item.imgUrl!,
                  fit: BoxFit.cover,
                  fallback: fb,
                )
              : fb,
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AtelierStyle.ice,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: item.mark.badge(size: size * .78),
    );
  }

  void top() {
    if (scroll.hasClients) {
      scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> generate() async {
    final c = widget.character;
    if (c == null || vm.isBusy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => collapsed = true);
    top();
    await vm.generateDraft(characterId: c.id, userInput: prompt.text.trim());
    if (!mounted) return;
    if (vm.errorMessage != null) {
      setState(() => collapsed = false);
      showMistToast(context, '生成失败，请重试');
    }
  }

  Future<void> render() async {
    final future = vm.startRender();
    RenderRoute((
      vm: vm,
      character: widget.character,
      onCommit: () async {
        await commit();
        if (vm.currentDraft?.status != 'committed') throw StateError('未能写入');
      },
    )).push<void>(context);
    await future;
    if (mounted && vm.renderJob?.status == 'completed') AppHaptics.l3();
  }

  Future<void> commit() async {
    final c = widget.character;
    if (c == null) return;
    final updated = await vm.commitDraft(c.diaryVersion);
    if (updated != null && mounted) {
      AppHaptics.l3();
      widget.onCommitted(updated);
      showMistToast(context, '记忆已写入 · Day ${updated.currentDayIndex}');
    }
  }

  Future<void> edit(VlogShot shot) async {
    var value = shot.dialogueWithTags;
    await showMorphingSheet(
      context,
      title: '改词 · 镜头 ${shot.shotIndex}',
      builder: (ctx, _) => BlocBuilder<DailyCreateController, DailyCreateState>(
        bloc: vm,
        builder: (_, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              initialValue: value,
              onChanged: (v) => value = v,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(labelText: '口语台词'),
            ),
            const SizedBox(height: 12),
            if (vm.errorMessage != null) Text(vm.errorMessage!),
            TactileButton(
              label: '保存台词',
              onTap: vm.isBusy
                  ? null
                  : () async {
                      if (value.trim().isEmpty) return;
                      await vm.updateShotDialogue(shot.shotIndex, value.trim());
                      if (ctx.mounted && vm.errorMessage == null) {
                        Navigator.pop(ctx);
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  Widget ideas(CharacterDetail? c) => Column(
    key: const ValueKey('ideas'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (c != null)
        OutfitOrbit(
          items: c.wardrobe,
          selected: vm.selectedOutfitIds,
          onToggle: vm.toggleItemSelection,
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Day ${c?.currentDayIndex ?? 1} · ${c?.name ?? ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: AppTokens.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        '拍今日 Vlog',
                        style: TextStyle(
                          fontSize: 24,
                          height: 1.25,
                          letterSpacing: -.6,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _ModeSwitch(
                  mode: vm.mode,
                  onChanged: (mode) {
                    AppHaptics.l1();
                    vm.setMode(mode);
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (vm.mode == 'manual')
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _mentionOpen
                            ? AtelierStyle.skyMid
                            : Colors.white.withValues(alpha: 0.95),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0D0F1C2E),
                          blurRadius: 20,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: prompt,
                          onChanged: _onPromptChanged,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AtelierStyle.ink,
                          ),
                          decoration: const InputDecoration(
                            hintText: '写一句今天的心情或小事… 输入 @ 关联表情/宠物/衣橱/房间',
                            hintStyle: TextStyle(
                              fontSize: 12.5,
                              color: AtelierStyle.faint,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 4),
                            fillColor: Colors.transparent,
                            filled: false,
                          ),
                          minLines: 2,
                          maxLines: 4,
                        ),
                        if (_attachedMentions.isNotEmpty) ...[
                          const Divider(height: 12, color: AtelierStyle.line),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final m in _attachedMentions)
                                Container(
                                  padding: const EdgeInsets.fromLTRB(3, 2, 8, 2),
                                  decoration: BoxDecoration(
                                    color: AtelierStyle.ice,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: const Color(0xFFCBE7FF),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _mentionThumb(m, 16, 99),
                                      const SizedBox(width: 5),
                                      Text(
                                        '@${m.label}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AtelierStyle.azure,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      GestureDetector(
                                        onTap: () => setState(() {
                                          _attachedMentions.remove(m);
                                        }),
                                        child: Icon(
                                          Icons.close_rounded,
                                          size: 13,
                                          color: AtelierStyle.azure.withValues(
                                            alpha: 0.75,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (_mentionOpen) _buildMentionPicker(c),
                ],
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    '${c?.name ?? '角色'}会结合${c?.weather ?? '天气'}、衣橱与待续线索提议今天的故事。',
                  ),
                ),
              ),
            if (vm.mode == 'manual') ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  GestureDetector(
                    onTap: _triggerMentionFromButton,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AtelierStyle.ice,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFCBE7FF)),
                      ),
                      child: const Text(
                        '@ 关联',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AtelierStyle.azure,
                        ),
                      ),
                    ),
                  ),
                  for (final (tag, text) in [
                    ('慢慢来', '今天想慢慢来，拍点让我开心的小事。'),
                    ('天气实录', '${c?.city ?? ''}今天${c?.weather ?? ''}，想记录窗外的变化。'),
                    ('打卡', '今天也坚持完成了一件小事。'),
                  ])
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      label: Text(
                        '#$tag',
                        style: const TextStyle(fontSize: 11),
                      ),
                      onPressed: () {
                        vm.prompt = text;
                        prompt.value = TextEditingValue(
                          text: text,
                          selection: TextSelection.collapsed(
                            offset: text.length,
                          ),
                        );
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            TactileButton(
              label: '生成分镜草稿',
              dark: true,
              icon: LucideIcons.sparkles,
              onTap: c == null || vm.isBusy ? null : generate,
            ),
            Center(
              child: Text(
                c == null
                    ? '请先在主页孵化角色'
                    : '预计生成 3 镜 · 22s · 已选 ${vm.selectedOutfitIds.length} 件穿搭',
                style: const TextStyle(color: AppTokens.muted, fontSize: 12),
              ),
            ),
            if (vm.currentDraft != null)
              TextButton(
                onPressed: () => setState(() => collapsed = true),
                child: const Text('返回已有草稿'),
              ),
          ],
        ),
      ),
    ],
  );
  Widget draftPanel(DiaryEntry? draft) => Column(
    key: const ValueKey('draft'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        height: 52,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            vm.action == DailyCreateAction.generate
                ? '正在构思分镜…'
                : draft?.title ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
      for (
        var i = 0;
        i <
            (vm.action == DailyCreateAction.generate
                ? 3
                : (draft?.shots.length ?? 0));
        i++
      )
        _ShotCard(
          index: i,
          shot: vm.action == DailyCreateAction.generate
              ? null
              : draft!.shots[i],
          onEdit: vm.isBusy || draft?.status == 'committed' ? null : edit,
        ),
      if (vm.action != DailyCreateAction.generate && draft != null) ...[
        ListTile(
          title: const Text('拟写入记忆账本'),
          trailing: const Icon(LucideIcons.chevronDown, size: 18),
          onTap: () => showDiaryLedger(context, draft, widget.character),
        ),
        if (vm.action == DailyCreateAction.keyframes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vm.keyframeJob?.stageMessage ?? '正在绘制分镜首帧预览…',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: ((vm.keyframeJob?.progress ?? 10).clamp(0, 100)) /
                          100,
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (draft.status != 'committed')
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton.icon(
              onPressed: vm.isBusy ? null : vm.generateKeyframes,
              icon: const Icon(LucideIcons.camera, size: 17),
              label: Text(
                draft.coverImageUrl != null ? '重绘分镜首帧预览' : '生成分镜首帧预览',
              ),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: TactileButton(
                label: '开拍渲染',
                onTap: vm.isBusy || draft.status == 'committed' ? null : render,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TactileButton(
                dark: true,
                label: draft.status == 'committed' ? '✓ 已写入' : '确认写入日记记忆',
                onTap: vm.isBusy || draft.status == 'committed' ? null : commit,
              ),
            ),
          ],
        ),
      ],
    ],
  );
  Widget canopy(bool compact) {
    final safe = MediaQuery.paddingOf(context).top;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 640),
      curve: Curves.easeOutCubic,
      height:
          safe +
          (compact
              ? 142
              : (MediaQuery.sizeOf(context).height * .42 - safe).clamp(
                  210,
                  360,
                )),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: compact
                ? Alignment.centerRight
                : const Alignment(0, .80),
            duration: const Duration(milliseconds: 640),
            child: FractionallySizedBox(
              widthFactor: compact ? .34 : .73,
              heightFactor: .78,
              child: ShaderMask(
                shaderCallback: (r) => const RadialGradient(
                  radius: .7,
                  colors: [Colors.white, Colors.transparent],
                  stops: [.55, 1],
                ).createShader(r),
                blendMode: BlendMode.dstIn,
                child: Image.asset(
                  'assets/prototype/shoot_hero.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          if (!compact)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: Center(
                child: Text(
                  "●   9:16 实拍跳剪引擎",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          if (compact)
            Positioned(
              left: 20,
              top: safe + 13,
              child: Text(
                compact ? '分镜工作台' : '● REC    /    DAILY STUDIO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 24 : 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          if (compact)
            Positioned(
              left: 16,
              top: safe + 52,
              child: TextButton(
                onPressed: vm.isBusy
                    ? null
                    : () {
                        setState(() => collapsed = false);
                        top();
                      },
                child: const Text(
                  '编辑灵感 ⌄',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<DailyCreateController, DailyCreateState>(
    bloc: vm,
    builder: (context, _) {
      final compact =
          collapsed &&
          (vm.currentDraft != null || vm.action == DailyCreateAction.generate);
      return ListView(
        controller: scroll,
        padding: EdgeInsets.only(
          bottom: 110 + MediaQuery.paddingOf(context).bottom,
        ),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 640),
                  curve: Curves.easeOutCubic,
                  height: compact ? 184 : 555,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xff0d0f13),
                        Color(0xff16181e),
                        Color(0xff3e434d),
                        Color(0xffcdd2da),
                        AppTokens.canvas,
                      ],
                      stops: [0, .45, .60, .80, 1],
                    ),
                  ),
                ),
              ),
              Column(
                children: [
                  canopy(compact),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: compact ? 20 : 0),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: compact
                          ? draftPanel(vm.currentDraft)
                          : ideas(widget.character),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (vm.errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(vm.errorMessage!, textAlign: TextAlign.center),
            ),
        ],
      );
    },
  );
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});
  final String mode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 148,
    child: Material(
      color: Colors.white.withValues(alpha: .56),
      shape: const StadiumBorder(side: BorderSide(color: Colors.white70)),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (final (value, label) in [('manual', '写一句'), ('auto', 'AI 提案')])
              Expanded(
                child: Semantics(
                  selected: mode == value,
                  button: true,
                  child: Material(
                    shape: const StadiumBorder(),
                    color: mode == value ? AppTokens.ink : Colors.transparent,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        if (mode != value) onChanged(value);
                      },
                      child: Container(
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: mode == value ? Colors.white : AppTokens.ink,
                            height: 1.5,
                            fontWeight: mode == value
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _ShotCard extends StatelessWidget {
  const _ShotCard({
    required this.index,
    required this.shot,
    required this.onEdit,
  });
  final int index;
  final VlogShot? shot;
  final ValueChanged<VlogShot>? onEdit;
  @override
  Widget build(BuildContext context) {
    final item = shot;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: AppSkeleton(
            key: ValueKey(item != null),
            enabled: item == null,
            label: '正在加载分镜 ${index + 1}',
            child: SizedBox(
              height: MediaQuery.textScalerOf(context)
                  .scale(76)
                  .clamp(76.0, 160.0),
              child: Row(
                children: [
                  AspectRatio(
                    aspectRatio: 9 / 16,
                    child: item == null
                        ? const Bone(height: 76, uniRadius: 9)
                        : GestureDetector(
                            onTap: resolveApiUrl(item.keyframeUrl) != null
                                ? () => showDialog<void>(
                                    context: context,
                                    builder: (ctx) => Dialog(
                                      backgroundColor: Colors.black,
                                      insetPadding: const EdgeInsets.all(16),
                                      child: Stack(
                                        children: [
                                          AspectRatio(
                                            aspectRatio: 9 / 16,
                                            child: AppNetworkImage(
                                              url: item.keyframeUrl!,
                                              fit: BoxFit.contain,
                                              fallback: const Center(
                                                child: Icon(
                                                  LucideIcons.imageOff,
                                                  color: Colors.white54,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Positioned(
                                            top: 6,
                                            right: 6,
                                            child: IconButton.filled(
                                              onPressed: () =>
                                                  Navigator.pop(ctx),
                                              icon: const Icon(LucideIcons.x, size: 18),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : null,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(9),
                              child: resolveApiUrl(item.keyframeUrl) != null
                                  ? AppNetworkImage(
                                      url: item.keyframeUrl!,
                                      fit: BoxFit.cover,
                                      fallback: Image.asset(
                                        'assets/prototype/${index.isEven ? 'mood_desk.png' : 'mood_rain.png'}',
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : Image.asset(
                                      'assets/prototype/${index.isEven ? 'mood_desk.png' : 'mood_rain.png'}',
                                      fit: BoxFit.cover,
                                    ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: item == null
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Bone(
                                width: double.infinity,
                                height: 11,
                                uniRadius: 6,
                              ),
                              SizedBox(height: 8),
                              FractionallySizedBox(
                                widthFactor: .67,
                                child: Bone(
                                  width: double.infinity,
                                  height: 11,
                                  uniRadius: 6,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '镜头 ${item.shotIndex} · ${item.durationSec}s',
                                style: const TextStyle(
                                  color: AppTokens.muted,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                item.dialogueWithTags,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                  ),
                  SizedBox(
                    width: 42,
                    child: item == null
                        ? null
                        : IconButton(
                            tooltip: '改词',
                            icon: const Icon(LucideIcons.pencil, size: 18),
                            onPressed: onEdit == null
                                ? null
                                : () => onEdit!(item),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MentionItem {
  const _MentionItem({
    required this.cat,
    required this.label,
    required this.desc,
    required this.mark,
    this.imgUrl,
    this.fallbackAsset,
    this.outfitId,
  });

  final String cat;
  final String label;
  final String desc;
  final AtelierMark mark;
  final String? imgUrl;
  final String? fallbackAsset;
  final String? outfitId;
}
