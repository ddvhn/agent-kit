import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'feel_check.dart';

/// A sheet the finger holds, good or with the three usual faults.
class _Sheet extends StatefulWidget {
  final bool isGood;

  const _Sheet({required this.isGood});

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> with SingleTickerProviderStateMixin {
  static const _height = 400.0;
  late final _way = AnimationController.unbounded(vsync: this, value: _height);
  var _isGone = false;
  var _pulled = 0.0;

  @override
  void initState() {
    super.initState();
    _way.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.linear,
    );
  }

  @override
  void dispose() {
    _way.dispose();
    super.dispose();
  }

  void _end(DragEndDetails details) {
    final speed = details.primaryVelocity!;
    final closes = widget.isGood
        ? speed > 500 || speed > -50 && _way.value > _height / 2
        : speed > 500 || _way.value > _height / 2;
    final left = closes ? _height - _way.value : _way.value;
    final time = widget.isGood && speed.abs() > 500
        ? Duration(milliseconds: (left / speed.abs() * 1000).ceil())
        : const Duration(milliseconds: 300);
    _way
        .animateTo(closes ? _height : 0, duration: time, curve: Curves.linear)
        .whenComplete(() {
          if (closes && mounted) setState(() => _isGone = true);
        });
  }

  @override
  Widget build(BuildContext context) => _isGone
      ? const SizedBox()
      : AnimatedBuilder(
          animation: _way,
          builder: (context, child) =>
              Transform.translate(offset: Offset(0, _way.value), child: child),
          child: GestureDetector(
            dragStartBehavior: DragStartBehavior.down,
            onVerticalDragStart: (_) {
              _pulled = widget.isGood ? _way.value : 0;
              _way.stop();
            },
            onVerticalDragUpdate: (details) =>
                _way.value = _pulled += details.delta.dy,
            onVerticalDragEnd: _end,
            child: const SizedBox(
              key: ValueKey('sheet'),
              height: _height,
              width: 390,
              child: ColoredBox(
                color: Colors.white,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Text('handle'),
                ),
              ),
            ),
          ),
        );
}

Future<List<String>> _sheetFaults(WidgetTester tester, {required bool isGood}) {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return findSheetFaults(
    tester,
    open: () => tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.bottomCenter,
          child: _Sheet(isGood: isGood),
        ),
      ),
    ),
    reset: () => tester.pumpWidget(const SizedBox()),
    sheet: find.byKey(const ValueKey('sheet')),
    handle: find.text('handle'),
  );
}

Widget _pressable({required Duration delay}) => MaterialApp(
  home: Center(child: _Pressable(delay: delay)),
);

class _Pressable extends StatefulWidget {
  final Duration delay;

  const _Pressable({required this.delay});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  var _isDown = false;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => Future<void>.delayed(widget.delay, () {
      if (mounted) setState(() => _isDown = true);
    }),
    child: SizedBox.square(
      dimension: 60,
      child: ColoredBox(color: _isDown ? Colors.teal : Colors.white),
    ),
  );
}

void main() {
  testWidgets('a good sheet has no faults', (tester) async {
    expect(await _sheetFaults(tester, isGood: true), isEmpty);
  });

  testWidgets('a bad one has all three', (tester) async {
    expect(await _sheetFaults(tester, isGood: false), hasLength(3));
  });

  testWidgets('tells where a sheet rests after the finger', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Align(
          alignment: Alignment.bottomCenter,
          child: _Sheet(isGood: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final rest = await restsAfter(
      tester,
      find.byKey(const ValueKey('sheet')),
      handle: find.text('handle'),
      way: 120,
    );

    expect(rest, 444);
  });

  testWidgets('tells how late a control answers', (tester) async {
    await tester.pumpWidget(_pressable(delay: Duration.zero));
    await expectAnswersAtOnce(tester, find.byType(_Pressable));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _pressable(delay: const Duration(milliseconds: 100)),
    );
    expect(
      await timeToAnswer(tester, find.byType(_Pressable)),
      greaterThan(const Duration(milliseconds: 90)),
    );
  });

  testWidgets('a control without an answer is told apart', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Text('word')));
    expect(await timeToAnswer(tester, find.text('word')), isNull);
  });

  testWidgets('a late banner that pushes the page is a shift', (tester) async {
    Widget page({required bool hasBanner}) => MaterialApp(
      home: Column(
        children: [
          if (hasBanner) const SizedBox(key: ValueKey('banner'), height: 50),
          const Text('sum', key: ValueKey('sum')),
        ],
      ),
    );
    await tester.pumpWidget(page(hasBanner: false));
    Future<void> change() => tester.pumpWidget(page(hasBanner: true));

    expect(await shiftsDuring(tester, change), ['«sum» moved by 0, 50']);
  });

  test('a jump between two frames is not smooth', () {
    List<Offset> way(List<double> places) => [
      for (final y in places) Offset(0, y),
    ];
    expectSmooth(way([0, 20, 40, 60, 80, 100]));
    expect(
      () => expectSmooth(way([0, 10, 80, 90, 100])),
      throwsA(isA<TestFailure>()),
    );
    expect(
      () => expectSmooth(way([0, 30, 20, 50, 80, 100])),
      throwsA(isA<TestFailure>()),
    );
  });
}
