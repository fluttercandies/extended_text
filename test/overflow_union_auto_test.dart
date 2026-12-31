import 'package:extended_text/extended_text.dart';
import 'package:extended_text/src/extended/rendering/paragraph.dart';
// Material widgets remain necessary for the declared Flutter 3.29 floor.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const TextStyle style = TextStyle(
  fontFamily: 'Ahem',
  fontSize: 10,
  height: 1.2,
  color: Colors.black,
);

class Marker extends StatelessWidget {
  const Marker({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 20,
    height: 10,
    child: ColoredBox(color: Colors.green),
  );
}

Widget tree(
  InlineSpan span, {
  required double width,
  TextOverflowPosition? position = TextOverflowPosition.auto,
  bool canSelectPlaceholderSpan = true,
  void Function(SelectedContent?)? onChanged,
}) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SelectionArea(
        onSelectionChanged: onChanged,
        child: SizedBox(
          width: width,
          child: ExtendedText.rich(
            span,
            style: style,
            textDirection: TextDirection.ltr,
            maxLines: 1,
            canSelectPlaceholderSpan: canSelectPlaceholderSpan,
            overflowWidget:
                position == null
                    ? null
                    : TextOverflowWidget(
                      position: position,
                      child: const Marker(),
                    ),
          ),
        ),
      ),
    ),
  ),
);
ExtendedRenderParagraph paragraph(WidgetTester t) =>
    t.allRenderObjects.whereType<ExtendedRenderParagraph>().toSet().single;
List<TextRange> markerMasks(WidgetTester t, ExtendedRenderParagraph p) {
  final List<TextRange> result = <TextRange>[];
  for (int i = 0; i < t.widgetList(find.byType(Marker)).length; i++) {
    final Finder finder = find.byType(Marker).at(i);
    final Rect r = t.getRect(finder);
    final Rect local = Rect.fromPoints(
      p.globalToLocal(r.topLeft),
      p.globalToLocal(r.bottomRight),
    );
    final int a = p.getPositionForOffset(local.centerLeft).offset;
    final int b = p.getPositionForOffset(local.centerRight).offset;
    print('MARKER $i local=$local offsets=$a/$b');
    if (a < b) {
      result.add(TextRange(start: a, end: b));
    }
  }
  return result;
}

