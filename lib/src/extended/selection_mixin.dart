part of 'package:extended_text/src/extended/rendering/paragraph.dart';

/// Returns each remaining part of [span] after excluding the union of [masks].
/// All ranges are half-open UTF-16 offsets, in logical order.
@visibleForTesting
Iterable<TextRange> subtractOverflowSelectionRanges(
  TextRange span,
  Iterable<TextRange> masks,
) sync* {
  if (span.start >= span.end) {
    return;
  }
  final List<TextRange> ordered =
      masks
          .where(
            (TextRange mask) =>
                mask.start < mask.end &&
                mask.end > span.start &&
                mask.start < span.end,
          )
          .toList()
        ..sort((TextRange a, TextRange b) => a.start.compareTo(b.start));

  int cursor = span.start;
  for (final TextRange mask in ordered) {
    if (mask.end <= cursor) {
      continue;
    }
    if (mask.start > cursor) {
      yield TextRange(start: cursor, end: mask.start);
    }
    cursor = math.max(cursor, mask.end);
    if (cursor >= span.end) {
      return;
    }
  }
  if (cursor < span.end) {
    yield TextRange(start: cursor, end: span.end);
  }
}

mixin SelectionMixin on TextOverflowMixin {
  bool _canSelectPlaceholderSpan = true;
  bool get canSelectPlaceholderSpan => _canSelectPlaceholderSpan;
  set canSelectPlaceholderSpan(bool value) {
    if (_canSelectPlaceholderSpan != value) {
      _canSelectPlaceholderSpan = value;
    }
  }

  @override
  List<_SelectableFragment> _getSelectableFragments() {
    final List<_SelectableFragment> result = <_SelectableFragment>[];
    int start = 0;
    final String plainText = text.toPlainText(includeSemanticsLabels: false);
    final List<TextRange> overflowMasks = <TextRange>[
      for (final _TextRange mask in _overflowSelections ?? <_TextRange>[])
        TextRange(start: mask.start, end: mask.end),
    ];

    text.visitChildren((InlineSpan span) {
      final int length = ExtendedTextLibraryUtils.getInlineOffset(span);

      if (length == 0) {
        return true;
      } else if (span is PlaceholderSpan && !canSelectPlaceholderSpan) {
        start += length;
        return true;
      } else {
        final TextRange spanRange = TextRange(
          start: start,
          end: start + length,
        );
        final Iterable<TextRange> visibleRanges =
            subtractOverflowSelectionRanges(spanRange, overflowMasks);
        for (final TextRange range in visibleRanges) {
          result.add(
            _ExtendedSelectableFragment(
              paragraph: this,
              range: range,
              fullText: plainText,
              specialInlineSpanBase:
                  span is SpecialInlineSpanBase
                      ? span as SpecialInlineSpanBase
                      : null,
            ),
          );
        }
      }
      start += length;

      return true;
    });
    return result;
  }
}

class _ExtendedSelectableFragment extends _SelectableFragment {
  _ExtendedSelectableFragment({
    required super.paragraph,
    required super.fullText,
    required super.range,
    this.specialInlineSpanBase,
  });

  final SpecialInlineSpanBase? specialInlineSpanBase;

  bool get _deleteAll => specialInlineSpanBase?.deleteAll ?? false;

  @override
  SelectedContent? getSelectedContent() {
    if (_textSelectionStart == null || _textSelectionEnd == null) {
      return null;
    }

    if (specialInlineSpanBase != null) {
      final int start =
          math.min(_textSelectionStart!.offset, _textSelectionEnd!.offset);
      final int end =
          math.max(_textSelectionStart!.offset, _textSelectionEnd!.offset);

      if (start == end) {
        return null;
      }
      if (range.start <= start && end <= range.end) {
        return SelectedContent(
            plainText:
                specialInlineSpanBase!.getSelectedContent(fullText.substring(
          start,
          end,
        )));
      } else {
        return null;
      }
    }
    return super.getSelectedContent();
  }

  @override
  void _setSelectionPosition(TextPosition? position, {required bool isEnd}) {
    if (_deleteAll && position != null) {
      // zmtzawqlp
      // move
      if (range.start < position.offset && position.offset < range.end) {
        final double half = (range.end - range.start) / 2;
        if (position.offset < range.start + half) {
          position =
              TextPosition(offset: range.start, affinity: position.affinity);
        } else {
          position =
              TextPosition(offset: range.end, affinity: position.affinity);
        }
      }
    }

    super._setSelectionPosition(position, isEnd: isEnd);
  }
}
