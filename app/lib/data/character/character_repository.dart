import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/net/api_client.dart';

abstract interface class CharacterRepository {
  Future<List<CharacterSummary>> listCharacters();
  Future<CharacterDetail> getCharacter(String characterId);
  Future<CharacterDetail> createCharacter(CharacterCreatePayload payload);
  Future<MediaLibraryPage> listCharacterRefs({
    String category = '',
    String query = '',
    int offset = 0,
    int limit = 36,
  });
  Future<MediaLibraryPage> listOutfits({
    String category = '',
    String query = '',
    int offset = 0,
    int limit = 36,
  });
  Future<CharacterDetail> setCharacterAvatarFromLibrary(
    String characterId,
    String refId,
  );
  Future<CharacterDetail> uploadCharacterAvatar(
    String characterId,
    List<int> bytes,
    String contentType,
  );
  Future<CharacterDetail> addWardrobeItem(
    String characterId, {
    required String name,
    String category = 'top',
    String? visualPromptTag,
    List<String>? seasonFit,
    String originNote = '从衣橱库新添置',
    String? outfitRefId,
  });
  Future<CharacterDetail> bindWardrobeImageFromLibrary(
    String characterId,
    String itemId,
    String outfitRefId,
  );
  Future<CharacterDetail> uploadWardrobeImage(
    String characterId,
    String itemId,
    List<int> bytes,
    String contentType,
  );
  Future<CharacterDetail> deleteWardrobeItem(String characterId, String itemId);
  Future<CharacterDetail> uploadSceneImage(
    String characterId,
    String sceneId,
    List<int> bytes,
    String contentType,
  );
  Future<CharacterDetail> uploadPetImage(
    String characterId,
    List<int> bytes,
    String contentType,
  );
  Future<CharacterDetail> syncWeather(String characterId);
  Future<List<PersonaArchetype>> listArchetypes();
  Future<PersonaSuggestion> suggestPersona({
    required String name,
    String ageDisplay = '24岁',
    String gender = 'female',
    String city = '上海',
    String occupation = '自由创作者',
    String? personaArchetype,
    PersonalityAxes? personalityAxes,
    String inspiration = '',
  });
  Future<CharacterDetail> updateProfile(
    String characterId,
    CharacterProfilePatch patch,
  );
  Future<CharacterAssetJob> generateExpressions(
    String characterId, {
    List<String>? emotions,
    String? backend,
  });
  Future<CharacterAssetJob> getAssetJob(String characterId, String jobId);
  Future<VoiceCatalog> listVoices({String? archetype});
  Future<VoicePreviewResult> previewVoice({
    required String voiceId,
    required String text,
    String emotion = 'neutral',
    VoiceParams? params,
    String? characterId,
  });
  Future<CharacterDetail> uploadVoiceRef(
    String characterId,
    List<int> bytes,
    String contentType,
  );
}

class ApiCharacterRepository implements CharacterRepository {
  ApiCharacterRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<List<CharacterSummary>> listCharacters() async =>
      (await apiClient.request<List<dynamic>>('/characters'))
          .map((e) => CharacterSummary.fromJson(e as Map<String, dynamic>))
          .toList();

  @override
  Future<CharacterDetail> getCharacter(String characterId) async =>
      CharacterDetail.fromJson(
        await apiClient.request(
          '/characters/${Uri.encodeComponent(characterId)}',
        ),
      );

  @override
  Future<CharacterDetail> createCharacter(
    CharacterCreatePayload payload,
  ) async => CharacterDetail.fromJson(
    await apiClient.request(
      '/characters',
      method: 'POST',
      body: payload.toJson(),
      expected: const {200, 201},
    ),
  );

  @override
  Future<MediaLibraryPage> listCharacterRefs({
    String category = '',
    String query = '',
    int offset = 0,
    int limit = 36,
  }) async => MediaLibraryPage.fromJson(
    await apiClient.request<Map<String, dynamic>>(
      '/assets/character-refs',
      queryParameters: {
        'category': category,
        'q': query,
        'offset': offset,
        'limit': limit,
      },
    ),
  );

