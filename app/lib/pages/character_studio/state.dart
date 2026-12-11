import 'package:equatable/equatable.dart';

import '../../data/character/models/character.dart';

const _keep = Object();

class CharacterStudioState extends Equatable {
  const CharacterStudioState({
    this.characters = const [],
    this.activeCharacter,
    this.isLoading = false,
    this.errorMessage,
  });
  final List<CharacterSummary> characters;
  final CharacterDetail? activeCharacter;
  final bool isLoading;
  final String? errorMessage;
  CharacterStudioState copyWith({
    List<CharacterSummary>? characters,
    Object? activeCharacter = _keep,
    bool? isLoading,
    Object? errorMessage = _keep,
  }) => CharacterStudioState(
    characters: characters ?? this.characters,
    activeCharacter: identical(activeCharacter, _keep)
        ? this.activeCharacter
        : activeCharacter as CharacterDetail?,
    isLoading: isLoading ?? this.isLoading,
    errorMessage: identical(errorMessage, _keep)
        ? this.errorMessage
        : errorMessage as String?,
  );
  @override
  List<Object?> get props => [
    characters,
    activeCharacter,
    isLoading,
    errorMessage,
  ];
  @override
  bool get stringify => false;
}
