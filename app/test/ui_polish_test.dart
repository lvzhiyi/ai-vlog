import 'package:ai_vlog_app/data/character/character_repository.dart';
import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/global/storage/preferences_store.dart';
import 'package:ai_vlog_app/pages/character_studio/controller.dart';
import 'package:ai_vlog_app/pages/character_studio/view.dart';
import 'package:ai_vlog_app/pages/profile/controller.dart';
import 'package:ai_vlog_app/pages/profile/view.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubCharacterRepo implements CharacterRepository {
  final _detail = CharacterDetail.fromJson({
    'id': 'char_test_01',
    'name': '林小夏',
    'city': '上海',
    'avatar_url': null,
    'voice_id': 'voice_lxx',
    'diary_version': 3,
    'continuity_state': {
      'current_day_index': 12,
      'core_profile': {'occupation': '自由平面设计师'},
      'environment_state': {
        'current_date': '2026-11-30',
        'weather': '晴朗',
        'temperature_c': 16,
        'physical_mood': '状态不错',
      },
      'episodic_memory': {
        'open_loops': [
          {
            'loop_id': 'loop_1',
            'title': '戒糖戒奶茶挑战',
            'status': 'active',
            'created_day': 12,
            'due_day_hint': 14,
            'context': '今天已经是第5天没喝奶茶了',
          },
          {
            'loop_id': 'loop_2',
            'title': '复古台灯快递',
            'status': 'active',
            'created_day': 10,
            'due_day_hint': 12,
            'context': '正在派送途中',
          },
          {
            'loop_id': 'loop_3',
            'title': '咖啡馆视觉单终稿',
            'status': 'active',
            'created_day': 8,
            'due_day_hint': 13,
            'context': '等待客户最终确认',
          },
        ],
      },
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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'Loop deck swipes front card smoothly off-screen to the left and promotes next card',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = CharacterStudioController(repository: _StubCharacterRepo());
      addTearDown(vm.close);
      await vm.loadInitial();

      await tester.pumpWidget(
        MaterialApp(
          home: AmbientMistScaffold(
            index: 0,
            onTab: (_) {},
            body: CharacterStudioView(
              viewModel: vm,
              onCharacterChanged: () {},
              onShoot: (_) {},
              onHatch: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('戒糖戒奶茶挑战'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      final frontCardFinder = find.text('戒糖戒奶茶挑战');
      expect(frontCardFinder, findsOneWidget);
      final initialCenterX = tester.getCenter(frontCardFinder).dx;

      // Short drag below threshold should spring back to the same front card.
      await tester.drag(frontCardFinder, const Offset(-20, 0));
      await tester.pumpAndSettle();
      expect(find.text('戒糖戒奶茶挑战'), findsOneWidget);
      expect(
        tester.getCenter(find.text('戒糖戒奶茶挑战')).dx,
        closeTo(initialCenterX, 1.0),
      );

      // Drag left past threshold and release; card should continue flying left mid-animation.
      await tester.timedDrag(
        frontCardFinder,
        const Offset(-120, 0),
        const Duration(milliseconds: 160),
      );
      await tester.pump(const Duration(milliseconds: 80));

      final exitingCenterX = tester.getCenter(find.text('戒糖戒奶茶挑战')).dx;
      expect(exitingCenterX, lessThan(initialCenterX - 120));

      await tester.pumpAndSettle();
      expect(find.text('复古台灯快递'), findsOneWidget);
      expect(
        tester.getCenter(find.text('复古台灯快递')).dx,
        closeTo(initialCenterX, 2.0),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CreatorProfile renders grouped card layout, floating back button, and toggles switch',
    (tester) async {
      tester.view.physicalSize = const Size(400, 880);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final avatar = CreatorAvatar(PreferencesStore());
      addTearDown(avatar.close);
      final vm = CharacterStudioController(repository: _StubCharacterRepo());
      addTearDown(vm.close);
      await vm.loadInitial();

      await tester.pumpWidget(
        MaterialApp(
          home: CreatorProfile(avatar: avatar, vm: vm, onHatch: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('返回'), findsOneWidget);
      expect(find.text('创作者计划'), findsOneWidget);
      expect(find.text('主理人账号'), findsOneWidget);
      expect(find.text('@lin_creator'), findsOneWidget);
      expect(find.text('孵化新角色'), findsOneWidget);
      expect(find.text('记忆安全与隐私'), findsOneWidget);
      expect(find.text('获取帮助'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('草稿记忆保护'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      final switchFinder = find.byType(CupertinoSwitch);
      expect(switchFinder, findsOneWidget);
      expect(tester.widget<CupertinoSwitch>(switchFinder).value, isTrue);

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      expect(tester.widget<CupertinoSwitch>(switchFinder).value, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
