import '../../data/character/models/character.dart';
import '../../data/diary_entry/models/diary_entry.dart';
import '../../data/diary_entry/diary_repository.dart';
import '../character_studio/controller.dart';
import '../daily_create/controller.dart';
import '../diary_timeline/controller.dart';

/// Coordinates changes that span the three persistent tabs.
class HomeController {
  HomeController(this.studio, this.daily, this.timeline, this.diary);
  final CharacterStudioController studio;
  final DailyCreateController daily;
  final DiaryTimelineController timeline;
  final DiaryRepository diary;
  Future<void> initialize() async {
    await studio.loadInitial();
    if (studio.isClosed) return;
    _draftOwner = studio.activeCharacter?.id;
    final activeId = studio.activeCharacter?.id;
    if (activeId != null) {
      await timeline.loadEntries(activeId);
    }
  }

  String? _draftOwner;
  void onCharacterChanged() {
    if (studio.isClosed) return;
    if (_draftOwner != studio.activeCharacter?.id) {
      daily.resetForCharacter();
      _draftOwner = studio.activeCharacter?.id;
    }
    final activeId = studio.activeCharacter?.id;
    if (activeId != null) {
      timeline.loadEntries(activeId);
    }
  }

  void onEntryCommitted(CharacterDetail updatedCharacter) {
    if (studio.isClosed || updatedCharacter.id != studio.activeCharacter?.id) {
      return;
    }
    studio.replaceActiveCharacter(updatedCharacter);
    timeline.loadEntries(updatedCharacter.id);
  }

  Future<void> commitTimeline(DiaryEntry entry) async {
    final active = studio.activeCharacter;
    if (active == null || active.id != entry.characterId) {
      throw StateError('角色已切换');
    }
    final updated = daily.currentDraft?.id == entry.id
        ? await daily.commitDraft(active.diaryVersion)
        : await diary.commitEntry(
            entryId: entry.id,
            expectedDiaryVersion: active.diaryVersion,
          );
    if (updated == null) throw StateError('未能写入');
    if (!studio.isClosed) {
      onEntryCommitted(updated);
    }
  }
}
