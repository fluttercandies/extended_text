import 'package:extended_text/extended_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(),
      child: Center(
        child: DefaultTextStyle(
          style: const TextStyle(color: Color(0xFF000000), fontSize: 14),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('rich text lays out and hit-tests an inline widget', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    const Key inlineKey = ValueKey<String>('inline');
    await tester.pumpWidget(
      _host(
        ExtendedText.rich(
          TextSpan(
            children: <InlineSpan>[
              const TextSpan(text: 'Before '),
              WidgetSpan(
                child: GestureDetector(
                  key: inlineKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: () => taps++,
                  child: const SizedBox(width: 24, height: 14),
                ),
              ),
              const TextSpan(text: ' after'),
            ],
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byKey(inlineKey)), const Size(24, 14));
    await tester.tap(find.byKey(inlineKey));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('end overflow places a tappable widget inside one line', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    const Key overflowKey = ValueKey<String>('overflow');
    const Key textKey = ValueKey<String>('text');
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 140,
          child: ExtendedText(
            'This text is long enough to overflow the available width.',
            key: textKey,
            maxLines: 1,
            overflowWidget: TextOverflowWidget(
              child: GestureDetector(
                key: overflowKey,
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
                child: const SizedBox(width: 20, height: 10),
              ),
            ),
          ),
        ),
      ),
    );

    final Rect textRect = tester.getRect(find.byKey(textKey));
    final Rect overflowRect = tester.getRect(find.byKey(overflowKey));
    expect(overflowRect.left, greaterThan(textRect.left));
    expect(overflowRect.right, lessThanOrEqualTo(textRect.right + 0.01));
    expect(overflowRect.top, greaterThanOrEqualTo(textRect.top));
    expect(overflowRect.bottom, lessThanOrEqualTo(textRect.bottom + 0.01));
    await tester.tap(find.byKey(overflowKey));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'gradient rendering invokes the paint callback on laid-out text',
    (WidgetTester tester) async {
      int paints = 0;
      await tester.pumpWidget(
        _host(
          ExtendedText(
            'Gradient',
            gradientConfig: GradientConfig(
              gradient: const LinearGradient(
                colors: <Color>[Color(0xFFFF0000), Color(0xFF0000FF)],
              ),
              beforeDrawGradient: (
                PaintingContext context,
                TextPainter painter,
                Offset offset,
              ) {
                expect(painter.plainText, 'Gradient');
                expect(painter.width, greaterThan(0));
                paints++;
              },
            ),
          ),
        ),
      );
      expect(paints, greaterThan(0));
      expect(tester.takeException(), isNull);
    },
  );
}
