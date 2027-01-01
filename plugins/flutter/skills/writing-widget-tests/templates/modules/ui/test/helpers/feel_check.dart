import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _frame = Duration(milliseconds: 16);

/// How long after the finger came down [control] first looks different, or
/// null if it did not within [limit]. The finger then slides off, so nothing
/// is pressed in the end.
///
/// Compares pictures of the control, so any answer counts: a tint, a scale,
/// another word.
Future<Duration?> timeToAnswer(
  WidgetTester tester,
  Finder control, {
  Duration limit = const Duration(milliseconds: 400),
}) async {
  final before = await _picture(tester, control);
  final finger = await tester.startGesture(tester.getCenter(control));
  Duration? answered;
  for (var at = _frame; at <= limit && answered == null; at += _frame) {
    await tester.pump(_frame);
    if (_differs(before, await _picture(tester, control))) answered = at;
  }
  await finger.cancel();
  await tester.pumpAndSettle();
  return answered;
}

/// A pressed look must be there at once. [within] leaves room for the first
/// steps of a tint; the delay of a row that waits whether the list is being
/// scrolled (about 100 ms) fails it.
Future<void> expectAnswersAtOnce(
  WidgetTester tester,
  Finder control, {
  Duration within = const Duration(milliseconds: 64),
}) async {
  final answered = await timeToAnswer(tester, control);
  expect(answered, isNotNull, reason: '$control has no pressed look at all');
  expect(
    answered!,
    lessThanOrEqualTo(within),
    reason: '$control answers ${answered.inMilliseconds} ms after the touch',
  );
}

