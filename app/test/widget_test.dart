import 'dart:async';

import 'package:skeletonizer/skeletonizer.dart';
import 'package:ai_vlog_app/data/character/character_repository.dart';
import 'package:ai_vlog_app/data/diary_entry/diary_repository.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCharacterRepository implements CharacterRepository {
  CharacterDetail _detail = CharacterDetail.fromJson({
    'id': 'char_linxiaoxia_001',
    'name': '林小夏',
    'city': '上海',
    'avatar_url': null,
    'voice_id': 'voice_lxx_clone_v2',
    'diary_version': 1,
    'continuity_state': {
      'current_day_index': 12,
      'core_profile': {'occupation': '自由平面设计师'},
      'environment_state': {
        'current_date': '2026-11-30',
        'weather': '小雨转阴',
        'temperature_c': 11,
        'physical_mood': '刚改完稿子有点疲惫',
      },
      'pets': [
        {
          'pet_id': 'pet_meiqiou',
          'name': '煤球',
          'species': 'cat',
          'recent_status': '剪完指甲正在冷战',
        },
      ],
      'wardrobe_and_inventory': [
        {
          'item_id': 'cloth_knit_olive',
          'category': 'outerwear',
          'name': '橄榄绿粗针织开衫',
          'wear_count': 1,
          'last_worn_day': 11,
          'origin_note': '降温穿搭',
        },
      ],
      'episodic_memory': {
        'open_loops': [
          {
            'loop_id': 'loop_lamp_delivery',
            'title': '第10天淘的二手复古台灯快递',
            'status': 'active',
            'created_day': 10,
            'due_day_hint': 12,
            'context': '今天同城闪送送到',
          },
        ],
      },
    },
  });

  @override
  Future<List<CharacterSummary>> listCharacters() async {
    return [
      CharacterSummary(
        id: _detail.id,
        name: _detail.name,
        city: _detail.city,
        avatarUrl: null,
        voiceId: _detail.voiceId,
        diaryVersion: _detail.diaryVersion,
        currentDayIndex: _detail.currentDayIndex,
        currentDate: _detail.currentDate,
        weather: _detail.weather,
        temperatureC: _detail.temperatureC,
        petCount: 1,
        wardrobeCount: 1,
        activeLoopCount: 1,
      ),
    ];
  }

  @override
  Future<CharacterDetail> getCharacter(String characterId) async => _detail;

  @override
  Future<CharacterDetail> createCharacter(
    CharacterCreatePayload payload,
  ) async {
    _detail = CharacterDetail(
      id: 'char_new',
      name: payload.name,
      city: payload.city,
      avatarUrl: null,
      voiceId: payload.voiceId,
      diaryVersion: 1,
      continuityState: const {'current_day_index': 1},
    );
    return _detail;
  }

  @override
  Future<MediaLibraryPage> listCharacterRefs({
    String category = '',
    String query = '',
    int offset = 0,
    int limit = 36,
  }) async => const MediaLibraryPage(
    categories: [],
    total: 0,
    offset: 0,
    limit: 36,
    items: [],
  );

  @override
  Future<MediaLibraryPage> listOutfits({
    String category = '',
    String query = '',
    int offset = 0,
    int limit = 36,
  }) async => const MediaLibraryPage(
    categories: [],
    total: 0,
    offset: 0,
    limit: 36,
    items: [],
  );

  @override
  Future<CharacterDetail> setCharacterAvatarFromLibrary(
    String characterId,
    String refId,
  ) async => _detail;

  @override
  Future<CharacterDetail> uploadCharacterAvatar(
    String characterId,
    List<int> bytes,
    String contentType,
  ) async => _detail;

  @override
  Future<CharacterDetail> addWardrobeItem(
    String characterId, {
    required String name,
    String category = 'top',
    String? visualPromptTag,
    List<String>? seasonFit,
    String originNote = '从衣橱库新添置',
    String? outfitRefId,
  }) async => _detail;

  @override
  Future<CharacterDetail> bindWardrobeImageFromLibrary(
    String characterId,
    String itemId,
    String outfitRefId,
  ) async => _detail;

  @override
  Future<CharacterDetail> uploadWardrobeImage(
    String characterId,
    String itemId,
    List<int> bytes,
    String contentType,
  ) async => _detail;

  @override
  Future<CharacterDetail> deleteWardrobeItem(
    String characterId,
    String itemId,
  ) async => _detail;

  @override
  Future<CharacterDetail> uploadSceneImage(
    String characterId,
    String sceneId,
    List<int> bytes,
    String contentType,
  ) async => _detail;

  @override
  Future<CharacterDetail> uploadPetImage(
    String characterId,
    List<int> bytes,
    String contentType,
  ) async => _detail;

  @override
  Future<CharacterDetail> syncWeather(String characterId) async => _detail;

  @override
  Future<List<PersonaArchetype>> listArchetypes() async => const [];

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
  }) async => const PersonaSuggestion(
    personaArchetype: 'relaxed_sarcastic',
    personalityAxes: PersonalityAxes(),
    bio: '松弛日常博主',
    personalityTraits: ['真诚'],
    catchphrases: ['怎么说呢'],
    toneStyle: '自然',
    worldviewTags: ['慢生活'],
    appearancePromptTag: '日常居家',
    recommendedVoiceId: 'Vivian',
    auditionLine: '你好呀',
  );

  @override
  Future<CharacterDetail> updateProfile(
    String characterId,
    CharacterProfilePatch patch,
  ) async => _detail;

  @override
  Future<CharacterAssetJob> generateExpressions(
    String characterId, {
    List<String>? emotions,
    String? backend,
  }) async => CharacterAssetJob(
    id: 'job_expr_1',
    characterId: characterId,
    jobType: 'expressions',
    status: 'completed',
    progress: 100,
  );

  @override
  Future<CharacterAssetJob> getAssetJob(
    String characterId,
    String jobId,
  ) async => CharacterAssetJob(
    id: jobId,
    characterId: characterId,
    jobType: 'expressions',
    status: 'completed',
    progress: 100,
  );

  @override
  Future<VoiceCatalog> listVoices({String? archetype}) async =>
      const VoiceCatalog(provider: 'mock');

  @override
  Future<VoicePreviewResult> previewVoice({
    required String voiceId,
    required String text,
    String emotion = 'neutral',
    VoiceParams? params,
    String? characterId,
  }) async => VoicePreviewResult(
    audioUrl: '/api/v1/voices/previews/mock.wav',
    durationSec: 1.5,
    providerUsed: 'mock',
    fallbackUsed: false,
    voiceId: voiceId,
    emotion: emotion,
    params: params ?? const VoiceParams(),
  );

  @override
  Future<CharacterDetail> uploadVoiceRef(
    String characterId,
    List<int> bytes,
    String contentType,
  ) async => _detail;
}

