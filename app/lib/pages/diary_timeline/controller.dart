import 'package:flutter_bloc/flutter_bloc.dart';

import 'state.dart';
export 'state.dart';

import 'package:ai_vlog_app/data/diary_entry/diary_repository.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';

class DiaryTimelineController extends Cubit<DiaryTimelineState> {
  DiaryTimelineController({required this.repository})
    : super(const DiaryTimelineState());

  final DiaryRepository repository;
  String? get characterId => state.characterId;
  List<DiaryEntry> get entries => state.entries;
  bool get isLoading => state.isLoading;
  String? get errorMessage => state.errorMessage;
  int _request = 0;
  Future<void> loadEntries(String id) async {
    final ticket = ++_request;
    emit(
      state.copyWith(
        characterId: id,
        entries: id == characterId ? entries : const [],
        isLoading: true,
        errorMessage: null,
      ),
    );
    try {
      final result = await repository.listEntries(id);
      if (!isClosed && ticket == _request) {
        emit(
          state.copyWith(
            entries: List.unmodifiable(
              result.where((e) => e.characterId == id),
            ),
            isLoading: false,
          ),
        );
      }
    } catch (_) {
      if (!isClosed && ticket == _request) {
        emit(state.copyWith(isLoading: false, errorMessage: '暂时无法读取日记，请重试。'));
      }
    }
  }
}
