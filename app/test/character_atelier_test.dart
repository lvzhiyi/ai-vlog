import 'package:ai_vlog_app/data/character/character_repository.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/diary_repository.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/expression_atelier_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/soul_atelier_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/voice_studio_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/wardrobe_atelier_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/pages/world_atelier_page.dart';
import 'package:ai_vlog_app/pages/character_atelier/view.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/soul_radar.dart';
import 'package:ai_vlog_app/pages/character_atelier/widgets/pedestal_stage.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/pages/daily_create/controller.dart';
import 'package:ai_vlog_app/pages/daily_create/view.dart';
import 'package:ai_vlog_app/pages/hatch_flow/view.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _AtelierFakeCharRepo implements CharacterRepository {
  CharacterCreatePayload? lastCreated;
  int createCalls = 0;
  int previewVoiceCalls = 0;
  int generateExprCalls = 0;

  CharacterDetail _detail = CharacterDetail.fromJson({
    'id': 'char_atelier_01',
    'name': '林晚',
    'city': '上海',
    'avatar_url': null,
    'voice_id': 'Vivian',
    'diary_version': 3,
    'continuity_state': {
      'current_day_index': 7,
      'core_profile': {
        'occupation': '独立插画师',
        'persona_archetype': 'relaxed_sarcastic',
        'personality_axes': {
          'extroversion': 46,
          'warmth': 70,
          'chill': 82,
          'humor': 76,
        },
        'bio': '喜欢在阴雨天煮一杯热拿铁。',
        'speech_habits': {
          'catchphrases': ['慢慢来', '今天也很好'],
        },
        'visual_anchors': {
          'expression_sheets': {
            'neutral': {'key': 'neutral', 'label': '日常松弛'},
            'happy': {'key': 'happy', 'label': '开心笑场'},
          },
        },
      },
      'environment_state': {
        'weather': '小雨',
        'temperature_c': 16,
        'physical_mood': '日常松弛',
      },
      'pets': [
        {
          'pet_id': 'pet_1',
          'name': '煤球',
          'species': '银渐层',
          'recent_status': '窝在键盘旁打盹',
        },
      ],
      'wardrobe_and_inventory': [
        {
          'item_id': 'w_1',
          'category': 'top',
          'name': '米白针织开衫',
          'wear_count': 2,
        },
      ],
    },
  });

  @override
  Future<List<CharacterSummary>> listCharacters() async => [
        CharacterSummary(
          id: _detail.id,
          name: _detail.name,
          city: _detail.city,
          currentDayIndex: _detail.currentDayIndex,
        ),
      ];

  @override
  Future<CharacterDetail> getCharacter(String characterId) async => _detail;

  @override
  Future<CharacterDetail> createCharacter(CharacterCreatePayload payload) async {
    createCalls++;
    lastCreated = payload;
    _detail = CharacterDetail.fromJson({
      'id': 'char_created_$createCalls',
      'name': payload.name,
      'city': payload.city,
      'avatar_url': null,
      'voice_id': payload.voiceId,
      'diary_version': 1,
      'continuity_state': {
        'current_day_index': 1,
        'core_profile': {'occupation': payload.occupation},
        'environment_state': {'weather': '晴', 'temperature_c': 22},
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
          defaultAxes: PersonalityAxes(),
        ),
        PersonaArchetype(
          id: 'gentle_healer',
          name: '温柔治愈系',
          tagline: '细腻温柔',
          defaultAxes: PersonalityAxes(),
        ),
      ];

  @override
  Future<VoiceCatalog> listVoices({String? archetype}) async =>
      const VoiceCatalog(
        provider: 'qwen',
        voices: [
          VoiceCatalogItem(
            voiceId: 'Vivian',
            name: 'Vivian · 松弛御姐',
            recommended: true,
            styleTags: ['松弛'],
          ),
          VoiceCatalogItem(
            voiceId: 'Lin',
            name: 'Lin · 元气邻家',
            styleTags: ['元气'],
          ),
          VoiceCatalogItem(
            voiceId: 'Su',
            name: 'Su · 清冷知性',
            styleTags: ['知性'],
          ),
          VoiceCatalogItem(
            voiceId: 'Nuan',
            name: 'Nuan · 温柔气泡',
            styleTags: ['温柔'],
          ),
          VoiceCatalogItem(
            voiceId: 'Mo',
            name: 'Mo · 酷飒中性',
            styleTags: ['酷飒'],
          ),
          VoiceCatalogItem(
            voiceId: 'Kai',
            name: 'Kai · 阳光少年',
            styleTags: ['阳光'],
          ),
          VoiceCatalogItem(
            voiceId: 'Chen',
            name: 'Chen · 低沉磁性',
            styleTags: ['磁性'],
          ),
          VoiceCatalogItem(
            voiceId: 'Jie',
            name: 'Jie · 慵懒青年',
            styleTags: ['慵懒'],
          ),
        ],
      );

  @override
  Future<CharacterAssetJob> generateExpressions(
    String characterId, {
    List<String>? emotions,
    String? backend,
  }) async {
    generateExprCalls++;
    return CharacterAssetJob(
      id: 'job_expr_$generateExprCalls',
      characterId: characterId,
      jobType: 'expressions',
      status: 'completed',
      progress: 100,
    );
  }

  @override
  Future<CharacterDetail> updateProfile(
    String characterId,
    CharacterProfilePatch patch,
  ) async =>
      _detail;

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
  }) async =>
      const PersonaSuggestion(
        personaArchetype: 'relaxed_sarcastic',
        personalityAxes: PersonalityAxes(),
        bio: 'AI 补全小传',
        personalityTraits: ['温柔'],
        catchphrases: ['慢慢来'],
        toneStyle: '治愈',
        worldviewTags: ['雨天咖啡'],
        appearancePromptTag: '自然邻家',
        recommendedVoiceId: 'Vivian',
        auditionLine: '讲真，先喝完这杯热拿铁吧。',
      );

  @override
  Future<VoicePreviewResult> previewVoice({
    required String voiceId,
    required String text,
    String emotion = 'neutral',
    VoiceParams? params,
    String? characterId,
  }) async {
    previewVoiceCalls++;
    return const VoicePreviewResult(
      audioUrl: '',
      voiceId: 'Vivian',
      emotion: 'neutral',
      providerUsed: 'qwen',
      fallbackUsed: false,
      params: VoiceParams(),
      durationSec: 1.0,
    );
  }

  @override
  Future<MediaLibraryPage> listCharacterRefs({
    String category = '',
    String query = '',
    int offset = 0,
    int limit = 36,
  }) async =>
      const MediaLibraryPage(
        total: 0,
        offset: 0,
        limit: 36,
        categories: [],
        items: [],
      );

  @override
  Future<MediaLibraryPage> listOutfits({
    String category = '',
    String query = '',
    int offset = 0,
    int limit = 36,
  }) async =>
      const MediaLibraryPage(
        total: 1,
        offset: 0,
        limit: 36,
        categories: [MediaLibraryCategory(name: '春', count: 1)],
        items: [
          MediaLibraryItem(
            id: 'outfit_1',
            category: '春',
            name: '风衣套装',
            thumbUrl: '',
            imageUrl: '',
          ),
        ],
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
  }) async =>
      _detail;

  @override
  Future<CharacterDetail> bindWardrobeImageFromLibrary(
    String characterId,
    String itemId,
    String outfitRefId,
  ) async =>
      _detail;

  @override
  Future<CharacterDetail> deleteWardrobeItem(
    String characterId,
    String itemId,
  ) async =>
      _detail;

  @override
  Future<CharacterAssetJob> getAssetJob(
    String characterId,
    String jobId,
  ) async =>
      CharacterAssetJob(
        id: jobId,
        characterId: characterId,
        jobType: 'expressions',
        status: 'completed',
        progress: 100,
      );

  @override
  Future<CharacterDetail> setCharacterAvatarFromLibrary(
    String characterId,
    String refId,
  ) async =>
      _detail;

  @override
  Future<CharacterDetail> syncWeather(String characterId) async => _detail;

  @override
  Future<CharacterDetail> uploadCharacterAvatar(
    String characterId,
    List<int> bytes,
    String contentType,
  ) async =>
      _detail;

  @override
  Future<CharacterDetail> uploadSceneImage(
    String characterId,
    String sceneId,
    List<int> bytes,
    String contentType,
  ) async =>
      _detail;

  @override
  Future<CharacterDetail> uploadPetImage(
    String characterId,
    List<int> bytes,
    String contentType,
  ) async =>
      _detail;

  @override
  Future<CharacterDetail> uploadVoiceRef(
    String characterId,
    List<int> bytes,
    String contentType,
  ) async =>
      _detail;

  @override
  Future<CharacterDetail> uploadWardrobeImage(
    String characterId,
    String itemId,
    List<int> bytes,
    String contentType,
  ) async =>
      _detail;
}

