import 'package:flutter_bloc/flutter_bloc.dart';

import 'state.dart';
export 'state.dart';

import 'package:ai_vlog_app/data/character/character_repository.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';

class AtelierAdjustment {
  const AtelierAdjustment({
    required this.id,
    required this.text,
    required this.createdAt,
    this.undoPatch,
  });

  final String id;
  final String text;
  final DateTime createdAt;
  final CharacterProfilePatch? undoPatch;

  bool get undoable => undoPatch != null;
}

class CharacterStudioController extends Cubit<CharacterStudioState> {
  CharacterStudioController({required this.repository})
    : super(const CharacterStudioState());

  final CharacterRepository repository;
  final Map<String, List<AtelierAdjustment>> _adjustments = {};

  List<AtelierAdjustment> adjustmentsFor(String characterId) =>
      List<AtelierAdjustment>.unmodifiable(_adjustments[characterId] ?? const []);
  List<CharacterSummary> get characters => state.characters;
  CharacterDetail? get activeCharacter => state.activeCharacter;
  bool get isLoading => state.isLoading;
  String? get errorMessage => state.errorMessage;
  int _request = 0;
  bool _current(int ticket) => !isClosed && ticket == _request;
  int _begin() {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    return ++_request;
  }

  Future<void> loadInitial() async {
    final ticket = _begin();
    try {
      final rows = List<CharacterSummary>.unmodifiable(
        await repository.listCharacters(),
      );
      if (!_current(ticket)) return;
      final id = activeCharacter?.id;
      final selected = rows.isEmpty
          ? null
          : await repository.getCharacter(
              rows.any((c) => c.id == id) ? id! : rows.first.id,
            );
      if (_current(ticket)) {
        emit(
          state.copyWith(
            characters: rows,
            activeCharacter: selected,
            isLoading: false,
          ),
        );
      }
    } catch (e) {
      if (_current(ticket)) {
        emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      }
    }
  }

  Future<void> selectCharacter(String characterId) async {
    final ticket = _begin();
    try {
      final detail = await repository.getCharacter(characterId);
      if (_current(ticket)) {
        emit(state.copyWith(activeCharacter: detail, isLoading: false));
      }
    } catch (e) {
      if (_current(ticket)) {
        emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      }
    }
  }

  Future<bool> createCharacter(CharacterCreatePayload payload) async {
    final ticket = _begin();
    try {
      final detail = await repository.createCharacter(payload);
      final rows = List<CharacterSummary>.unmodifiable(
        await repository.listCharacters(),
      );
      if (!_current(ticket)) return false;
      emit(
        state.copyWith(
          activeCharacter: detail,
          characters: rows,
          isLoading: false,
        ),
      );
      return true;
    } catch (e) {
      if (_current(ticket)) {
        emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      }
      return false;
    }
  }

  Future<CharacterDetail?> _mutateActive(
    Future<CharacterDetail> Function(CharacterDetail current) op,
  ) async {
    final current = activeCharacter;
    if (current == null) return null;
    final ticket = _begin();
    try {
      final detail = await op(current);
      final rows = List<CharacterSummary>.unmodifiable(
        await repository.listCharacters(),
      );
      if (!_current(ticket)) return null;
      emit(
        state.copyWith(
          activeCharacter: detail,
          characters: rows,
          isLoading: false,
        ),
      );
      return detail;
    } catch (e) {
      if (_current(ticket)) {
        emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      }
      return null;
    }
  }

  Future<CharacterDetail?> setAvatarFromLibrary(
    String refId, {
    String? characterId,
  }) async {
    final targetId = characterId ?? activeCharacter?.id;
    if (targetId == null) return null;
    final ticket = _begin();
    try {
      final detail = await repository.setCharacterAvatarFromLibrary(
        targetId,
        refId,
      );
      final rows = List<CharacterSummary>.unmodifiable(
        await repository.listCharacters(),
      );
      if (!_current(ticket)) return null;
      emit(
        state.copyWith(
          activeCharacter: detail,
          characters: rows,
          isLoading: false,
        ),
      );
      return detail;
    } catch (e) {
      if (_current(ticket)) {
        emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      }
      return null;
    }
  }

