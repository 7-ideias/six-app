import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/layouts/six_web_page_shell.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'page scrollbar stays at the edge in ${brightness.name}',
      (tester) async {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        addTearDown(() => tester.view.reset());
        tester.view.devicePixelRatio = 1;
        for (final width in [900.0, 1920.0]) {
          tester.view.physicalSize = Size(width, 640);
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness),
              home: Scaffold(
                body: SixWebPageInsets(
                  horizontal: 16,
                  child: SixWebPageShell.scrollable(
                    child: Column(
                      children: [
                        const SixWebPageInset(
                          child: SizedBox(
                            key: Key('header'),
                            width: double.infinity,
                            height: 60,
                          ),
                        ),
                        Expanded(
                          child: SixWebPageScrollArea(
                            child: ListView(
                              controller: controller,
                              children: [
                                SizedBox(
                                  key: const Key('row'),
                                  height: 100,
                                  child: ListView(
                                    scrollDirection: Axis.horizontal,
                                    children: const [SizedBox(width: 2500)],
                                  ),
                                ),
                                const SizedBox(height: 3000),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          controller.jumpTo(0);
          await tester.pumpAndSettle();
          final bar = find.byType(Scrollbar);
          expect(bar, findsOneWidget);
          final bounds = tester.getRect(bar);
          expect(bounds.right, width);
          final row = tester.getRect(find.byKey(const Key('row')));
          final header = tester.getRect(find.byKey(const Key('header')));
          expect(row.left, header.left);
          expect(row.right, header.right);
          expect(row.width, width == 900 ? 836 : 1680);
          final gesture = await tester.startGesture(
            Offset(bounds.right - 3, bounds.top + 12),
            kind: PointerDeviceKind.mouse,
          );
          await gesture.moveBy(const Offset(0, 175));
          await gesture.up();
          await tester.pumpAndSettle();
          expect(controller.offset, greaterThan(0));
          expect(tester.getRect(find.byKey(const Key('header'))), header);
          expect(tester.takeException(), isNull);
        }
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );
  }
}
