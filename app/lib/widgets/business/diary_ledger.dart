import 'package:flutter/material.dart';

import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';

class DiaryStatusChip extends StatelessWidget {
  const DiaryStatusChip(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final committed = status == 'committed';
    final text = switch (status) {
      'committed' => '已写入记忆',
      'rendered' => '待确认写入',
      'rendering' => '渲染中',
      'draft' => '草稿',
      _ => status,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: committed ? const Color(0xffe6f7f2) : AppTokens.ice,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Text(
          text,
          style: TextStyle(
            color: committed ? const Color(0xff127a62) : AppTokens.azure,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

List<(String, String)> _ledgerRows(
  DiaryEntry entry,
  CharacterDetail? character,
) {
  final diff = entry.proposedDiff;
  final wardrobe = {
    for (final item in character?.wardrobe ?? <WardrobeItem>[])
      item.itemId: item.name,
  };
  final pets = {
    for (final pet in character?.pets ?? <PetInfo>[]) pet.petId: pet.name,
  };
  final loops = {
    for (final loop in character?.openLoops ?? <OpenLoopItem>[])
      loop.loopId: loop.title,
  };
  List<dynamic> items(String key) =>
      diff[key] is List ? diff[key] as List : const [];
  final worn = items('worn_item_ids');
  final outfits = worn.isEmpty ? entry.selectedOutfitIds : worn;
  final rows = <(String, String)>[];
  void add(String title, Iterable<dynamic> values) {
    final text = values
        .where((v) => v != null && v.toString().trim().isNotEmpty)
        .join(' · ');
    if (text.isNotEmpty) rows.add((title, text));
  }

  add('单日摘要', [diff['new_day_summary']]);
  add('情绪', [diff['mood_tag']]);
  add('穿搭与道具', outfits.map((id) => wardrobe[id] ?? id));
  add('拍摄场景', items('scene_ids'));
  for (final update in items('pet_status_updates').whereType<Map>()) {
    add('宠物近况', [
      pets[update['pet_id']] ?? update['pet_id'],
      update['recent_status'],
    ]);
  }
  for (final update in items('open_loops_updates').whereType<Map>()) {
    final status = update['new_status'] ?? update['status'];
    final label = switch (status) {
      'resolved' || 'resolved_in_hand' => '已完结线索',
      'active' || 'in_progress' => '推进中线索',
      'expired' => '已过期线索',
      _ => '线索变更',
    };
    add(label, [
      loops[update['loop_id']] ?? update['title'] ?? update['loop_id'],
      if (label == '线索变更') status,
      update['note'],
    ]);
  }
  for (final loop in items('new_open_loops').whereType<Map>()) {
    add('新增线索', [
      loop['title'],
      loop['context'],
      if (loop['due_day_hint'] != null) '预计 Day ${loop['due_day_hint']}',
    ]);
  }
  return rows;
}

Future<void> showDiaryLedger(
  BuildContext context,
  DiaryEntry entry,
  CharacterDetail? character,
) async {
  final rows = _ledgerRows(
    entry,
    character?.id == entry.characterId ? character : null,
  );
  await showMorphingSheet<void>(
    context,
    title: 'Day ${entry.dayIndex} 记忆增量账本',
    builder: (context, drill) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: DiaryStatusChip(entry.status)),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppTokens.box,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('这篇日记还没有记忆变更。'),
                  ),
                for (final (label, value) in rows) ...[
                  const SizedBox(height: 14),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTokens.muted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(value),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