  Future<CharacterDetail?> uploadAvatar(
    List<int> bytes,
    String contentType, {
    String? characterId,
  }) async {
    final targetId = characterId ?? activeCharacter?.id;
    if (targetId == null) return null;
    final ticket = _begin();
    try {
      final detail = await repository.uploadCharacterAvatar(
        targetId,
        bytes,
        contentType,
      );
      final rows = List<CharacterSummary>.unmodifiable(
        await repository.listCharacters(),
      );
      if (!_current(ticket)) return null;
      emit(
        state.copyWith(
          activeCharacter: detail,
          characters: rows,
          isLoading: false,
        ),
      );
      return detail;
    } catch (e) {
      if (_current(ticket)) {
        emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      }
      return null;
    }
  }

  Future<CharacterDetail?> addWardrobeItem({
    required String name,
    String category = 'top',
    String? visualPromptTag,
    List<String>? seasonFit,
    String originNote = '从衣橱库新添置',
    String? outfitRefId,
  }) => _mutateActive(
    (c) => repository.addWardrobeItem(
      c.id,
      name: name,
      category: category,
      visualPromptTag: visualPromptTag,
      seasonFit: seasonFit,
      originNote: originNote,
      outfitRefId: outfitRefId,
    ),
  );

  Future<CharacterDetail?> bindWardrobeImageFromLibrary(
    String itemId,
    String outfitRefId,
  ) => _mutateActive(
    (c) => repository.bindWardrobeImageFromLibrary(c.id, itemId, outfitRefId),
  );

  Future<CharacterDetail?> uploadWardrobeImage(
    String itemId,
    List<int> bytes,
    String contentType,
  ) => _mutateActive(
    (c) => repository.uploadWardrobeImage(c.id, itemId, bytes, contentType),
  );

  Future<CharacterDetail?> deleteWardrobeItem(String itemId) =>
      _mutateActive((c) => repository.deleteWardrobeItem(c.id, itemId));

  Future<CharacterDetail?> uploadSceneImage(
    String sceneId,
    List<int> bytes,
    String contentType, {
    String? characterId,
  }) async {
    final targetId = characterId ?? activeCharacter?.id;
    if (targetId == null) return null;
    if (activeCharacter?.id == targetId) {
      return _mutateActive(
        (c) => repository.uploadSceneImage(c.id, sceneId, bytes, contentType),
      );
    }
    return repository.uploadSceneImage(targetId, sceneId, bytes, contentType);
  }

  Future<CharacterDetail?> uploadPetImage(
    List<int> bytes,
    String contentType, {
    String? characterId,
  }) async {
    final targetId = characterId ?? activeCharacter?.id;
    if (targetId == null) return null;
    if (activeCharacter?.id == targetId) {
      return _mutateActive(
        (c) => repository.uploadPetImage(c.id, bytes, contentType),
      );
    }
    return repository.uploadPetImage(targetId, bytes, contentType);
  }

  Future<CharacterDetail?> syncActiveWeather() =>
      _mutateActive((c) => repository.syncWeather(c.id));

  Future<CharacterDetail?> updateProfile(
    CharacterProfilePatch patch, {
    String? summary,
  }) async {
    final prev = activeCharacter;
    final updated = await _mutateActive(
      (c) => repository.updateProfile(c.id, patch),
    );
    if (updated != null && prev != null && summary != null && summary.isNotEmpty) {
      recordAdjustment(
        updated.id,
        summary,
        undoPatch: _buildUndoPatch(prev, patch),
      );
    }
    return updated;
  }

