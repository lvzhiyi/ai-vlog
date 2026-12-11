import 'package:go_router/go_router.dart';

import 'app_routes.dart';

GoRouter createAppRouter() => GoRouter(
  routes: $appRoutes,
  redirect: (_, state) =>
      state.uri.path != '/' && state.extra == null ? '/' : null,
);