  @override
  Future<MediaLibraryPage> listOutfits({
    String category = '',
    String query = '',
    int offset = 0,
    int limit = 36,
  }) async => MediaLibraryPage.fromJson(
    await apiClient.request<Map<String, dynamic>>(
      '/assets/outfits',
      queryParameters: {
        'category': category,
        'q': query,
        'offset': offset,
        'limit': limit,
      },
    ),
  );

  @override
  Future<CharacterDetail> setCharacterAvatarFromLibrary(
    String characterId,
    String refId,
  ) async => CharacterDetail.fromJson(
    await apiClient.request(
      '/characters/${Uri.encodeComponent(characterId)}/avatar',
      method: 'PUT',
      body: {'ref_id': refId},
    ),
  );

  @override
  Future<CharacterDetail> uploadCharacterAvatar(
    String characterId,
    List<int> bytes,
    String contentType,
  ) async => CharacterDetail.fromJson(
    await apiClient.uploadBytes(
      '/characters/${Uri.encodeComponent(characterId)}/avatar',
      bytes: bytes,
      contentType: contentType,
    ),
  );

  @override
  Future<CharacterDetail> addWardrobeItem(
    String characterId, {
    required String name,
    String category = 'top',
    String? visualPromptTag,
    List<String>? seasonFit,
    String originNote = '从衣橱库新添置',
    String? outfitRefId,
  }) async => CharacterDetail.fromJson(
    await apiClient.request(
      '/characters/${Uri.encodeComponent(characterId)}/wardrobe',
      method: 'POST',
      expected: const {200, 201},
      body: {
        'name': name,
        'category': category,
        'visual_prompt_tag': ?visualPromptTag,
        'season_fit': ?seasonFit,
        'origin_note': originNote,
        'outfit_ref_id': ?outfitRefId,
      },
    ),
  );

  @override
  Future<CharacterDetail> bindWardrobeImageFromLibrary(
    String characterId,
    String itemId,
    String outfitRefId,
  ) async => CharacterDetail.fromJson(
    await apiClient.request(
      '/characters/${Uri.encodeComponent(characterId)}/wardrobe/${Uri.encodeComponent(itemId)}/image',
      method: 'PUT',
      body: {'outfit_ref_id': outfitRefId},
    ),
  );

  @override
  Future<CharacterDetail> uploadWardrobeImage(
    String characterId,
    String itemId,
    List<int> bytes,
    String contentType,
  ) async => CharacterDetail.fromJson(
    await apiClient.uploadBytes(
      '/characters/${Uri.encodeComponent(characterId)}/wardrobe/${Uri.encodeComponent(itemId)}/image',
      bytes: bytes,
      contentType: contentType,
    ),
  );

  @override
  Future<CharacterDetail> deleteWardrobeItem(
    String characterId,
    String itemId,
  ) async => CharacterDetail.fromJson(
    await apiClient.request(
      '/characters/${Uri.encodeComponent(characterId)}/wardrobe/${Uri.encodeComponent(itemId)}',
      method: 'DELETE',
    ),
  );

  @override
  Future<CharacterDetail> uploadSceneImage(
    String characterId,
    String sceneId,
    List<int> bytes,
    String contentType,
  ) async => CharacterDetail.fromJson(
    await apiClient.uploadBytes(
      '/characters/${Uri.encodeComponent(characterId)}/scenes/${Uri.encodeComponent(sceneId)}/image',
      bytes: bytes,
      contentType: contentType,
    ),
  );

  @override
  Future<CharacterDetail> uploadPetImage(
    String characterId,
    List<int> bytes,
    String contentType,
  ) async => CharacterDetail.fromJson(
    await apiClient.uploadBytes(
      '/characters/${Uri.encodeComponent(characterId)}/pet/image',
      bytes: bytes,
      contentType: contentType,
    ),
  );

