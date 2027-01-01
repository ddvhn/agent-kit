import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// The project's grid, in logical pixels.
final class LayoutRules {
  /// Where a line of text may begin, from the left edge of the screen; the
  /// right edge mirrors them. Centered lines are always allowed.
  final List<double> keylines;

  /// The spaces allowed between two blocks.
  final List<double> steps;

  /// The least drawn height of a control that has a ground of its own.
  final double? drawnControl;

  /// How far off a value may be.
  final double tolerance;

  const LayoutRules({
    required this.keylines,
    required this.steps,
    this.drawnControl,
    this.tolerance = 1,
  });
}

enum LayoutFaultKind {
  /// A line begins on no keyline and is not centered.
  strayEdge,

  /// Two blocks stand apart by a space that is not a step.
  strayGap,

  /// Blocks stand closer to each other than their own content to their edge.
  outerLessThanInner,

  /// A line between two blocks is as far from the one as from the other.
  unboundText,

  /// A word goes on in the next line without a hyphen.
  brokenWord,

  /// One input of a column stands outside it.
  strayInput,

  /// A control is drawn lower than [LayoutRules.drawnControl].
  smallControl,

  /// Five and more digits in a row without a space.
  longNumber,
}

final class LayoutFault {
  final LayoutFaultKind kind;
  final String what;
  final String measured;

  const LayoutFault(this.kind, this.what, this.measured);

  @override
  String toString() => '${kind.name}: $what, $measured';
}

/// What a number can tell about the screen that is on now. It sees what is
/// drawn and not covered; lists are measured as far as they are scrolled.
List<LayoutFault> findLayoutFaults(LayoutRules rules) {
  final binding = WidgetsBinding.instance;
  final view = binding.renderViews.first;
  final screen = Offset.zero & view.size;
  final drawn = _Drawn(screen)..walk(view);
  final faults = <LayoutFault>[
    ..._edges(drawn, rules),
    ..._blocks(drawn, rules),
    ..._words(drawn),
    ..._inputs(drawn, rules),
    if (rules.drawnControl case final least?)
      ..._controls(binding.rootElement!, drawn, least),
  ];
  final seen = <String>{};
  return [
    for (final fault in faults)
      if (seen.add('$fault')) fault,
  ];
}

/// Fails on any fault whose kind is not in [except].
void expectOnGrid(LayoutRules rules, {Set<LayoutFaultKind> except = const {}}) {
  final faults = [
    for (final fault in findLayoutFaults(rules))
      if (!except.contains(fault.kind)) fault,
  ];
  expect(faults, isEmpty, reason: faults.join('\n'));
}

/// Measures every screen at the moment its golden is compared, so that a
/// screen with a golden needs no test of its own for the grid. Set it in
/// `flutter_test_config.dart`:
///
/// ```dart
/// goldenFileComparator =
///     LayoutCheckingComparator(goldenFileComparator, rules);
/// ```
final class LayoutCheckingComparator extends GoldenFileComparator {
  final GoldenFileComparator _pictures;
  final LayoutRules _rules;

  /// Whether the screen of this golden is measured: a picture of one widget
  /// alone, or at a large text size, often has no grid.
  final bool Function(Uri golden) measures;

  /// What to do with the faults; by default the test fails.
  final void Function(Uri golden, List<LayoutFault> faults)? onFaults;

  LayoutCheckingComparator(
    this._pictures,
    this._rules, {
    this.measures = _all,
    this.onFaults,
  });

  static bool _all(Uri _) => true;

  void _measure(Uri golden) {
    if (!measures(golden)) return;
    final faults = findLayoutFaults(_rules);
    if (faults.isEmpty) return;
    final report = onFaults;
    if (report != null) return report(golden, faults);
    throw TestFailure('$golden is off the grid:\n${faults.join('\n')}');
  }

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) {
    _measure(golden);
    return _pictures.compare(imageBytes, golden);
  }

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) =>
      _pictures.update(golden, imageBytes);

  @override
  Uri getTestUri(Uri key, int? version) => _pictures.getTestUri(key, version);
}

