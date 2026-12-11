import 'package:ai_vlog_app/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:video_player/video_player.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('日记实片播放、拖动、保存', (tester) async {
    Future<void> until(bool Function() condition) async {
      final deadline = DateTime.now().add(const Duration(seconds: 45));
      while (!condition() && DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(condition(), isTrue);
    }

    app.main();
    final tab = find.text('日记').hitTestable();
    await until(() => tab.evaluate().isNotEmpty);
    await tester.tap(tab.last);
    final entry = find.text(const String.fromEnvironment('TEST_DIARY_TITLE'));
    await until(() => entry.evaluate().isNotEmpty);
    await tester.tap(entry.first);
    final player = find.byType(VideoPlayer);
    await until(() => player.evaluate().isNotEmpty);
    final controller = tester.widget<VideoPlayer>(player).controller;
    await until(() => controller.value.position.inMilliseconds > 500);
    final progress = tester.getRect(find.byType(VideoProgressIndicator));
    await tester.dragFrom(
      progress.centerLeft + const Offset(2, 0),
      Offset(progress.width * 0.75, 0),
    );
    await until(
      () => controller.value.position > controller.value.duration * 0.65,
    );
    await tester.tap(find.text('保存无水印'));
    await until(() => find.text('成片已保存至相册').evaluate().isNotEmpty);
  });
}
