import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/net/api_client.dart';

abstract interface class DiaryRepository {
  Future<List<DiaryEntry>> listEntries(String characterId);

  Future<DiaryEntry> getEntry(String entryId);

  Future<DiaryEntry> createDraft({
    required String characterId,
    required String mode,
    required String userInput,
    required List<String> selectedItemIds,
    int targetDurationSec = 22,
  });

  Future<DiaryEntry> updateEntryDraft({
    required String entryId,
    required String title,
    required List<VlogShot> shots,
  });

  Future<RenderJob> triggerKeyframes(String entryId);

  Future<RenderJob> triggerRender(String entryId);

  Future<RenderJob> getRenderJob(String jobId);

  Future<CharacterDetail> commitEntry({
    required String entryId,
    int? expectedDiaryVersion,
  });
}

class ApiDiaryRepository implements DiaryRepository {
  ApiDiaryRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<List<DiaryEntry>> listEntries(String characterId) async =>
      (await apiClient.request<List<dynamic>>(
        '/characters/${Uri.encodeComponent(characterId)}/entries',
      )).map((e) => DiaryEntry.fromJson(e as Map<String, dynamic>)).toList();

  @override
  Future<DiaryEntry> getEntry(String entryId) async => DiaryEntry.fromJson(
    await apiClient.request('/entries/${Uri.encodeComponent(entryId)}'),
  );

  @override
  Future<DiaryEntry> createDraft({
    required String characterId,
    required String mode,
    required String userInput,
    required List<String> selectedItemIds,
    int targetDurationSec = 22,
  }) async => DiaryEntry.fromJson(
    await apiClient.request(
      '/characters/${Uri.encodeComponent(characterId)}/entries/draft',
      method: 'POST',
      expected: const {200, 201},
      body: {
        'mode': mode,
        'user_input': userInput,
        'selected_item_ids': selectedItemIds,
        'target_duration_sec': targetDurationSec,
      },
    ),
  );

  @override
  Future<DiaryEntry> updateEntryDraft({
    required String entryId,
    required String title,
    required List<VlogShot> shots,
  }) async => DiaryEntry.fromJson(
    await apiClient.request(
      '/entries/${Uri.encodeComponent(entryId)}',
      method: 'PUT',
      body: {'title': title, 'shots': shots.map((s) => s.toJson()).toList()},
    ),
  );

  @override
  Future<RenderJob> triggerKeyframes(String entryId) async =>
      RenderJob.fromJson(
        await apiClient.request(
          '/entries/${Uri.encodeComponent(entryId)}/keyframes',
          method: 'POST',
          expected: const {200, 202},
          body: <String, dynamic>{},
        ),
      );

  @override
  Future<RenderJob> triggerRender(String entryId) async => RenderJob.fromJson(
    await apiClient.request(
      '/entries/${Uri.encodeComponent(entryId)}/render',
      method: 'POST',
      expected: const {200, 202},
      body: <String, dynamic>{},
    ),
  );

  @override
  Future<RenderJob> getRenderJob(String jobId) async => RenderJob.fromJson(
    await apiClient.request('/jobs/${Uri.encodeComponent(jobId)}'),
  );

  @override
  Future<CharacterDetail> commitEntry({
    required String entryId,
    int? expectedDiaryVersion,
  }) async {
    final result = await apiClient.request<Map<String, dynamic>>(
      '/entries/${Uri.encodeComponent(entryId)}/commit',
      method: 'POST',
      body: {'expected_diary_version': ?expectedDiaryVersion},
    );
    return CharacterDetail.fromJson(
      result['character'] as Map<String, dynamic>,
    );
  }
}
