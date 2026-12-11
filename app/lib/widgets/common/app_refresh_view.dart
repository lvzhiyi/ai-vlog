import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';

class AppRefreshView extends StatelessWidget {
  const AppRefreshView({
    super.key,
    required this.onRefresh,
    required this.builder,
    this.topInset = 0,
  });
  final Future<void> Function() onRefresh;
  final Widget Function(ScrollPhysics) builder;
  final double topInset;
  @override
  Widget build(BuildContext context) => EasyRefresh.builder(
    header: BuilderHeader(
      clamping: true,
      position: IndicatorPosition.above,
      triggerOffset: 76,
      builder: (context, state) => Transform.translate(
        offset: Offset(0, topInset),
        child: const MaterialHeader().build(context, state),
      ),
    ),
    onRefresh: onRefresh,
    childBuilder: (_, physics) => builder(physics),
  );
}
