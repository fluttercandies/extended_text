import 'package:extended_text/src/extended/rendering/paragraph.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

TextRange r(int start, int end) => TextRange(start: start, end: end);
void main() {
  test('subtract both disjoint masks from a single span', () {
    expect(
      subtractOverflowSelectionRanges(r(0, 6), <TextRange>[r(0, 2), r(4, 6)]),
      <TextRange>[r(2, 4)],
    );
  });
  test(
    'overlapping, adjacent, repeated and out-of-order masks form one union',
    () {
      expect(
        subtractOverflowSelectionRanges(r(0, 12), <TextRange>[
          r(8, 10),
          r(4, 7),
          r(2, 5),
          r(7, 8),
          r(2, 5),
        ]),
        <TextRange>[r(0, 2), r(10, 12)],
      );
    },
  );
  test('masks are clipped at both span boundaries', () {
    expect(
      subtractOverflowSelectionRanges(r(10, 20), <TextRange>[
        r(0, 12),
        r(15, 30),
      ]),
      <TextRange>[r(12, 15)],
    );
  });
  test(
    'completely covered spans produce no fragments, including adjacent masks',
    () {
      expect(
        subtractOverflowSelectionRanges(r(10, 20), <TextRange>[
          r(9, 15),
          r(15, 21),
        ]),
        isEmpty,
      );
    },
  );
  test(
    'unaffected, empty or collapsed masks preserve the complete span once',
    () {
      expect(
        subtractOverflowSelectionRanges(r(10, 20), <TextRange>[
          r(1, 10),
          r(20, 22),
          r(15, 15),
        ]),
        <TextRange>[r(10, 20)],
      );
      expect(
        subtractOverflowSelectionRanges(r(10, 20), <TextRange>[]),
        <TextRange>[r(10, 20)],
      );
      expect(
        subtractOverflowSelectionRanges(r(15, 15), <TextRange>[]),
        isEmpty,
      );
    },
  );
}