  @override
  Future<CharacterDetail> syncWeather(String characterId) async =>
      CharacterDetail.fromJson(
        await apiClient.request(
          '/characters/${Uri.encodeComponent(characterId)}/weather/sync',
          method: 'POST',
          body: <String, dynamic>{},
        ),
      );

  @override
  Future<List<PersonaArchetype>> listArchetypes() async =>
      (await apiClient.request<List<dynamic>>('/characters/archetypes'))
          .map(
            (e) => PersonaArchetype.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();

  @override
  Future<PersonaSuggestion> suggestPersona({
    required String name,
    String ageDisplay = '24岁',
    String gender = 'female',
    String city = '上海',
    String occupation = '自由创作者',
    String? personaArchetype,
    PersonalityAxes? personalityAxes,
    String inspiration = '',
  }) async => PersonaSuggestion.fromJson(
    await apiClient.request<Map<String, dynamic>>(
      '/characters/persona-suggest',
      method: 'POST',
      body: {
        'name': name,
        'age_display': ageDisplay,
        'gender': gender,
        'city': city,
        'occupation': occupation,
        'persona_archetype': ?personaArchetype,
        if (personalityAxes != null)
          'personality_axes': personalityAxes.toJson(),
        'inspiration': inspiration,
      },
    ),
  );

  @override
  Future<CharacterDetail> updateProfile(
    String characterId,
    CharacterProfilePatch patch,
  ) async => CharacterDetail.fromJson(
    await apiClient.request<Map<String, dynamic>>(
      '/characters/${Uri.encodeComponent(characterId)}/profile',
      method: 'PATCH',
      body: patch.toJson(),
    ),
  );

  @override
  Future<CharacterAssetJob> generateExpressions(
    String characterId, {
    List<String>? emotions,
    String? backend,
  }) async => CharacterAssetJob.fromJson(
    await apiClient.request<Map<String, dynamic>>(
      '/characters/${Uri.encodeComponent(characterId)}/expressions/generate',
      method: 'POST',
      expected: const {200, 202},
      body: {
        if (emotions != null && emotions.isNotEmpty) 'emotions': emotions,
        'backend': ?backend,
      },
    ),
  );

  @override
  Future<CharacterAssetJob> getAssetJob(
    String characterId,
    String jobId,
  ) async => CharacterAssetJob.fromJson(
    await apiClient.request<Map<String, dynamic>>(
      '/characters/${Uri.encodeComponent(characterId)}/asset-jobs/${Uri.encodeComponent(jobId)}',
    ),
  );

  @override
  Future<VoiceCatalog> listVoices({String? archetype}) async =>
      VoiceCatalog.fromJson(
        await apiClient.request<Map<String, dynamic>>(
          '/voices',
          queryParameters: {
            if (archetype != null && archetype.isNotEmpty)
              'archetype': archetype,
          },
        ),
      );

  @override
  Future<VoicePreviewResult> previewVoice({
    required String voiceId,
    required String text,
    String emotion = 'neutral',
    VoiceParams? params,
    String? characterId,
  }) async => VoicePreviewResult.fromJson(
    await apiClient.request<Map<String, dynamic>>(
      '/voices/preview',
      method: 'POST',
      body: {
        'voice_id': voiceId,
        'text': text,
        'emotion': emotion,
        if (params != null) 'params': params.toJson(),
        'character_id': ?characterId,
      },
    ),
  );

  @override
  Future<CharacterDetail> uploadVoiceRef(
    String characterId,
    List<int> bytes,
    String contentType,
  ) async => CharacterDetail.fromJson(
    await apiClient.uploadBytes(
      '/characters/${Uri.encodeComponent(characterId)}/voice-ref',
      bytes: bytes,
      contentType: contentType,
    ),
  );
}