List<int> selectedOffsets(ExtendedRenderParagraph p) => <int>[
  for (final TextSelection sel in p.selections)
    for (int i = sel.start; i < sel.end; i++) i,
];
void main() {
  testWidgets('real auto LTR two disjoint masks', (WidgetTester tester) async {
    const String prefix = 'ABCDEFGHIJKLMNOPQRSTUV';
    const String visible = 'KEEP';
    const String suffix = 'abcdefghijklmnopqrstuv';
    SelectedContent? content;
    final TextSpan span = TextSpan(
      children: <InlineSpan>[
        const TextSpan(text: prefix),
        SpecialTextSpan(
          text: visible,
          actualText: visible,
          start: prefix.length,
          keepVisible: true,
        ),
        const TextSpan(text: suffix),
      ],
    );
    await tester.pumpWidget(
      tree(span, width: 140, onChanged: (SelectedContent? c) => content = c),
    );
    expect(tester.takeException(), isNull);
    final ExtendedRenderParagraph p = paragraph(tester);
    final String plain = p.text.toPlainText(includeSemanticsLabels: false);
    print(
      'AUTO plain=$plain length=${plain.length} childCount=${p.childCount}',
    );
    final List<TextRange> masks = markerMasks(tester, p);
    expect(masks.length, 2);
    expect(masks[0].end, lessThan(masks[1].start));
    tester
        .state<SelectableRegionState>(find.byType(SelectableRegion))
        .selectAll(SelectionChangedCause.keyboard);
    await tester.pump();
    expect(tester.takeException(), isNull);
    final List<int> actual = selectedOffsets(p);
    final List<int> expected = <int>[
      for (int i = 0; i < plain.length; i++)
        if (!masks.any((TextRange m) => m.start <= i && i < m.end)) i,
    ];
    print(
      'AUTO selections=${p.selections} offsets=$actual expected=$expected selectedContent=${content?.plainText}',
    );
    expect(actual, expected);
    expect(
      content?.plainText,
      String.fromCharCodes(expected.map((int i) => plain.codeUnitAt(i))),
    );
  });

  testWidgets('real auto hidden whole spans and unaffected special span', (
    WidgetTester tester,
  ) async {
    const String prefix = 'ABCDEFGHIJKLMNOPQRSTUV',
        visible = 'KEEP',
        suffix = 'abcdefghijklmnopqrstuv';
    final TextSpan span = TextSpan(
      children: <InlineSpan>[
        for (final String c in prefix.split('')) TextSpan(text: c),
        SpecialTextSpan(
          text: visible,
          actualText: visible,
          start: prefix.length,
          keepVisible: true,
        ),
        for (final String c in suffix.split('')) TextSpan(text: c),
      ],
    );
    SelectedContent? content;
    await tester.pumpWidget(
      tree(span, width: 140, onChanged: (SelectedContent? c) => content = c),
    );
    expect(tester.takeException(), isNull);
    final ExtendedRenderParagraph p = paragraph(tester);
    final String plain = p.text.toPlainText(includeSemanticsLabels: false);
    final List<TextRange> masks = markerMasks(tester, p);
    expect(masks.length, 2);
    expect(masks[0].end, lessThan(masks[1].start));
    tester
        .state<SelectableRegionState>(find.byType(SelectableRegion))
        .selectAll(SelectionChangedCause.keyboard);
    await tester.pump();
    final List<int> expected = <int>[
      for (int i = 0; i < plain.length; i++)
        if (!masks.any((TextRange m) => m.start <= i && i < m.end)) i,
    ];
    print(
      'AUTO per-span plain=$plain selections=${p.selections} expected=$expected content=${content?.plainText}',
    );
    expect(selectedOffsets(p), expected);
    expect(
      content?.plainText,
      String.fromCharCodes(expected.map((int i) => plain.codeUnitAt(i))),
    );
  });
  testWidgets('single end overflow retains existing mask semantics', (
    WidgetTester tester,
  ) async {
    const String text = 'ABCDEFGHIJKLMNOPQRSTUV';
    SelectedContent? content;
    await tester.pumpWidget(
      tree(
        const TextSpan(text: text),
        width: 100,
        position: TextOverflowPosition.end,
        onChanged: (SelectedContent? c) => content = c,
      ),
    );
    expect(tester.takeException(), isNull);
    final ExtendedRenderParagraph p = paragraph(tester);
    final List<TextRange> masks = markerMasks(tester, p);
    expect(masks.length, 1);
    tester
        .state<SelectableRegionState>(find.byType(SelectableRegion))
        .selectAll(SelectionChangedCause.keyboard);
    await tester.pump();
    final List<int> expected = <int>[
      for (int i = 0; i < text.length; i++)
        if (!masks.any((TextRange m) => m.start <= i && i < m.end)) i,
    ];
    print(
      'SINGLE expected=$expected selections=${p.selections} content=${content?.plainText}',
    );
    expect(selectedOffsets(p), expected);
    expect(
      content?.plainText,
      String.fromCharCodes(expected.map((int i) => text.codeUnitAt(i))),
    );
  });
  for (final bool allow in <bool>[true]) {
    testWidgets(
      'no overflow UTF16, special actualText and WidgetSpan canSelect=$allow',
      (WidgetTester tester) async {
        final TextSpan span = TextSpan(
          children: <InlineSpan>[
            const TextSpan(text: 'A😀'),
            const WidgetSpan(
              child: SizedBox(
                width: 10,
                height: 10,
                child: ColoredBox(color: Colors.red),
              ),
            ),
            SpecialTextSpan(
              text: 'B',
              actualText: '[B]',
              start: 4,
              deleteAll: true,
            ),
            const TextSpan(text: 'C'),
          ],
        );
        SelectedContent? content;
        await tester.pumpWidget(
          tree(
            span,
            width: 300,
            position: null,
            canSelectPlaceholderSpan: allow,
            onChanged: (SelectedContent? c) => content = c,
          ),
        );
        expect(tester.takeException(), isNull);
        final ExtendedRenderParagraph p = paragraph(tester);
        final String plain = p.text.toPlainText(includeSemanticsLabels: false);
        expect(plain, 'A😀\uFFFCBC');
        tester
            .state<SelectableRegionState>(find.byType(SelectableRegion))
            .selectAll(SelectionChangedCause.keyboard);
        await tester.pump();
        print(
          'NO OVERFLOW placeholder=$allow plain=$plain selections=${p.selections} content=${content?.plainText}',
        );
        expect(selectedOffsets(p), <int>[0, 1, 2, if (allow) 3, 4, 5]);
        expect(content?.plainText, allow ? 'A😀\uFFFC[B]C' : 'A😀[B]C');
      },
    );
  }

  testWidgets(
    'single overflow re-registers selection without excluded placeholder',
    (WidgetTester tester) async {
      final TextSpan span = TextSpan(
        children: <InlineSpan>[
          const TextSpan(text: 'A😀'),
          const WidgetSpan(
            child: SizedBox(
              width: 10,
              height: 10,
              child: ColoredBox(color: Colors.red),
            ),
          ),
          SpecialTextSpan(
            text: 'B',
            actualText: '[B]',
            start: 4,
            deleteAll: true,
          ),
          const TextSpan(text: 'CDEFGHIJKLMNOPQRSTUVWXYZ'),
        ],
      );
      SelectedContent? content;
      await tester.pumpWidget(
        tree(
          span,
          width: 140,
          position: TextOverflowPosition.end,
          canSelectPlaceholderSpan: false,
          onChanged: (SelectedContent? c) => content = c,
        ),
      );
      expect(tester.takeException(), isNull);
      final ExtendedRenderParagraph p = paragraph(tester);
      final String plain = p.text.toPlainText(includeSemanticsLabels: false);
      final List<TextRange> masks = markerMasks(tester, p);
      expect(masks.length, 1);
      tester
          .state<SelectableRegionState>(find.byType(SelectableRegion))
          .selectAll(SelectionChangedCause.keyboard);
      await tester.pump();
      final List<int> expected = <int>[
        for (int i = 0; i < plain.length; i++)
          if (i != 3 && !masks.any((TextRange m) => m.start <= i && i < m.end))
            i,
      ];
      print(
        'SINGLE PLACEHOLDER allowed=${p.canSelectPlaceholderSpan} selections=${p.selections} expected=$expected content=${content?.plainText}',
      );
      expect(p.canSelectPlaceholderSpan, isFalse);
      expect(selectedOffsets(p), expected);
      expect(
        content?.plainText,
        String.fromCharCodes(
          expected.map((int i) => plain.codeUnitAt(i)),
        ).replaceFirst('B', '[B]'),
      );
    },
  );
}