class _FakeDiaryRepository implements DiaryRepository {
  final gate = Completer<void>();
  final List<DiaryEntry> _entries = [];

  @override
  Future<List<DiaryEntry>> listEntries(String characterId) async =>
      List.unmodifiable(_entries);

  @override
  Future<DiaryEntry> getEntry(String entryId) async =>
      _entries.lastWhere((e) => e.id == entryId);

  @override
  Future<DiaryEntry> createDraft({
    required String characterId,
    required String mode,
    required String userInput,
    required List<String> selectedItemIds,
    int targetDurationSec = 22,
  }) async {
    await gate.future;
    final draft = DiaryEntry(
      id: 'entry_12',
      characterId: characterId,
      dayIndex: 12,
      entryDate: '2026-11-30',
      title: '忍住没喝奶茶，台灯到了',
      userInput: userInput,
      status: 'draft',
      shots: const [
        VlogShot(
          shotIndex: 1,
          shotType: 'selfie_talking',
          durationSec: 8,
          cameraRig: 'handheld_front_cam',
          sceneAnchorId: 'scene_desk_01',
          refAssetIds: ['face_sheet'],
          visualGenerationPrompt: 'selfie',
          dialogueWithTags: '[breath] 讲真今天好想喝奶茶但忍住了',
          ttsEmotion: 'warm',
          ambientSfx: 'rain',
          subtitleText: '忍住没喝奶茶',
        ),
      ],
      proposedDiff: const {'new_day_summary': '忍住没喝奶茶，二手台灯到货'},
      selectedOutfitIds: selectedItemIds,
      storyboardPath: null,
      videoUrl: null,
    );
    _entries.add(draft);
    return draft;
  }

