import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Replacing toast cancels the old dismissal and animates the new exit',
    (tester) async {
      late BuildContext host;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              host = context;
              return const SizedBox();
            },
          ),
        ),
      );
      showMistToast(host, 'first');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));
      await tester.pump(const Duration(seconds: 2));
      showMistToast(host, 'second');
      await tester.pumpAndSettle();
      expect(find.text('first'), findsNothing);
      expect(find.text('second'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2300));
      await tester.pump(const Duration(milliseconds: 110));
      expect(find.text('second'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pumpAndSettle();
      expect(find.text('second'), findsNothing);
    },
  );
  testWidgets(
    'Fast sheet drill and return preserve one current page without clipping errors',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SheetBackdrop(
              child: Builder(
                builder: (ctx) => TextButton(
                  onPressed: () => showMorphingSheet(
                    ctx,
                    title: 'root',
                    builder: (_, drill) => TextButton(
                      onPressed: () => drill(
                        'detail',
                        (_) => Column(
                          children: List.generate(9, (i) => Text('row $i')),
                        ),
                      ),
                      child: const Text('open details'),
                    ),
                  ),
                  child: const Text('open sheet'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open sheet'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('open details').last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.byTooltip('返回'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 55));
      }
      await tester.pumpAndSettle();
      expect(find.text('root'), findsOneWidget);
      expect(find.text('open details'), findsOneWidget);
      expect(find.text('row 8'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