final class _Line {
  final Rect at;
  final String text;
  final bool isInput;

  /// A bigger letter has more air before its ink.
  final double size;

  const _Line(this.at, this.text, this.size, {this.isInput = false});
}

final class _Box {
  final Rect at;
  final bool isOpaque;

  const _Box(this.at, {required this.isOpaque});
}

/// Everything drawn, in the order of drawing.
final class _Drawn {
  final Rect screen;
  final lines = <_Line>[];
  final boxes = <_Box>[];

  /// Icons and images: they take the edge of their row.
  final pictures = <Rect>[];
  final paragraphs = <(RenderParagraph, Rect)>[];

  _Drawn(this.screen);

  void walk(RenderObject root) => _walk(root, screen);

  void _walk(RenderObject node, Rect clip) {
    if (node is RenderBox && node.hasSize) _take(node, clip);
    void next(RenderObject child) {
      var inner = clip;
      if (node.describeApproximatePaintClip(child) case final own?) {
        inner = clip.intersect(
          MatrixUtils.transformRect(node.getTransformTo(null), own),
        );
      }
      if (inner.width > 0 && inner.height > 0) _walk(child, inner);
    }

    // The semantic children leave out what is offstage or transparent; these
    // two leave out what is drawn and only not read aloud.
    if (node is RenderExcludeSemantics || node is RenderSemanticsAnnotations) {
      node.visitChildren(next);
    } else {
      node.visitChildrenForSemantics(next);
    }
  }

  void _take(RenderBox node, Rect clip) {
    Rect global(Rect rect) =>
        MatrixUtils.transformRect(node.getTransformTo(null), rect);
    final ground = _ground(node);
    if (ground != null && ground.a > 0) {
      final at = global(Offset.zero & node.size).intersect(clip);
      if (at.width <= 0 || at.height <= 0) return;
      if (ground.a == 1) _cover(at);
      boxes.add(_Box(at, isOpaque: ground.a == 1));
    }
    if (_isPicture(node)) pictures.add(global(Offset.zero & node.size));
    if (node is RenderParagraph) {
      final text = node.text.toPlainText(includePlaceholders: false);
      if (text.trim().isEmpty) return;
      // An icon is a letter of its own font: a picture, not a line.
      if (text.length == 1 && text.codeUnitAt(0) >= 0xE000) {
        pictures.add(global(Offset.zero & node.size));
        return;
      }
      paragraphs.add((node, clip));
      final rows = <double, Rect>{};
      // By its words: the space a wrapped line ends with is not drawn.
      for (final box in [
        for (final word in RegExp(r'\S+').allMatches(text))
          ...node.getBoxesForSelection(
            TextSelection(baseOffset: word.start, extentOffset: word.end),
          ),
      ]) {
        final rect = box.toRect();
        if (rect.width <= 0) continue;
        final row = rows.keys.where((y) => (y - rect.bottom).abs() < 6);
        final key = row.isEmpty ? rect.bottom : row.first;
        rows[key] = rows[key]?.expandToInclude(rect) ?? rect;
      }
      final size = node.text.style?.fontSize ?? 14;
      for (final row in rows.values) {
        _addLine(_Line(global(row), text, size), clip);
      }
    } else if (node is RenderEditable) {
      final text = node.text?.toPlainText() ?? '';
      if (text.isEmpty) return;
      final at = global(
        Rect.fromLTWH(
          0,
          0,
          min(
            node.maxScrollExtent > 0 ? node.size.width : _width(node),
            node.size.width,
          ),
          node.size.height,
        ),
      );
      final shift = switch (node.textAlign) {
        TextAlign.center => (node.size.width - at.width) / 2,
        TextAlign.right || TextAlign.end => node.size.width - at.width,
        _ => 0.0,
      };
      _addLine(
        _Line(
          at.translate(shift, 0),
          text,
          node.text?.style?.fontSize ?? 14,
          isInput: true,
        ),
        clip,
      );
    }
  }

