import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data/character/character_repository.dart';
import 'data/diary_entry/diary_repository.dart';
import 'global/storage/preferences_store.dart';
import 'resources/app_theme.dart';
import 'router/app_router.dart';

class AiVlogApp extends StatefulWidget {
  const AiVlogApp({
    super.key,
    required this.characterRepository,
    required this.diaryRepository,
    this.onDispose,
  });
  final CharacterRepository characterRepository;
  final DiaryRepository diaryRepository;
  final VoidCallback? onDispose;
  @override
  State<AiVlogApp> createState() => _AppState();
}

class _AppState extends State<AiVlogApp> {
  late final router = createAppRouter();
  @override
  void dispose() {
    router.dispose();
    widget.onDispose?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<CharacterRepository>.value(
        value: widget.characterRepository,
      ),
      RepositoryProvider<DiaryRepository>.value(value: widget.diaryRepository),
      RepositoryProvider(create: (_) => PreferencesStore()),
    ],
    child: MaterialApp.router(
      title: 'AI Vlog 角色养成日记',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
    ),
  );
}