  @override
  Future<DiaryEntry> updateEntryDraft({
    required String entryId,
    required String title,
    required List<VlogShot> shots,
  }) async {
    final saved = DiaryEntry.fromJson({
      ..._entries.last.toJson(),
      'shots': shots.map((s) => s.toJson()).toList(),
    });
    _entries[_entries.length - 1] = saved;
    return saved;
  }

  @override
  Future<RenderJob> triggerKeyframes(String entryId) async {
    return RenderJob.fromJson({
      'id': 'kf',
      'entry_id': entryId,
      'status': 'completed',
      'progress': 100,
    });
  }

  @override
  Future<RenderJob> triggerRender(String entryId) async {
    return RenderJob.fromJson({
      'id': 'r',
      'entry_id': entryId,
      'status': 'completed',
      'progress': 100,
    });
  }

  @override
  Future<RenderJob> getRenderJob(String jobId) async {
    throw UnimplementedError();
  }

  @override
  Future<CharacterDetail> commitEntry({
    required String entryId,
    int? expectedDiaryVersion,
  }) async {
    _entries[_entries.length - 1] = DiaryEntry.fromJson({
      ..._entries.last.toJson(),
      'status': 'committed',
    });
    return CharacterDetail.fromJson({
      'id': _entries.last.characterId,
      'name': '林小夏',
      'city': '上海',
      'diary_version': 2,
      'continuity_state': {'current_day_index': 13},
    });
  }
}

class _PreviewCharacters extends _FakeCharacterRepository {
  _PreviewCharacters(this.count);
  final int count;
  int detailReads = 0;
  @override
  Future<List<CharacterSummary>> listCharacters() async => [
    for (final name in ['A', 'B', 'C'].take(count))
      CharacterSummary(id: name, name: name, city: '测试'),
  ];
  @override
  Future<CharacterDetail> getCharacter(String characterId) async {
    detailReads++;
    return CharacterDetail(id: characterId, name: characterId, city: '测试');
  }
}

class _LoadingCharacters extends _FakeCharacterRepository {
  final ready = Completer<void>();

  @override
  Future<List<CharacterSummary>> listCharacters() async {
    await ready.future;
    return super.listCharacters();
  }
}