  double _width(RenderEditable node) {
    final boxes = node.getBoxesForSelection(
      TextSelection(
        baseOffset: 0,
        extentOffset: node.text!.toPlainText().length,
      ),
    );
    if (boxes.isEmpty) return node.size.width;
    return boxes.map((box) => box.right).reduce(max) -
        boxes.map((box) => box.left).reduce(min);
  }

  void _addLine(_Line line, Rect clip) {
    final seen = line.at.intersect(clip);
    // Half a line at the edge of a list is not on the screen yet.
    if (seen.height < line.at.height * .6 || seen.width <= 0) return;
    lines.add(line);
  }

  /// What is drawn now hides what was drawn there before.
  void _cover(Rect at) {
    bool isHidden(Rect rect) {
      final both = rect.intersect(at);
      return both.width > 0 &&
          both.height > 0 &&
          both.width * both.height > rect.width * rect.height * .5;
    }

    lines.removeWhere((line) => isHidden(line.at));
    paragraphs.removeWhere(
      (entry) => isHidden(
        MatrixUtils.transformRect(
          entry.$1.getTransformTo(null),
          Offset.zero & entry.$1.size,
        ),
      ),
    );
    boxes.removeWhere((box) => isHidden(box.at));
    pictures.removeWhere(isHidden);
  }

  /// The smallest thing drawn around [rect].
  Rect around(Rect rect) => boxes
      .map((box) => box.at)
      .where((box) => box.inflate(1).contains(rect.center) && box != rect)
      .where((box) => box.width > rect.width)
      .fold(screen, (best, box) => box.width < best.width ? box : best);
}

bool _isPicture(RenderBox node) {
  if (node.size.width < 4 || node.size.width > 64) return false;
  if (node is RenderImage) return true;
  if (node is RenderCustomPaint) {
    return node.painter != null && node.child == null;
  }
  // The pictures of SVG packages are private render objects.
  return '${node.runtimeType}'.contains(RegExp('Picture|Vector|Svg'));
}

Color? _ground(RenderBox node) => switch (node) {
  RenderDecoratedBox(:final BoxDecoration decoration) =>
    decoration.color ??
        decoration.gradient?.colors.first ??
        (decoration.border == null ? null : const Color(0x01000000)),
  RenderDecoratedBox(:final ShapeDecoration decoration) => decoration.color,
  RenderPhysicalModel(:final color) => color,
  RenderPhysicalShape(:final color) => color,
  // The render object of `ColoredBox` is private.
  _ => switch (node.debugCreator) {
    DebugCreator(:final element) => switch (element.widget) {
      ColoredBox(:final color) => color,
      _ => null,
    },
    _ => null,
  },
};

String _short(String text) {
  final line = text.replaceAll('\n', ' ');
  return '«${line.length > 32 ? '${line.substring(0, 31)}…' : line}»';
}

String _n(double value) => value.toStringAsFixed(1).replaceAll('.0', '');

bool _isOn(double value, Iterable<double> places, double tolerance) =>
    places.any((place) => (value - place).abs() <= tolerance);

bool _sameRow(Rect a, Rect b) =>
    min(a.bottom, b.bottom) - max(a.top, b.top) >= min(a.height, b.height) * .5;