class _AtelierFakeDiaryRepo implements DiaryRepository {
  @override
  Future<CharacterDetail> commitEntry({
    required String entryId,
    int? expectedDiaryVersion,
  }) async =>
      throw UnimplementedError();

  @override
  Future<DiaryEntry> createDraft({
    required String characterId,
    required String mode,
    required String userInput,
    required List<String> selectedItemIds,
    int targetDurationSec = 22,
  }) async =>
      throw UnimplementedError();

  @override
  Future<DiaryEntry> getEntry(String entryId) async =>
      throw UnimplementedError();

  @override
  Future<RenderJob> getRenderJob(String jobId) async =>
      throw UnimplementedError();

  @override
  Future<List<DiaryEntry>> listEntries(String characterId) async => const [];

  @override
  Future<RenderJob> triggerKeyframes(String entryId) async =>
      throw UnimplementedError();

  @override
  Future<RenderJob> triggerRender(String entryId) async =>
      throw UnimplementedError();

  @override
  Future<DiaryEntry> updateEntryDraft({
    required String entryId,
    required String title,
    required List<VlogShot> shots,
  }) async =>
      throw UnimplementedError();
}

void main() {
  testWidgets('pedestal follows the drag, snaps back and wraps both ways', (tester) async {
    final detail = _AtelierFakeCharRepo()._detail;
    final chars = [
      for (final id in ['a', 'b', 'c'])
        CharacterSummary(id: id, name: id, city: '上海', currentDayIndex: 1),
    ];
    var active = 'c';
    final selected = <String>[];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(
      child: SizedBox(width: 390, child: StatefulBuilder(builder: (context, update) {
        return AtelierPedestalStage(
          characters: chars, active: detail.copyWith(id: active),
          moodKey: 'neutral', moodLabel: '日常', archetypeLabel: '松弛', voiceLabel: 'Lin',
          onTapMood: () {}, onTapArchetype: () {}, onTapVoice: () {},
          onSelectCharacter: (id) async {
            selected.add(id);
            update(() => active = id);
          },
        );
      })),
    ))));
    final hero = find.byKey(const ValueKey(0));
    final middle = tester.getCenter(hero);
    final drag = await tester.startGesture(middle);
    await drag.moveBy(const Offset(-20, 0));
    await drag.moveBy(const Offset(-24, 0));
    await tester.pump();
    final portrait = find.descendant(of: hero, matching: find.byType(ImageFiltered)).first;
    expect(tester.getCenter(portrait).dx, lessThan(middle.dx - 10));
    await drag.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(selected, isEmpty);
    for (final dx in [-120.0, 120.0]) {
      await tester.dragFrom(middle, Offset(dx, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
    }
    expect(selected, ['a', 'c']);
  });

  testWidgets('AmbientMistScaffold renders 4 Plasma tabs', (tester) async {
    var tapped = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: AmbientMistScaffold(
          index: 1,
          onTab: (i) => tapped = i,
          body: const SizedBox.expand(),
        ),
      ),
    );

    expect(find.text('主页'), findsOneWidget);
    expect(find.text('角色'), findsOneWidget);
    expect(find.text('拍摄'), findsOneWidget);
    expect(find.text('日记'), findsOneWidget);

    await tester.tap(find.text('拍摄'));
    expect(tapped, 2);
  });

  testWidgets(
      'CharacterAtelierView renders pedestal, emoji mood dial, Bento cards, and A5 history',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = _AtelierFakeCharRepo();
    final vm = CharacterStudioController(repository: repo);
    await vm.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CharacterAtelierView(
            viewModel: vm,
            onCharacterChanged: () {},
            onHatch: () {},
            onOpenSwitcher: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('林晚'), findsWidgets);
    expect(find.text('日常'), findsOneWidget);
    expect(find.text('开心'), findsOneWidget);
    expect(find.text('无语'), findsOneWidget);
    expect(find.text('疲惫'), findsOneWidget);
    expect(find.text('人格灵魂'), findsOneWidget);
    expect(find.text('情感定妆照'), findsOneWidget);
    expect(find.text('声线调音'), findsOneWidget);
    expect(find.text('常驻衣橱'), findsOneWidget);
    expect(find.text('生活世界'), findsOneWidget);
    expect(find.text('林晚 · 360° 全息身份卡'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('最近调整'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('最近调整'), findsOneWidget);
    expect(find.text('支持一键撤销'), findsOneWidget);
  });

  testWidgets(
      'VoiceStudioPage renders obsidian orb, 8 voices, 5 vertical faders and dirty footer',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = _AtelierFakeCharRepo();
    final vm = CharacterStudioController(repository: repo);
    await vm.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        home: VoiceStudioPage(vm: vm),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('声线实时调音台'), findsOneWidget);
    expect(find.text('云端预设音色（8 款）'), findsOneWidget);
    expect(find.text('液态玻璃五维推子（上下拖动调节）'), findsOneWidget);
    expect(find.text('语速'), findsOneWidget);
    expect(find.text('音高'), findsOneWidget);
    expect(find.text('表现力'), findsOneWidget);
    expect(find.text('气声'), findsOneWidget);
    expect(find.text('混响'), findsOneWidget);
    expect(find.text('保存修改'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('播放声线试听'));
    await tester.pumpAndSettle();
    expect(repo.previewVoiceCalls, 1);

    await tester.drag(find.bySemanticsLabel('语速'), const Offset(0, -40));
    await tester.pumpAndSettle();
    expect(find.textContaining('保存 · 已调整'), findsOneWidget);
  });

  testWidgets('ExpressionAtelierPage renders flip cards and triggers batch regen',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = _AtelierFakeCharRepo();
    final vm = CharacterStudioController(repository: repo);
    await vm.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        home: ExpressionAtelierPage(vm: vm),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('情感定妆照工坊'), findsOneWidget);
    expect(find.text('日常松弛'), findsOneWidget);
    expect(find.text('全部重新生成'), findsOneWidget);

    await tester.tap(find.text('全部重新生成'));
    await tester.pumpAndSettle();
    expect(repo.generateExprCalls, 4);
    expect(find.text('✓ 4/4 生成完成'), findsOneWidget);
  });

  testWidgets('WardrobeAtelierPage & WorldAtelierPage render prototype layouts',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = _AtelierFakeCharRepo();
    final vm = CharacterStudioController(repository: repo);
    await vm.loadInitial();

    await tester.pumpWidget(MaterialApp(home: WardrobeAtelierPage(vm: vm)));
    await tester.pumpAndSettle();
    expect(find.text('常驻衣橱管理'), findsOneWidget);
    expect(find.text('角色当前衣橱'), findsOneWidget);
    expect(find.text('米白针织开衫'), findsOneWidget);
    expect(find.text('从 AI 衣服库添加'), findsOneWidget);
    expect(find.text('风衣套装'), findsOneWidget);

    await tester.pumpWidget(MaterialApp(home: WorldAtelierPage(vm: vm)));
    await tester.pumpAndSettle();
    expect(find.text('生活世界设置'), findsOneWidget);
    expect(find.text('切换房间示例'), findsOneWidget);
    expect(find.text('伴侣动物（可选）'), findsOneWidget);
    expect(find.text('同步城市真实天气'), findsOneWidget);
  });

  testWidgets('SoulAtelierPage DraggableSoulCrystal accepts manual drag',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = _AtelierFakeCharRepo();
    final vm = CharacterStudioController(repository: repo);
    await vm.loadInitial();

    await tester.pumpWidget(
      MaterialApp(
        home: SoulAtelierPage(vm: vm),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('人格灵魂编辑'), findsOneWidget);
    final crystal = find.byType(DraggableSoulCrystal);
    expect(crystal, findsOneWidget);

    await tester.drag(crystal, const Offset(60, -25));
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('实时台词预览 · 她会这样说：'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('实时台词预览 · 她会这样说：'), findsOneWidget);
  });

  testWidgets('HatchFlowPage walks C0 through C6 and creates character',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = _AtelierFakeCharRepo();
    final vm = CharacterStudioController(repository: repo);
    CharacterDetail? createdResult;

    await tester.pumpWidget(
      MaterialApp(
        home: HatchFlowPage(
          viewModel: vm,
          onDone: (c, {required bool goToShoot}) => createdResult = c,
        ),
      ),
    );
    await tester.pump();

    // C0 Intro -> C1 Identity
    await tester.tap(find.text('开始创建角色'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('身份档案'), findsOneWidget);

    // Enter character name to unlock Next
    await tester.enterText(find.byType(TextField).first, '林晚');
    await tester.pump();
    await tester.tap(find.text('下一步'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('灵魂人格'), findsOneWidget);

    // C2 -> C3 Portrait
    await tester.tap(find.text('下一步'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('锁定形象'), findsOneWidget);

    // C3 -> C4 Voice
    await tester.tap(find.text('下一步'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('声线选择'), findsOneWidget);

    // C4 -> C5 World
    await tester.tap(find.text('下一步'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('世界与总览'), findsOneWidget);

    // C5 -> C6 Awakening
    await tester.tap(find.text('✦ 开始唤醒角色'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(repo.createCalls, 1);
    expect(find.text('「林晚」已就绪'), findsOneWidget);

    await tester.tap(find.text('进入角色工坊'));
    await tester.pump();
    expect(createdResult?.name, '林晚');
  });

  testWidgets('DailyCreateView @-mention picker inserts character item',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 120);
    addTearDown(() {
      tester.view.resetPadding();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = _AtelierFakeCharRepo();
    final detail = await repo.getCharacter('char_atelier_01');
    final dailyVm = DailyCreateController(repository: _AtelierFakeDiaryRepo());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DailyCreateView(
            viewModel: dailyVm,
            character: detail,
            onCommitted: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('@ 关联'));
    await tester.pump();

    expect(find.text('@煤球'), findsOneWidget);
    final results = find.ancestor(
      of: find.text('@煤球'),
      matching: find.byType(ListView),
    ).first;
    final firstRow = find.descendant(
      of: results,
      matching: find.byType(InkWell),
    ).first;
    expect(tester.getTopLeft(firstRow).dy, tester.getTopLeft(results).dy);
    await tester.ensureVisible(find.text('@煤球'));
    await tester.tap(find.text('@煤球'));
    await tester.pump();

    expect(dailyVm.prompt.contains('@煤球'), isTrue);
  });
}
