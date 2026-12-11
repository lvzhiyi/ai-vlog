import 'dart:async';
import 'dart:io';

import 'package:ai_vlog_app/data/diary_entry/diary_repository.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/media/diary_media.dart';
import 'package:ai_vlog_app/pages/daily_create/controller.dart';
import 'package:ai_vlog_app/pages/diary_player/view.dart';
import 'package:ai_vlog_app/pages/diary_timeline/controller.dart';
import 'package:ai_vlog_app/pages/diary_timeline/view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

DiaryEntry _entry(String characterId) => DiaryEntry.fromJson({
  'id': 'diary-$characterId',
  'character_id': characterId,
  'title': '$characterId 的日记',
  'status': 'committed',
  'video_url': '/api/v1/entries/diary-$characterId/preview.mp4',
  'proposed_diff': {
    'new_open_loops': [
      {'title': '周末去看展'},
    ],
  },
});

class _Repository implements DiaryRepository {
  final requests = <Completer<List<DiaryEntry>>>[];
  DiaryEntry? draft;
  @override
  Future<List<DiaryEntry>> listEntries(String characterId) {
    final result = Completer<List<DiaryEntry>>();
    requests.add(result);
    return result.future;
  }

  @override
  Future<DiaryEntry> createDraft({
    required String characterId,
    required String mode,
    required String userInput,
    required List<String> selectedItemIds,
    int targetDurationSec = 22,
  }) async => draft = DiaryEntry.fromJson({
    'id': 'e_kf',
    'character_id': characterId,
    'title': '测试首帧',
    'shots': [
      {'shot_index': 1, 'dialogue_with_tags': '第一镜'},
    ],
  });

  @override
  Future<RenderJob> triggerKeyframes(String entryId) async =>
      RenderJob.fromJson({
        'id': 'job_kf',
        'entry_id': entryId,
        'status': 'completed',
        'progress': 100,
        'stage_message': '分镜首帧预览已生成',
      });

  @override
  Future<DiaryEntry> getEntry(String entryId) async => DiaryEntry.fromJson({
    ...draft!.toJson(),
    'shots': [
      {
        'shot_index': 1,
        'dialogue_with_tags': '第一镜',
        'keyframe_url': '/api/v1/entries/$entryId/keyframes/1.png',
      },
    ],
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'timeline combines search, video and memory filters without mixing characters',
    (tester) async {
      final repo = _Repository();
      final model = DiaryTimelineController(repository: repo);
      addTearDown(model.close);
      Widget timeline(String id) => MaterialApp(
        home: Scaffold(
          body: DiaryTimelineView(characterId: id, viewModel: model),
        ),
      );
      await tester.pumpWidget(timeline('a'));
      final saved = _entry('a')
          .copyWith(title: '旧作', dayIndex: 2, entryDate: '2026-12-12');
      final pending = saved.copyWith(
        id: 'new',
        title: '桌边',
        status: 'rendered',
        dayIndex: 3,
      );
      repo.requests.last.complete([
        pending,
        pending.copyWith(id: 'draft', videoUrl: null),
        saved,
      ]);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '第 3 天');
      await tester.pump();
      expect(find.text('2 篇'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilterChip, '有成片'));
      await tester.pumpAndSettle();
      expect(find.text('1 篇'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilterChip, '已写入记忆'));
      await tester.pumpAndSettle();
      expect(find.text('没有符合条件的日记'), findsOneWidget);
      await tester.tap(find.text('清除搜索和筛选'));
      await tester.pumpAndSettle();
      expect(find.text('3 篇'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '桌边');
      await tester.pump();
      expect(find.text('2 篇'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '2026/12/12');
      await tester.pump();
      expect(find.text('3 篇'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilterChip, '待写入'));
      await tester.pumpAndSettle();
      expect(find.text('2 篇'), findsOneWidget);
      await tester.pumpWidget(timeline('b'));
      repo.requests.last.complete([_entry('b')]);
      await tester.pumpAndSettle();
      expect(find.text('1 篇'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    },
  );

  test(
    'switch clears the previous character and ignores an older response',
    () async {
      final repo = _Repository();
      final model = DiaryTimelineController(repository: repo);
      final initial = model.loadEntries('a');
      repo.requests.last.complete([_entry('a')]);
      await initial;
      final stale = model.loadEntries('a');
      final latest = model.loadEntries('b');
      expect(model.entries, isEmpty);
      repo.requests.last.complete([_entry('b')]);
      await latest;
      repo.requests[1].completeError(StateError('late response'));
      await stale;
      expect(model.entries.single.characterId, 'b');
      expect(model.errorMessage, isNull);
      await model.close();
    },
  );

  test(
    'mock and missing URLs are suppressed while real relative media resolves',
    () {
      expect(diaryVideoUri(null), isNull);
      expect(diaryVideoUri('mock://preview'), isNull);
      expect(
        diaryVideoUri('https://server/api/v1/entries/42/preview.mp4?v=1'),
        Uri.parse('https://server/api/v1/entries/42/preview.mp4?v=1'),
      );
      expect(
        diaryVideoUri('/media/vlog.mp4', baseUrl: 'http://server:8000'),
        Uri.parse('http://server:8000/media/vlog.mp4'),
      );
    },
  );

  test('captions track fractional shot boundaries and seeking backwards', () {
    final shots = [
      VlogShot.fromJson({'duration_sec': 1.25, 'subtitle_text': '第一镜'}),
      VlogShot.fromJson({
        'duration_sec': 2,
        'dialogue_with_tags': '[breath] 第二镜',
      }),
    ];
    expect(diaryCaptionAt(shots, const Duration(milliseconds: 1250)), '第二镜');
    expect(diaryCaptionAt(shots, const Duration(milliseconds: 1249)), '第一镜');
    expect(diaryCaptionAt(shots, const Duration(milliseconds: 3250)), isEmpty);
  });

  testWidgets(
    'mock preview has no export and still opens the real ledger on swipe',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DiaryPlayerView(entry: _entry('a').copyWith(videoUrl: null)),
        ),
      );
      expect(find.text('暂无可播放的成片'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, '保存无水印'))
            .onPressed,
        isNull,
      );
      await tester.drag(find.text('上滑或轻点查看今日变更'), const Offset(0, -110));
      await tester.pumpAndSettle();
      expect(find.text('周末去看展'), findsOneWidget);
      expect(find.text('新增线索'), findsOneWidget);
    },
  );