Iterable<LayoutFault> _edges(_Drawn drawn, LayoutRules rules) sync* {
  final width = drawn.screen.width;
  for (final line in drawn.lines) {
    final around = drawn.around(line.at);
    final row = [
      for (final other in drawn.lines)
        if (_sameRow(other.at, line.at) && drawn.around(other.at) == around)
          other.at,
    ];
    // Only the first thing of a row has an edge to keep.
    final isFirst =
        row.every((other) => other.left >= line.at.left - .5) &&
        ![for (final box in drawn.boxes) box.at, ...drawn.pictures].any(
          (other) =>
              _sameRow(other, line.at) &&
              other.right <= line.at.left + 1 &&
              other.left >= around.left - 1,
        );
    if (!isFirst) continue;
    // A small box (a button, a chip) keeps its own padding.
    if (around != drawn.screen && around.width < width * .6) continue;
    final whole = row.reduce((a, b) => a.expandToInclude(b));
    final slack = rules.tolerance + line.size * .05;
    final isCentered = [
      line.at.center.dx,
      whole.center.dx,
    ].any((x) => _isOn(x, [width / 2, around.center.dx], slack + 1));
    if (isCentered) continue;
    if (_isOn(line.at.left, rules.keylines, slack)) continue;
    if (line.at.left > width / 2 &&
        _isOn(width - line.at.right, rules.keylines, slack)) {
      continue;
    }
    yield LayoutFault(
      LayoutFaultKind.strayEdge,
      _short(line.text),
      'begins at ${_n(line.at.left)}, its row is centered at '
      '${_n(whole.center.dx)} of ${_n(width / 2)}',
    );
  }
}

Iterable<LayoutFault> _blocks(_Drawn drawn, LayoutRules rules) sync* {
  final screen = drawn.screen;
  final wide = [
    for (final box in drawn.boxes)
      if (box.at.width >= screen.width * .6 &&
          box.at.width < screen.width - 2 &&
          box.at.height >= 24)
        box.at,
  ];
  // The outermost only: what is inside a card is its content.
  final blocks = [
    for (final box in wide)
      if (!wide.any(
        (other) =>
            other != box &&
            other.inflate(.5).expandToInclude(box) == other.inflate(.5),
      ))
        box,
  ]..sort((a, b) => a.top.compareTo(b.top));
  double? padding(Rect block) {
    final words = [
      for (final line in drawn.lines)
        if (block.contains(line.at.center)) line.at,
    ];
    if (words.isEmpty) return null;
    final first = [
      ...words,
      for (final box in drawn.boxes)
        if (box.at != block && block.contains(box.at.center)) box.at,
      for (final picture in drawn.pictures)
        if (block.contains(picture.center)) picture,
    ].reduce((a, b) => a.left < b.left ? a : b);
    if ((first.center.dx - block.center.dx).abs() < 3) return null;
    return first.left - block.left;
  }

  for (final block in blocks) {
    final inner = padding(block);
    final outer = block.left;
    if (inner != null && outer > 0 && inner > outer + rules.tolerance + 1) {
      yield LayoutFault(
        LayoutFaultKind.outerLessThanInner,
        'the block at y ${_n(block.top)}',
        '${_n(outer)} outside, ${_n(inner)} inside',
      );
    }
  }
  for (var i = 0; i + 1 < blocks.length; i++) {
    final (upper, lower) = (blocks[i], blocks[i + 1]);
    final gap = lower.top - upper.bottom;
    if (gap <= rules.tolerance) continue;
    final between = [
      for (final line in drawn.lines)
        if (line.at.center.dy > upper.bottom && line.at.center.dy < lower.top)
          line,
    ]..sort((a, b) => a.at.top.compareTo(b.at.top));
    final hasOther = drawn.boxes.any(
      (box) =>
          box.at.center.dy > upper.bottom &&
          box.at.center.dy < lower.top &&
          box.at.width < screen.width * .6,
    );
    if (between.isEmpty && !hasOther) {
      if (!_isOn(gap, rules.steps, rules.tolerance) &&
          gap < rules.steps.reduce(max) * 2) {
        yield LayoutFault(
          LayoutFaultKind.strayGap,
          'the blocks at y ${_n(upper.bottom)} and ${_n(lower.top)}',
          '${_n(gap)} apart',
        );
      }
    } else if (!hasOther &&
        between.map((line) => line.text).toSet().length == 1) {
      final above = between.first.at.top - upper.bottom;
      final below = lower.top - between.last.at.bottom;
      if ((above - below).abs() < 4 && above < rules.steps.reduce(max) * 2) {
        yield LayoutFault(
          LayoutFaultKind.unboundText,
          _short(between.first.text),
          '${_n(above)} to the block above, ${_n(below)} to the one below',
        );
      }
    }
  }
}

