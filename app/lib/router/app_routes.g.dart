// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$homeRoute];

RouteBase get $homeRoute => GoRouteData.$route(
  path: '/',
  hasOverriddenOnExit: false,
  factory: $HomeRoute._fromState,
  routes: [
    GoRouteData.$route(
      path: 'profile',
      hasOverriddenOnExit: false,
      factory: $ProfileRoute._fromState,
    ),
    GoRouteData.$route(
      path: 'render',
      hasOverriddenOnExit: false,
      factory: $RenderRoute._fromState,
    ),
    GoRouteData.$route(
      path: 'player/:entryId',
      hasOverriddenOnExit: false,
      factory: $PlayerRoute._fromState,
    ),
  ],
);

mixin $HomeRoute on GoRouteData {
  static HomeRoute _fromState(GoRouterState state) => const HomeRoute();

  @override
  String get location => GoRouteData.$location('/');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ProfileRoute on GoRouteData {
  static ProfileRoute _fromState(GoRouterState state) => ProfileRoute(
    state.extra
        as ({
          CreatorAvatar avatar,
          void Function(BuildContext) onHatch,
          CharacterStudioController vm,
        }),
  );

  ProfileRoute get _self => this as ProfileRoute;

  @override
  String get location => GoRouteData.$location('/profile');

  @override
  void go(BuildContext context) => context.go(location, extra: _self.$extra);

  @override
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: _self.$extra);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location, extra: _self.$extra);

  @override
  void replace(BuildContext context) =>
      context.replace(location, extra: _self.$extra);
}

mixin $RenderRoute on GoRouteData {
  static RenderRoute _fromState(GoRouterState state) => RenderRoute(
    state.extra
        as ({
          CharacterDetail? character,
          Future<void> Function() onCommit,
          DailyCreateController vm,
        }),
  );

  RenderRoute get _self => this as RenderRoute;

  @override
  String get location => GoRouteData.$location('/render');

  @override
  void go(BuildContext context) => context.go(location, extra: _self.$extra);

  @override
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: _self.$extra);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location, extra: _self.$extra);

  @override
  void replace(BuildContext context) =>
      context.replace(location, extra: _self.$extra);
}

mixin $PlayerRoute on GoRouteData {
  static PlayerRoute _fromState(GoRouterState state) => PlayerRoute(
    entryId: state.pathParameters['entryId']!,
    $extra:
        state.extra
            as ({
              CharacterDetail? character,
              DiaryEntry entry,
              Future<void> Function()? onCommit,
            }),
  );

  PlayerRoute get _self => this as PlayerRoute;

  @override
  String get location =>
      GoRouteData.$location('/player/${Uri.encodeComponent(_self.entryId)}');

  @override
  void go(BuildContext context) => context.go(location, extra: _self.$extra);

  @override
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: _self.$extra);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location, extra: _self.$extra);

  @override
  void replace(BuildContext context) =>
      context.replace(location, extra: _self.$extra);
}
