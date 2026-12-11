import 'package:equatable/equatable.dart';

import '../../data/diary_entry/models/diary_entry.dart';

enum DailyCreateAction { generate, edit, keyframes, render, commit }

const _keep = Object();

class DailyCreateState extends Equatable {
  const DailyCreateState({
    this.mode = 'manual',
    this.selectedOutfitIds = const {},
    this.prompt = '',
    this.currentDraft,
    this.keyframeJob,
    this.renderJob,
    this.action,
    this.errorMessage,
    this.noticeMessage,
  });
  final String mode;
  final Set<String> selectedOutfitIds;
  final String prompt;
  final DiaryEntry? currentDraft;
  final RenderJob? keyframeJob;
  final RenderJob? renderJob;
  final DailyCreateAction? action;
  final String? errorMessage;
  final String? noticeMessage;
  DailyCreateState copyWith({
    String? mode,
    Set<String>? selectedOutfitIds,
    String? prompt,
    Object? currentDraft = _keep,
    Object? keyframeJob = _keep,
    Object? renderJob = _keep,
    Object? action = _keep,
    Object? errorMessage = _keep,
    Object? noticeMessage = _keep,
  }) => DailyCreateState(
    mode: mode ?? this.mode,
    selectedOutfitIds: selectedOutfitIds ?? this.selectedOutfitIds,
    prompt: prompt ?? this.prompt,
    currentDraft: identical(currentDraft, _keep)
        ? this.currentDraft
        : currentDraft as DiaryEntry?,
    keyframeJob: identical(keyframeJob, _keep)
        ? this.keyframeJob
        : keyframeJob as RenderJob?,
    renderJob: identical(renderJob, _keep)
        ? this.renderJob
        : renderJob as RenderJob?,
    action: identical(action, _keep)
        ? this.action
        : action as DailyCreateAction?,
    errorMessage: identical(errorMessage, _keep)
        ? this.errorMessage
        : errorMessage as String?,
    noticeMessage: identical(noticeMessage, _keep)
        ? this.noticeMessage
        : noticeMessage as String?,
  );
  @override
  List<Object?> get props => [
    mode,
    selectedOutfitIds,
    prompt,
    currentDraft,
    keyframeJob,
    renderJob,
    action,
    errorMessage,
    noticeMessage,
  ];
  @override
  bool get stringify => false;
}
