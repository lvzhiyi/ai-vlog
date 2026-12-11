import 'package:ai_vlog_app/config/app_config.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:ai_vlog_app/global/storage/preferences_store.dart';
import 'package:ai_vlog_app/media/diary_media.dart';
import 'package:ai_vlog_app/pages/profile/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'existing avatar color or file path survives rebuild and selection',
    () async {
      const old = '/legacy/application-support/creator-123.jpg';
      SharedPreferences.setMockInitialValues({'creatorAvatar': old});
      final store = PreferencesStore();
      final avatar = CreatorAvatar(store);
      await avatar.restore();
      expect(avatar.value, old);
      await avatar.select('mint');
      await avatar.close();
      final restored = CreatorAvatar(store);
      await restored.restore();
      expect(restored.value, 'mint');
      await restored.close();
    },
  );
  test('legacy sparse diary JSON, mixed asset IDs and nested shot writes remain compatible', () {
    final entry = DiaryEntry.fromJson({
      'id': '1',
      'character_id': 'a',
      'selected_outfit_ids': [4, '5'],
      'shots': [
        {
          'ref_asset_ids': [3],
        },
      ],
      'proposed_diff': {'future_field': 42},
    });
    expect(entry.shots.single.durationSec, 5);
    expect(entry.selectedOutfitIds, ['4', '5']);
    expect((entry.toJson()['shots'] as List).single['ref_asset_ids'], ['3']);
    expect(DiaryEntry.fromJson(entry.toJson()), entry);
  });

  test('PreferencesStore persists apiBaseUrl and AppConfig updates media resolution', () async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => AppConfig.setApiBaseUrl(null));
    final store = PreferencesStore();
    expect(await store.readApiBaseUrl(), isNull);

    await store.writeApiBaseUrl('http://192.168.1.42:8000/');
    expect(await store.readApiBaseUrl(), 'http://192.168.1.42:8000/');

    AppConfig.setApiBaseUrl(await store.readApiBaseUrl());
    expect(AppConfig.apiBaseUrl, 'http://192.168.1.42:8000');
    expect(
      resolveApiUrl('/api/v1/characters/c1/assets/avatar.png'),
      'http://192.168.1.42:8000/api/v1/characters/c1/assets/avatar.png',
    );
    expect(
      diaryVideoUri('/api/v1/entries/e1/preview.mp4'),
      Uri.parse('http://192.168.1.42:8000/api/v1/entries/e1/preview.mp4'),
    );

    await store.writeApiBaseUrl('');
    expect(await store.readApiBaseUrl(), isNull);
    AppConfig.setApiBaseUrl(null);
    expect(AppConfig.apiBaseUrl, AppConfig.defaultApiBaseUrl);
  });
}