  void recordAdjustment(
    String characterId,
    String text, {
    CharacterProfilePatch? undoPatch,
  }) {
    final list = _adjustments.putIfAbsent(characterId, () => []);
    list.insert(
      0,
      AtelierAdjustment(
        id: 'adj_${DateTime.now().microsecondsSinceEpoch}',
        text: text,
        createdAt: DateTime.now(),
        undoPatch: undoPatch,
      ),
    );
    if (list.length > 10) {
      list.removeRange(10, list.length);
    }
    if (!isClosed) {
      emit(state.copyWith());
    }
  }

  Future<bool> undoAdjustment(String characterId, String adjustmentId) async {
    final list = _adjustments[characterId];
    if (list == null) return false;
    final idx = list.indexWhere((a) => a.id == adjustmentId);
    if (idx < 0) return false;
    final entry = list[idx];
    if (entry.undoPatch != null) {
      final restored = await updateProfile(entry.undoPatch!);
      if (restored == null) return false;
    }
    list.removeAt(idx);
    if (!isClosed) {
      emit(state.copyWith());
    }
    return true;
  }

  CharacterProfilePatch _buildUndoPatch(
    CharacterDetail prev,
    CharacterProfilePatch applied,
  ) {
    final prevPet = prev.pets.isNotEmpty ? prev.pets.first : null;
    return CharacterProfilePatch(
      city: applied.city != null ? prev.city : null,
      personaArchetype:
          applied.personaArchetype != null ? prev.personaArchetype : null,
      personalityAxes:
          applied.personalityAxes != null ? prev.personalityAxes : null,
      bio: applied.bio != null ? prev.bio : null,
      personalityTraits:
          applied.personalityTraits != null ? prev.personalityTraits : null,
      catchphrases: applied.catchphrases != null ? prev.catchphrases : null,
      toneStyle: applied.toneStyle != null ? prev.toneStyle : null,
      worldviewTags: applied.worldviewTags != null ? prev.worldviewTags : null,
      appearancePromptTag: applied.appearancePromptTag != null
          ? prev.appearancePromptTag
          : null,
      hasPet: applied.hasPet != null ? prev.pets.isNotEmpty : null,
      petName: applied.petName != null ? (prevPet?.name ?? '') : null,
      petSpecies: applied.petSpecies != null ? (prevPet?.species ?? '') : null,
      voiceId: applied.voiceId != null ? prev.voiceId : null,
      voiceProvider: applied.voiceProvider != null ? prev.voiceProvider : null,
      voiceParams: applied.voiceParams != null ? prev.voiceParams : null,
    );
  }

  Future<CharacterDetail?> uploadVoiceRef(
    List<int> bytes,
    String contentType,
  ) => _mutateActive((c) => repository.uploadVoiceRef(c.id, bytes, contentType));

  Future<CharacterAssetJob> startExpressionsGeneration({
    String? characterId,
    List<String>? emotions,
    String? backend,
  }) async {
    final targetId = characterId ?? activeCharacter?.id;
    if (targetId == null) {
      throw StateError('尚未选择角色');
    }
    return repository.generateExpressions(
      targetId,
      emotions: emotions,
      backend: backend,
    );
  }

  Future<CharacterAssetJob> pollAssetJob(
    String jobId, {
    String? characterId,
  }) async {
    final targetId = characterId ?? activeCharacter?.id;
    if (targetId == null) {
      throw StateError('尚未选择角色');
    }
    return repository.getAssetJob(targetId, jobId);
  }

  Future<void> refreshActiveCharacter({String? characterId}) async {
    final targetId = characterId ?? activeCharacter?.id;
    if (targetId == null) return;
    final detail = await repository.getCharacter(targetId);
    final rows = List<CharacterSummary>.unmodifiable(
      await repository.listCharacters(),
    );
    if (!isClosed && activeCharacter?.id == targetId) {
      emit(state.copyWith(activeCharacter: detail, characters: rows));
    }
  }

  void replaceActiveCharacter(CharacterDetail updated) {
    emit(state.copyWith(activeCharacter: updated));
  }
}
