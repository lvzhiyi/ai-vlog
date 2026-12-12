import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/net/api_client.dart';
import 'package:uuid/uuid.dart';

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
  final _pendingRequests = <(String, String), String>{};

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
  Future<RenderJob> triggerKeyframes(String entryId) =>
      _triggerJob(entryId, 'keyframes');

  @override
  Future<RenderJob> triggerRender(String entryId) =>
      _triggerJob(entryId, 'render');

  Future<RenderJob> _triggerJob(String entryId, String operation) async {
    final key = (entryId, operation);
    // Keep the same ID when a lost response leaves the enqueue result unknown.
    final requestId = _pendingRequests.putIfAbsent(key, const Uuid().v4);
    try {
      final job = RenderJob.fromJson(
        await apiClient.request(
          '/entries/${Uri.encodeComponent(entryId)}/$operation',
          method: 'POST',
          expected: const {200, 202},
          body: {'request_id': requestId},
        ),
      );
      if (_pendingRequests[key] == requestId) _pendingRequests.remove(key);
      return job;
    } on ApiException catch (e) {
      if (e.statusCode >= 400 &&
          e.statusCode < 500 &&
          _pendingRequests[key] == requestId) {
        _pendingRequests.remove(key);
      }
      rethrow;
    }
  }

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
