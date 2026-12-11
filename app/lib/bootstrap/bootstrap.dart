import 'package:flutter/material.dart';

import '../app.dart';
import '../config/app_config.dart';
import '../data/character/character_repository.dart';
import '../data/diary_entry/diary_repository.dart';
import '../global/storage/preferences_store.dart';
import '../net/api_client.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final savedUrl = await PreferencesStore().readApiBaseUrl();
    AppConfig.setApiBaseUrl(savedUrl);
  } catch (_) {}
  final client = ApiClient();
  runApp(
    AiVlogApp(
      characterRepository: ApiCharacterRepository(apiClient: client),
      diaryRepository: ApiDiaryRepository(apiClient: client),
      onDispose: client.close,
    ),
  );
}
