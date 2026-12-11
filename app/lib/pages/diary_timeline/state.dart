import 'package:equatable/equatable.dart';

import '../../data/diary_entry/models/diary_entry.dart';

const _keep = Object();

class DiaryTimelineState extends Equatable {
  const DiaryTimelineState({
    this.characterId,
    this.entries = const [],
    this.isLoading = false,
    this.errorMessage,
  });
  final String? characterId;
  final List<DiaryEntry> entries;
  final bool isLoading;
  final String? errorMessage;
  DiaryTimelineState copyWith({
    Object? characterId = _keep,
    List<DiaryEntry>? entries,
    bool? isLoading,
    Object? errorMessage = _keep,
  }) => DiaryTimelineState(
    characterId: identical(characterId, _keep)
        ? this.characterId
        : characterId as String?,
    entries: entries ?? this.entries,
    isLoading: isLoading ?? this.isLoading,
    errorMessage: identical(errorMessage, _keep)
        ? this.errorMessage
        : errorMessage as String?,
  );
  @override
  List<Object?> get props => [characterId, entries, isLoading, errorMessage];
  @override
  bool get stringify => false;
}