Iterable<LayoutFault> _words(_Drawn drawn) sync* {
  for (final (paragraph, _) in drawn.paragraphs) {
    final text = paragraph.text.toPlainText(includePlaceholders: false);
    for (final word in RegExp(r'[^\s\-‐–—/\u200B]+').allMatches(text)) {
      final rows = {
        for (final box in paragraph.getBoxesForSelection(
          TextSelection(baseOffset: word.start, extentOffset: word.end),
        ))
          if (box.right > box.left) box.bottom.round(),
      };
      if (rows.length > 1 && rows.reduce(max) - rows.reduce(min) > 6) {
        yield LayoutFault(
          LayoutFaultKind.brokenWord,
          _short(text),
          '«${word[0]}» is on ${rows.length} lines',
        );
      }
    }
  }
  for (final line in drawn.lines) {
    final number = RegExp(r'\d{5,}').firstMatch(line.text);
    if (number != null) {
      yield LayoutFault(
        LayoutFaultKind.longNumber,
        _short(line.text),
        '${number[0]!.length} digits without a space',
      );
    }
  }
}

Iterable<LayoutFault> _inputs(_Drawn drawn, LayoutRules rules) sync* {
  final inputs = [
    for (final line in drawn.lines)
      if (line.isInput) (line, drawn.around(line.at)),
  ];
  for (final (line, box) in inputs) {
    final others = inputs.where((other) => other.$2 != box);
    final twins = <double, int>{};
    for (final (_, other) in others) {
      twins.update(other.left, (n) => n + 1, ifAbsent: () => 1);
    }
    final column = twins.entries.where((e) => e.value >= 2);
    if (column.isEmpty || _isOn(box.left, twins.keys, rules.tolerance)) {
      continue;
    }
    yield LayoutFault(
      LayoutFaultKind.strayInput,
      _short(line.text),
      'its box begins at ${_n(box.left)}, the others at '
      '${_n(column.first.key)}',
    );
  }
}

Iterable<LayoutFault> _controls(
  Element root,
  _Drawn drawn,
  double least,
) sync* {
  final controls = <(Rect, String)>[];
  void visit(Element element) {
    final isControl = switch (element.widget) {
      InkResponse(:final onTap) => onTap != null,
      GestureDetector(:final onTap) => onTap != null,
      _ => false,
    };
    final box = element.renderObject;
    if (isControl && box is RenderBox && box.attached && box.hasSize) {
      final at = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
      controls.add((at, '${element.widget.runtimeType}'));
    }
    element.debugVisitOnstageChildren(visit);
  }

  visit(root);
  for (final (at, _) in controls) {
    if (!drawn.screen.contains(at.center)) continue;
    final words = drawn.lines.where((line) => at.contains(line.at.center));
    final ground = [
      for (final box in drawn.boxes)
        if (at.inflate(1).contains(box.at.topLeft) &&
            at.inflate(1).contains(box.at.bottomRight) &&
            words.isNotEmpty &&
            words.every((line) => box.at.contains(line.at.center)))
          box.at,
    ];
    if (ground.isEmpty) continue;
    final biggest = ground.reduce((a, b) => a.height > b.height ? a : b);
    if (biggest.height < least - 1) {
      yield LayoutFault(
        LayoutFaultKind.smallControl,
        _short(words.first.text),
        'drawn ${_n(biggest.width)} × ${_n(biggest.height)}',
      );
    }
  }
}