  for (final denied in [false, true]) {
    test(
      'downloaded bytes and scratch cleanup after ${denied ? 'denied' : 'successful'} gallery write',
      () async {
        final cache = await Directory.systemTemp.createTemp('diary_test_');
        addTearDown(() => cache.delete(recursive: true));
        final bytes = [1, 2, 3, 4];
        var writes = 0;
        final save = saveDiaryVideo(
          Uri.parse('https://server/media.mp4'),
          temporaryDirectory: () async => cache,
          download: (uri, path) async {
            await File(path).writeAsBytes(bytes);
          },
          putVideo: (path) async {
            writes++;
            expect(await File(path).readAsBytes(), bytes);
            if (denied) throw StateError('access denied');
          },
        );
        if (denied) {
          await expectLater(save, throwsStateError);
        } else {
          await save;
        }
        expect(writes, 1);
        expect(cache.listSync(), isEmpty);
      },
    );
  }

  test('resolveApiUrl resolves relative and absolute URLs while rejecting placeholders', () {
    expect(resolveApiUrl(null), isNull);
    expect(resolveApiUrl('mock://preview'), isNull);
    expect(resolveApiUrl('oss://bucket/avatar.png'), isNull);
    expect(resolveApiUrl('mood_desk.png'), isNull);
    expect(resolveApiUrl('pet_cat_1.png'), isNull);
    expect(resolveApiUrl('//cdn.example.com/a.png'), isNull);
    expect(
      resolveApiUrl(
        '/api/v1/characters/c1/assets/avatar.png',
        baseUrl: 'http://127.0.0.1:8000',
      ),
      'http://127.0.0.1:8000/api/v1/characters/c1/assets/avatar.png',
    );
    expect(
      resolveApiUrl('https://cdn.example.com/a.png'),
      'https://cdn.example.com/a.png',
    );
  });

  test(
    'DailyCreateController.generateKeyframes refreshes draft with keyframeUrl',
    () async {
      final repo = _Repository();
      final ctrl = DailyCreateController(repository: repo);
      await ctrl.generateDraft(characterId: 'c1', userInput: '今天阴天');
      expect(ctrl.currentDraft?.coverImageUrl, isNull);
      await ctrl.generateKeyframes();
      expect(ctrl.errorMessage, isNull);
      expect(
        ctrl.currentDraft?.coverImageUrl,
        '/api/v1/entries/e_kf/keyframes/1.png',
      );
      await ctrl.close();
    },
  );
}
