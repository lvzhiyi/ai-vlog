import 'package:ai_vlog_app/data/character/character_repository.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/widgets/business/character_hatch_wizard.dart';
import 'package:ai_vlog_app/widgets/business/expression_gallery_sheet.dart';
import 'package:ai_vlog_app/widgets/business/voice_tuner_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _IpTestCharacterRepo implements CharacterRepository {
  CharacterDetail _detail = CharacterDetail.fromJson({
    'id': 'char_ip_01',
    'name': '林小夏',
    'city': '上海',
    'avatar_url': '/api/v1/characters/char_ip_01/assets/avatar.png',
    'voice_id': 'Vivian',
    'diary_version': 4,
    'continuity_state': {
      'current_day_index': 15,
      'core_profile': {
        'occupation': '自由平面设计师',
        'persona_archetype': 'relaxed_sarcastic',
        'personality_axes': {
          'extroversion': 48,
          'warmth': 68,
          'chill': 84,
          'humor': 78,
        },
        'bio': '26岁上海独居自由平面设计师',
        'personality_traits': ['嘴硬心软', '吐槽精准'],
        'speech_habits': {
          'catchphrases': ['怎么说呢', '讲真'],
          'tone_style': '下班后对着镜头随口吐槽的松弛感',
        },
        'visual_anchors': {
          'expression_sheets': {
            'neutral': {
              'key': 'neutral',
              'label': '日常松弛',
              'subtitle': '自然发呆',
              'image_url': '/api/v1/characters/char_ip_01/assets/expr_neutral.png',
            },
            'happy': {
              'key': 'happy',
              'label': '开心笑场',
              'subtitle': '眉眼弯弯',
              'image_url': '/api/v1/characters/char_ip_01/assets/expr_happy.png',
            },
          },
        },
        'voice_anchor': {
          'provider': 'fish_audio',
          'voice_id': 'Vivian',
          'ref_audio_uri': '',
          'params': {
            'speed': 1.05,
            'pitch_semitones': 0.5,
            'emotion_intensity': 0.7,
            'room_reverb': 0.25,
          },
        },
      },
      'environment_state': {
        'current_date': '2026-12-08',
        'weather': '晴',
        'temperature_c': 14,
        'physical_mood': '今天超级开心收到复古台灯了',
      },
    },
  });

  CharacterCreatePayload? lastCreated;
  List<String>? lastGeneratedEmotions;
  CharacterProfilePatch? lastProfilePatch;
  String? lastPreviewVoiceId;
  String? lastPreviewEmotion;

  @override
  Future<List<CharacterSummary>> listCharacters() async => [
    CharacterSummary(
      id: _detail.id,
      name: _detail.name,
      city: _detail.city,
      voiceId: _detail.voiceId,
      diaryVersion: _detail.diaryVersion,
      currentDayIndex: _detail.currentDayIndex,
    ),
  ];

  @override
  Future<CharacterDetail> getCharacter(String characterId) async => _detail;

  @override
  Future<CharacterDetail> createCharacter(CharacterCreatePayload payload) async {
    lastCreated = payload;
    _detail = CharacterDetail.fromJson({
      'id': 'char_new_ip',
      'name': payload.name,
      'city': payload.city,
      'voice_id': payload.voiceId,
      'diary_version': 1,
      'continuity_state': {
        'current_day_index': 1,
        'core_profile': {
          'occupation': payload.occupation,
          'persona_archetype': payload.personaArchetype,
          'bio': payload.bio ?? '',
        },
      },
    });
    return _detail;
  }

  @override
  Future<List<PersonaArchetype>> listArchetypes() async => const [
    PersonaArchetype(
      id: 'relaxed_sarcastic',
      name: '松弛吐槽系',
      tagline: '嘴硬心软',
      defaultAxes: PersonalityAxes(extroversion: 48, warmth: 68, chill: 84, humor: 78),
      recommendedVoiceIds: ['Vivian'],
    ),
    PersonaArchetype(
      id: 'sunny_chatter',
      name: '元气碎碎念',
      tagline: '高能量安利',
      defaultAxes: PersonalityAxes(extroversion: 86, warmth: 85, chill: 62, humor: 74),
      recommendedVoiceIds: ['Lin'],
    ),
  ];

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
  }) async => PersonaSuggestion(
    personaArchetype: personaArchetype ?? 'sunny_chatter',
    personalityAxes: personalityAxes ?? const PersonalityAxes(),
    bio: '$name 在 $city 认真生活的小传',
    personalityTraits: const ['爱分享', '行动力强'],
    catchphrases: const ['绝了真的', '快来看'],
    toneStyle: '轻快热情',
    worldviewTags: const ['记录每天的小开心'],
    appearancePromptTag: '自然居家女孩',
    recommendedVoiceId: 'Lin',
    auditionLine: '绝了真的，我是$name！',
  );

  @override
  Future<CharacterDetail> updateProfile(
    String characterId,
    CharacterProfilePatch patch,
  ) async {
    lastProfilePatch = patch;
    _detail = _detail.copyWith(
      voiceId: patch.voiceId ?? _detail.voiceId,
      diaryVersion: _detail.diaryVersion + 1,
    );
    return _detail;
  }

  @override
  Future<CharacterAssetJob> generateExpressions(
    String characterId, {
    List<String>? emotions,
    String? backend,
  }) async {
    lastGeneratedEmotions = emotions;
    return CharacterAssetJob(
      id: 'job_1',
      characterId: characterId,
      jobType: 'expressions',
      targetKeys: emotions ?? const ['neutral', 'happy', 'annoyed', 'sad'],
      status: 'completed',
      progress: 100,
      stageMessage: '已完成',
    );
  }

  @override
  Future<CharacterAssetJob> getAssetJob(String characterId, String jobId) async =>
      CharacterAssetJob(
        id: jobId,
        characterId: characterId,
        jobType: 'expressions',
        status: 'completed',
        progress: 100,
      );

  @override
  Future<VoiceCatalog> listVoices({String? archetype}) async => const VoiceCatalog(
    provider: 'fish_audio',
    cloudConfigured: true,
    voices: [
      VoiceCatalogItem(
        voiceId: 'Vivian',
        name: 'Vivian · 松弛御姐',
        recommended: true,
        styleTags: ['松弛口语', '吐槽感'],
        ageRange: '24-28岁',
      ),
      VoiceCatalogItem(
        voiceId: 'Lin',
        name: 'Lin · 元气邻家',
        recommended: false,
        styleTags: ['清亮元气', '轻快'],
        ageRange: '20-24岁',
      ),
    ],
  );

  @override
  Future<VoicePreviewResult> previewVoice({
    required String voiceId,
    required String text,
    String emotion = 'neutral',
    VoiceParams? params,
    String? characterId,
  }) async {
    lastPreviewVoiceId = voiceId;
    lastPreviewEmotion = emotion;
    return VoicePreviewResult(
      audioUrl: '/api/v1/voices/previews/test.wav',
      durationSec: 1.8,
      providerUsed: 'mock',
      fallbackUsed: false,
      voiceId: voiceId,
      emotion: emotion,
      params: params ?? const VoiceParams(),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('CharacterDetail parses v1.2 persona, expressions and voice params safely', () {
    final repo = _IpTestCharacterRepo();
    final d = repo._detail;
    expect(d.personaArchetype, 'relaxed_sarcastic');
    expect(d.personalityAxes.chill, 84);
    expect(d.expressionSheets.length, 2);
    expect(d.preferredExpressionKey, 'happy');
    expect(d.activeHeroImageUrl, '/api/v1/characters/char_ip_01/assets/expr_happy.png');
    expect(d.voiceParams.speed, 1.05);
    expect(d.voiceProvider, 'fish_audio');

    final sparse = CharacterDetail.fromJson({
      'id': 'c_old',
      'name': '旧角色',
      'city': '北京',
      'continuity_state': {'current_day_index': 2},
    });
    expect(sparse.personaArchetype, 'relaxed_sarcastic');
    expect(sparse.expressionSheets, isEmpty);
    expect(sparse.voiceParams.speed, 1.0);
  });

  Future<void> setMobileViewport(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('CharacterHatchWizard walks through 4 steps and submits IP character', (
    tester,
  ) async {
    await setMobileViewport(tester);
    final repo = _IpTestCharacterRepo();
    final vm = CharacterStudioController(repository: repo);
    addTearDown(vm.close);
    await vm.loadInitial();
    var createdCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: CharacterHatchWizard(
                    vm: vm,
                    onCreated: () => createdCalled = true,
                  ),
                ),
              ),
              child: const Text('打开孵化向导'),
            ),
          ),
        ),
      ),
    );

    await tapVisible(tester, find.text('打开孵化向导'));

    await tester.enterText(find.widgetWithText(TextFormField, '角色昵称 *'), '苏念');
    await tester.pump();
    await tapVisible(tester, find.text('元气碎碎念'));
    await tapVisible(tester, find.text('AI 扩写'));

    await tapVisible(tester, find.text('下一步：形象'));
    expect(find.text('孵化后自动生成 4 张情感定妆照'), findsOneWidget);

    await tapVisible(tester, find.text('下一步：声线'));
    expect(find.text('试听当前声线'), findsOneWidget);

    await tapVisible(tester, find.text('下一步：世界'));
    expect(find.textContaining('IP 档案预览 · 苏念'), findsOneWidget);

    await tapVisible(tester, find.text('创建并唤醒角色'));

    expect(createdCalled, isTrue);
    expect(repo.lastCreated?.name, '苏念');
    expect(repo.lastCreated?.personaArchetype, 'sunny_chatter');
    expect(repo.lastGeneratedEmotions, isNull); // triggered full 4-expression generation
  });

  testWidgets('ExpressionGallerySheet triggers full generation and single reroll', (
    tester,
  ) async {
    await setMobileViewport(tester);
    final repo = _IpTestCharacterRepo();
    final vm = CharacterStudioController(repository: repo);
    addTearDown(vm.close);
    await vm.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showExpressionGallerySheet(context, vm: vm),
              child: const Text('打开情感照'),
            ),
          ),
        ),
      ),
    );
    await tapVisible(tester, find.text('打开情感照'));

    expect(find.text('日常松弛'), findsOneWidget);
    expect(find.text('开心笑场'), findsOneWidget);
    expect(find.text('无语吐槽'), findsOneWidget);
    expect(find.text('疲惫委屈'), findsOneWidget);

    await tapVisible(tester, find.text('重抽').first);
    expect(repo.lastGeneratedEmotions, ['neutral']);
  });

  testWidgets('VoiceTunerSheet switches voice, previews emotion and saves profile', (
    tester,
  ) async {
    await setMobileViewport(tester);
    final repo = _IpTestCharacterRepo();
    final vm = CharacterStudioController(repository: repo);
    addTearDown(vm.close);
    await vm.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showVoiceTunerSheet(context, vm: vm),
              child: const Text('打开调音台'),
            ),
          ),
        ),
      ),
    );
    await tapVisible(tester, find.text('打开调音台'));

    expect(find.text('Fish Audio 云端声线'), findsOneWidget);
    await tapVisible(tester, find.text('Lin · 元气邻家'));
    expect(repo.lastPreviewVoiceId, 'Lin');

    await tapVisible(tester, find.text('无奈吐槽'));
    expect(repo.lastPreviewEmotion, 'annoyed');

    await tapVisible(tester, find.text('应用并保存声线设定'));
    expect(repo.lastProfilePatch?.voiceId, 'Lin');
  });
}
