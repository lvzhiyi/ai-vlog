import 'package:flutter_bloc/flutter_bloc.dart';

import 'state.dart';
export 'state.dart';

import 'package:ai_vlog_app/data/diary_entry/diary_repository.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';

class DailyCreateController extends Cubit<DailyCreateState> {
  DailyCreateController({required this.repository})
    : super(const DailyCreateState());

  final DiaryRepository repository;
  String get mode => state.mode;
  Set<String> get selectedOutfitIds => state.selectedOutfitIds;
  String get prompt => state.prompt;
  DiaryEntry? get currentDraft => state.currentDraft;
  RenderJob? get keyframeJob => state.keyframeJob;
  RenderJob? get renderJob => state.renderJob;
  DailyCreateAction? get action => state.action;
  String? get errorMessage => state.errorMessage;
  String? get noticeMessage => state.noticeMessage;
  int _session = 0;
  bool get isBusy => action != null;
  set prompt(String text) => emit(state.copyWith(prompt: text));
  void setMode(String value) => emit(state.copyWith(mode: value));
  void toggleItemSelection(String id) {
    final next = {...selectedOutfitIds};
    if (!next.remove(id)) next.add(id);
    emit(state.copyWith(selectedOutfitIds: Set.unmodifiable(next)));
  }

  void resetForCharacter() {
    _session++;
    emit(DailyCreateState(mode: mode));
  }

  Future<void> generateDraft({
    required String characterId,
    required String userInput,
  }) async {
    await _run<void>(DailyCreateAction.generate, (session) async {
      final draft = await repository.createDraft(
        characterId: characterId,
        mode: mode,
        userInput: mode == 'manual' ? userInput : '',
        selectedItemIds: selectedOutfitIds.toList(),
      );
      if (session != _session) return;
      emit(
        state.copyWith(
          currentDraft: draft,
          keyframeJob: null,
          renderJob: null,
          noticeMessage: '分镜草稿已就绪',
        ),
      );
    });
  }

  Future<void> updateShotDialogue(int shotIndex, String newDialogue) async {
    final draft = currentDraft;
    if (draft == null || draft.status == 'committed') return;
    final updatedShots = [
      for (final shot in draft.shots)
        if (shot.shotIndex == shotIndex)
          shot.copyWith(dialogueWithTags: newDialogue)
        else
          shot,
    ];
    await _run<void>(DailyCreateAction.edit, (session) async {
      final saved = await repository.updateEntryDraft(
        entryId: draft.id,
        title: draft.title,
        shots: updatedShots,
      );
      if (session != _session) return;
      emit(
        state.copyWith(
          currentDraft: saved,
          renderJob: null,
          noticeMessage: '镜头 #$shotIndex 台词已保存',
        ),
      );
    });
  }

  Future<void> generateKeyframes() async {
    final draft = currentDraft;
    if (draft == null || draft.status == 'committed') return;
    await _run<void>(DailyCreateAction.keyframes, (session) async {
      final previous = keyframeJob;
      var job = previous != null && !previous.isDone
          ? await repository.getRenderJob(previous.id)
          : await repository.triggerKeyframes(draft.id);
      if (session != _session) return;
      emit(state.copyWith(keyframeJob: job));

      while (!job.isDone) {
        await Future<void>.delayed(const Duration(milliseconds: 650));
        if (session != _session) return;
        job = await repository.getRenderJob(job.id);
        if (session != _session) return;
        emit(state.copyWith(keyframeJob: job));
      }
      if (job.status == 'completed') {
        final refreshed = await repository.getEntry(draft.id);
        if (session != _session) return;
        emit(
          state.copyWith(
            currentDraft: refreshed,
            noticeMessage: '分镜首帧预览已生成，确认后可点击「开拍渲染」。',
          ),
        );
      } else if (job.status == 'failed') {
        emit(state.copyWith(errorMessage: job.errorMessage ?? '首帧预览生成失败'));
      }
    });
  }

  Future<void> startRender() async {
    final draft = currentDraft;
    if (draft == null || draft.status == 'committed') return;
    await _run<void>(DailyCreateAction.render, (session) async {
      // If polling lost its connection, resume the same job rather than
      // enqueueing another video for the same draft.
      final previous = renderJob;
      if (previous?.isDone == true) emit(state.copyWith(renderJob: null));
      var job = previous != null && !previous.isDone
          ? await repository.getRenderJob(previous.id)
          : await repository.triggerRender(draft.id);
      if (session != _session) return;
      emit(state.copyWith(renderJob: job));

      while (!job.isDone) {
        await Future<void>.delayed(const Duration(milliseconds: 750));
        if (session != _session) return;
        job = await repository.getRenderJob(job.id);
        if (session != _session) return;
        emit(state.copyWith(renderJob: job));
      }
      if (job.status == 'completed') {
        DiaryEntry? refreshed;
        try {
          refreshed = await repository.getEntry(draft.id);
        } catch (_) {
          refreshed = null;
        }
        if (session != _session) return;
        emit(
          state.copyWith(
            currentDraft: refreshed ?? draft,
            noticeMessage: '视频渲染完成！确认满意后可点击「确认写入日记」。',
          ),
        );
      } else if (job.status == 'failed') {
        emit(state.copyWith(errorMessage: job.errorMessage ?? '渲染失败'));
      }
    });
  }

  Future<CharacterDetail?> commitDraft(int expectedDiaryVersion) async {
    final draft = currentDraft;
    if (draft == null || draft.status == 'committed') return null;
    return _run<CharacterDetail?>(DailyCreateAction.commit, (session) async {
      final updatedCharacter = await repository.commitEntry(
        entryId: draft.id,
        expectedDiaryVersion: expectedDiaryVersion,
      );
      if (session != _session) return null;
      final committed = draft.copyWith(
        status: 'committed',
        videoUrl: renderJob?.outputVideoUrl ?? draft.videoUrl,
      );
      emit(
        state.copyWith(
          currentDraft: committed,
          noticeMessage:
              '已写入 ${updatedCharacter.name} 的 Continuity Log，推进至 Day ${updatedCharacter.currentDayIndex}！',
        ),
      );
      return updatedCharacter;
    });
  }

  Future<T?> _run<T>(
    DailyCreateAction action,
    Future<T> Function(int) run,
  ) async {
    if (isBusy) return null;
    final session = _session;
    emit(
      state.copyWith(action: action, errorMessage: null, noticeMessage: null),
    );

    try {
      return await run(session);
    } catch (e) {
      if (session == _session) emit(state.copyWith(errorMessage: e.toString()));
      return null;
    } finally {
      if (session == _session) {
        emit(state.copyWith(action: null));
      }
    }
  }

  @override
  Future<void> close() {
    _session++;
    return super.close();
  }
}