Future<Uint8List> _picture(WidgetTester tester, Finder control) async {
  final view = tester.binding.renderViews.first;
  final at = tester.getRect(control).intersect(Offset.zero & view.size);
  final bytes = await tester.runAsync(() async {
    // ignore: invalid_use_of_protected_member
    final layer = view.layer! as OffsetLayer;
    final ratio = view.flutterView.devicePixelRatio;
    final image = await layer.toImage(
      Rect.fromLTRB(
        at.left * ratio,
        at.top * ratio,
        at.right * ratio,
        at.bottom * ratio,
      ),
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

/// More than a rounding error, on more than a few pixels.
bool _differs(Uint8List a, Uint8List b) {
  if (a.length != b.length) return true;
  var changed = 0;
  for (var i = 0; i < a.length; i++) {
    if ((a[i] - b[i]).abs() > 2 && ++changed > 48) return true;
  }
  return false;
}

/// What stands on the screen before and after [change] and moved meanwhile,
/// though nobody touched it: a banner that pushes the form, a late block, an
/// error line. Texts that left, came, or changed their words don't count;
/// [allowed] names what may move.
Future<List<String>> shiftsDuring(
  WidgetTester tester,
  Future<void> Function() change, {
  bool Function(String text)? allowed,
}) async {
  Map<RenderParagraph, (String, Offset)> read() => {
    for (final element in find.byType(RichText).evaluate())
      if (element.renderObject case final RenderParagraph text
          when text.hasSize)
        text: (text.text.toPlainText(), text.localToGlobal(Offset.zero)),
  };
  final before = read();
  await change();
  final after = read();
  return [
    for (final MapEntry(key: text, value: (words, was)) in before.entries)
      if (after[text] case (final now, final at)?
          when now == words &&
              (at - was).distance > 1 &&
              !(allowed?.call(words) ?? false))
        '«$words» moved by ${(at - was).dx.round()}, ${(at - was).dy.round()}',
  ];
}

/// [change] moves nothing that was on the screen.
Future<void> expectNothingShifts(
  WidgetTester tester,
  Future<void> Function() change, {
  bool Function(String text)? allowed,
}) async {
  final shifts = await shiftsDuring(tester, change, allowed: allowed);
  expect(shifts, isEmpty, reason: shifts.join('\n'));
}

/// The place of [what] in every frame of [length], from now on. Null: not
/// there.
Future<List<Offset?>> recordTravel(
  WidgetTester tester,
  Finder what, {
  Duration length = const Duration(milliseconds: 600),
}) async {
  Offset? place() =>
      what.evaluate().isEmpty ? null : tester.getTopLeft(what.first);
  final places = [place()];
  for (var at = _frame; at <= length; at += _frame) {
    await tester.pump(_frame);
    places.add(place());
  }
  return places;
}

/// A motion without a jump: no frame takes more than [most] of the whole way,
/// and it never turns back by more than a pixel (a spring that overshoots
/// needs [turnsBack]).
void expectSmooth(
  List<Offset?> places, {
  double most = .35,
  bool turnsBack = false,
}) {
  final seen = places.nonNulls.toList();
  final way = (seen.last - seen.first).distance;
  if (way < 8) return;
  final direction = (seen.last - seen.first) / way;
  for (var i = 1; i < seen.length; i++) {
    final step = seen[i] - seen[i - 1];
    final along = step.dx * direction.dx + step.dy * direction.dy;
    expect(
      along,
      lessThanOrEqualTo(way * most),
      reason: 'frame $i takes ${along.round()} of ${way.round()} px at once',
    );
    if (!turnsBack) {
      expect(along, greaterThan(-1), reason: 'frame $i goes back');
    }
  }
}

/// Where [what] comes to rest, in pixels under the top of the screen, after a
/// finger moved it by [way] and let go at [speed] pixels a second (0: it lay still
/// before the release). For a sheet with several stops: a slow release goes to
/// the nearest one, a throw to the next one in its direction.
Future<double> restsAfter(
  WidgetTester tester,
  Finder what, {
  required Finder handle,
  required double way,
  double speed = 0,
}) async {
  final finger = await tester.startGesture(tester.getCenter(handle));
  var clock = Duration.zero;
  Future<void> move(double by) async {
    clock += _frame;
    await finger.moveBy(Offset(0, by), timeStamp: clock);
    await tester.pump(_frame);
  }

  final thrown = speed * .016;
  for (var i = 0; i < 20; i++) {
    await move((way - thrown * 4) / 20);
  }
  for (var i = 0; i < 4; i++) {
    await move(thrown);
  }
  clock += Duration(milliseconds: speed == 0 ? 200 : 2);
  await finger.up(timeStamp: clock);
  await tester.pumpAndSettle();
  return tester.getTopLeft(what).dy;
}

/// The ways a sheet lets go of the finger, as one list of faults. [open] shows
/// the sheet and returns while it is still on its way; [sheet] finds the whole
/// sheet, [handle] what the finger takes.
Future<List<String>> findSheetFaults(
  WidgetTester tester, {
  required Future<void> Function() open,
  required Future<void> Function() reset,
  required Finder sheet,
  required Finder handle,
}) async {
  final faults = <String>[];
  double top() => tester.getTopLeft(sheet).dy;
  bool isOpen() => sheet.evaluate().isNotEmpty;

  // Taken past the middle and thrown back up: the person changed their mind.
  await open();
  await tester.pumpAndSettle();
  final rest = top();
  final height = tester.getSize(sheet).height;
  var finger = await tester.startGesture(tester.getCenter(handle));
  var clock = Duration.zero;
  Future<void> move(double way) async {
    clock += _frame;
    await finger.moveBy(Offset(0, way), timeStamp: clock);
    await tester.pump(_frame);
  }

  final down = min(height * .7, 420) / 20;
  for (var i = 0; i < 20; i++) {
    await move(down);
  }
  for (var i = 0; i < 4; i++) {
    await move(-16);
  }
  await finger.up(timeStamp: clock + const Duration(milliseconds: 4));
  await tester.pumpAndSettle();
  if (!isOpen()) {
    faults.add('pulled past the middle and thrown back up, it closes');
  }
  await reset();

  // Caught on its way up: it goes on from where it is seen.
  await open();
  for (var i = 0; i < 40 && isOpen() && top() - rest > height * .35; i++) {
    await tester.pump(_frame);
  }
  final caught = top();
  if (caught - rest > 24) {
    clock = Duration.zero;
    finger = await tester.startGesture(tester.getCenter(handle));
    await move(12);
    await move(8);
    final jump = (top() - caught).abs();
    if (jump > 40) {
      faults.add(
        'caught ${(caught - rest).round()} px under its place, it jumps '
        '${jump.round()} px',
      );
    }
    await finger.up(timeStamp: clock + const Duration(milliseconds: 200));
  }
  await tester.pumpAndSettle();
  await reset();

  // Thrown gently and hard: what the finger gave is seen after the release.
  final after = <double>[];
  for (final (speed, frames) in [(12.0, 8), (48.0, 3)]) {
    await open();
    await tester.pumpAndSettle();
    finger = await tester.startGesture(tester.getCenter(handle));
    clock = Duration.zero;
    for (var i = 0; i < frames; i++) {
      await move(speed);
    }
    await finger.up(timeStamp: clock + const Duration(milliseconds: 2));
    await tester.pump();
    final released = top();
    await tester.pump(_frame);
    await tester.pump(_frame);
    if (isOpen()) after.add((top() - released) / 2);
    await tester.pumpAndSettle();
    await reset();
  }
  if (after case [final gently, final hard] when hard < gently * 1.5) {
    faults.add(
      'thrown four times as hard, it goes on at the same speed '
      '(${gently.round()} and ${hard.round()} px a frame)',
    );
  }
  return faults;
}