void main() {
  for (final width in [320.0, 400.0]) {
    testWidgets('Studio loading layout aligns with content at width $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 880);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final repo = _LoadingCharacters();
      await tester.pumpWidget(
        AiVlogApp(
          characterRepository: repo,
          diaryRepository: _FakeDiaryRepository(),
        ),
      );
      await tester.pump();
      final heading = find.text('今日档案');
      final loadingTop = tester.getTopLeft(heading).dy;
      expect(find.byWidgetPredicate((w) => w is Bone), findsWidgets);
      repo.ready.complete();
      await tester.pumpAndSettle();
      expect(find.text('Day 12'), findsOneWidget);
      expect(tester.getTopLeft(heading).dy, closeTo(loadingTop, 22));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Studio shortcuts stay balanced on narrow home screens', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(400, 880);
    await tester.pumpWidget(
      AiVlogApp(
        characterRepository: _FakeCharacterRepository(),
        diaryRepository: _FakeDiaryRepository(),
      ),
    );
    await tester.pumpAndSettle();
    List<Offset> centers() => [
      for (final label in ['情感定妆照', '打招呼试听', '声线调音', 'IP档案卡'])
        tester.getCenter(find.text(label)),
    ];
    expect(centers().map((p) => p.dy).toSet(), hasLength(1));
    tester.view.physicalSize = const Size(320, 880);
    await tester.pumpAndSettle();
    final points = centers();
    expect(points[0].dy, points[1].dy);
    expect(points[2].dy, points[3].dy);
    expect(points[2].dy, greaterThan(points[0].dy));
    expect(points[0].dx, closeTo(points[2].dx, .01));
    expect(tester.takeException(), isNull);
  });

  for (final (count, reduced) in [(3, false), (3, true), (1, false)]) {
    testWidgets('home capsule: count=$count, reduced=$reduced', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: reduced);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final repo = _PreviewCharacters(count);
      await tester.pumpWidget(
        AiVlogApp(
          characterRepository: repo,
          diaryRepository: _FakeDiaryRepository(),
        ),
      );
      await tester.pumpAndSettle();
      final capsule = find.byKey(const ValueKey('character-capsule'));
      expect(tester.getSize(capsule), const Size(72, 48));
      String centered() {
        final y = tester.getCenter(capsule).dy;
        final names = find.descendant(of: capsule, matching: find.byType(Text));
        final centeredName = names.evaluate().singleWhere(
          (e) =>
              (tester
                          .getCenter(
                            find.byElementPredicate((el) => identical(el, e)),
                          )
                          .dy -
                      y)
                  .abs() <
              0.1,
        );
        return (centeredName.widget as Text).data!;
      }

      expect(centered(), 'A');
      for (final expected in ['B', 'C', 'A']) {
        await tester.pump(const Duration(milliseconds: 1500));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
        expect(centered(), count == 1 || reduced ? 'A' : expected);
      }
      expect(repo.detailReads, 1);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Displays character continuity data and generates daily draft', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 880);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final diary = _FakeDiaryRepository();
    await tester.pumpWidget(
      AiVlogApp(
        characterRepository: _FakeCharacterRepository(),
        diaryRepository: diary,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Day 12'), findsOneWidget);
    expect(find.text('今日档案'), findsOneWidget);
    await tester.tap(find.text('拍今日 Vlog'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.enterText(find.byType(TextField), '今天好想喝甜奶茶但忍住了');
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f.first);
      await tester.pump();
      await tester.tap(f.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));
    }

    await tap(find.text('生成分镜草稿'));
    final bones = find.byWidgetPredicate((w) => w is Bone);
    expect(bones, findsNWidgets(9));
    final lineWidths = [
      tester.getSize(bones.at(1)).width,
      tester.getSize(bones.at(2)).width,
    ];
    expect(lineWidths[1], greaterThan(40));
    expect(lineWidths[0], greaterThan(lineWidths[1]));
    final firstRect = tester.getRect(bones.first);
    expect(firstRect.width / firstRect.height, closeTo(9 / 16, .001));
    diary.gate.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    expect(find.byTooltip('改词'), findsOneWidget);
    expect(bones, findsWidgets);
    await tester.pump(const Duration(milliseconds: 200));
    expect(bones, findsNothing);
    expect(find.text('忍住没喝奶茶，台灯到了'), findsOneWidget);
    await tap(find.text('编辑灵感 ⌄'));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '今天好想喝甜奶茶但忍住了',
    );
    await tap(find.text('返回已有草稿'));
    await tap(find.byTooltip('改词'));
    await tester.enterText(find.byType(TextFormField), '台灯真的到了！');
    await tap(find.text('保存台词'));
    expect(find.text('台灯真的到了！'), findsOneWidget);
    await tap(find.text('开拍渲染'));
    expect(find.text('你的日记冲印好了'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(find.text('确认写入日记记忆'));
    await tap(find.text('主页'));
    expect(find.text('Day 13'), findsOneWidget);
    await tap(find.text('日记'));
    expect(find.text('忍住没喝奶茶，台灯到了'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });
}
