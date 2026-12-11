import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../data/character/character_repository.dart';
import '../data/character/models/character.dart';
import '../data/diary_entry/diary_repository.dart';
import '../data/diary_entry/models/diary_entry.dart';
import '../pages/character_studio/controller.dart';
import '../pages/daily_create/controller.dart';
import '../pages/diary_player/view.dart';
import '../pages/home/page.dart';
import '../pages/profile/controller.dart';
import '../pages/profile/view.dart';
import '../pages/render/view.dart';
part 'app_routes.g.dart';

@TypedGoRoute<HomeRoute>(
  path: '/',
  routes: [
    TypedGoRoute<ProfileRoute>(path: 'profile'),
    TypedGoRoute<RenderRoute>(path: 'render'),
    TypedGoRoute<PlayerRoute>(path: 'player/:entryId'),
  ],
)
class HomeRoute extends GoRouteData with $HomeRoute {
  const HomeRoute();
  @override
  Widget build(BuildContext context, GoRouterState state) => HomeShell(
    characterRepository: context.read<CharacterRepository>(),
    diaryRepository: context.read<DiaryRepository>(),
  );
}

typedef ProfileArgs = ({
  CreatorAvatar avatar,
  CharacterStudioController vm,
  ValueChanged<BuildContext> onHatch,
});

class ProfileRoute extends GoRouteData with $ProfileRoute {
  const ProfileRoute(this.$extra);
  final ProfileArgs $extra;
  @override
  Widget build(BuildContext context, GoRouterState state) => CreatorProfile(
    avatar: $extra.avatar,
    vm: $extra.vm,
    onHatch: $extra.onHatch,
  );
}

typedef RenderArgs = ({
  DailyCreateController vm,
  CharacterDetail? character,
  Future<void> Function() onCommit,
});

class RenderRoute extends GoRouteData with $RenderRoute {
  const RenderRoute(this.$extra);
  final RenderArgs $extra;
  @override
  Widget build(BuildContext context, GoRouterState state) => RenderStage(
    vm: $extra.vm,
    character: $extra.character,
    onCommit: $extra.onCommit,
  );
}

typedef PlayerArgs = ({
  DiaryEntry entry,
  CharacterDetail? character,
  Future<void> Function()? onCommit,
});

class PlayerRoute extends GoRouteData with $PlayerRoute {
  const PlayerRoute({required this.entryId, required this.$extra});
  final String entryId;
  final PlayerArgs $extra;
  @override
  Widget build(BuildContext context, GoRouterState state) => DiaryPlayerView(
    entry: $extra.entry,
    character: $extra.character,
    onCommit: $extra.onCommit,
  );
}
