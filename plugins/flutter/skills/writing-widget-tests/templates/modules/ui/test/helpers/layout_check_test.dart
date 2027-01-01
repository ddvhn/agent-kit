import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'layout_check.dart';

const _rules = LayoutRules(
  keylines: [16, 32, 88],
  steps: [4, 8, 12, 16, 24, 32],
  drawnControl: 44,
);

final class _Pictures extends GoldenFileComparator {
  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async => true;

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) async {}
}

Widget _card({double height = 52, double inset = 16, Widget? child}) =>
    Container(
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: EdgeInsets.symmetric(horizontal: inset),
      color: Colors.white,
      alignment: Alignment.centerLeft,
      child: child ?? const Text('card'),
    );

Future<Set<LayoutFaultKind>> _faults(
  WidgetTester tester,
  List<Widget> column,
) async {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: column,
        ),
      ),
    ),
  );
  return {for (final fault in findLayoutFaults(_rules)) fault.kind};
}

Widget _button(double height) => Align(
  child: GestureDetector(
    onTap: () {},
    child: Container(
      width: 120,
      height: height,
      color: Colors.teal,
      alignment: Alignment.center,
      child: const Text('Copy'),
    ),
  ),
);

Widget _input(double left) => Padding(
  padding: EdgeInsets.only(left: left, right: 16),
  child: Container(
    color: Colors.grey.shade200,
    child: TextField(controller: TextEditingController(text: '200')),
  ),
);

void main() {
  testWidgets('a straight screen has no faults', (tester) async {
    expect(
      await _faults(tester, [
        const Center(child: Text('Title')),
        const SizedBox(
          width: 200,
          child: Text(
            'a long explanation that wraps to several centered lines here',
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 16),
        _card(),
        const SizedBox(height: 24),
        const Padding(
          padding: EdgeInsets.only(left: 32),
          child: Text('Heading'),
        ),
        const SizedBox(height: 8),
        _card(),
        const SizedBox(height: 16),
        _card(
          child: const Row(
            children: [
              Icon(Icons.add, size: 24),
              SizedBox(width: 5),
              Text('after a picture'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _button(44),
      ]),
      isEmpty,
    );
  });

  for (final (name, kind, column) in <(String, LayoutFaultKind, List<Widget>)>[
    (
      'a line on no keyline',
      LayoutFaultKind.strayEdge,
      [const Padding(padding: EdgeInsets.only(left: 20), child: Text('word'))],
    ),
    (
      'a sum that is nearly centered',
      LayoutFaultKind.strayEdge,
      [
        const Padding(
          padding: EdgeInsets.only(left: 120),
          child: Row(children: [Text(r'$'), SizedBox(width: 8), Text('375')]),
        ),
      ],
    ),
    (
      'a big sum a little off the center',
      LayoutFaultKind.strayEdge,
      [
        const Padding(
          padding: EdgeInsets.only(left: 14),
          child: Center(child: Text('2380', style: TextStyle(fontSize: 60))),
        ),
      ],
    ),
    (
      'a gap that is no step',
      LayoutFaultKind.strayGap,
      [_card(), const SizedBox(height: 19), _card()],
    ),
    (
      'more air inside than outside',
      LayoutFaultKind.outerLessThanInner,
      [_card(inset: 32)],
    ),
    (
      'a heading in the middle of two cards',
      LayoutFaultKind.unboundText,
      [
        _card(),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.only(left: 32),
          child: Text('Heading'),
        ),
        const SizedBox(height: 12),
        _card(),
      ],
    ),
    (
      'a name broken inside a word',
      LayoutFaultKind.brokenWord,
      [
        const Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(width: 60, child: Text('Konstantinopolsky')),
        ),
      ],
    ),
    (
      'an input outside its column',
      LayoutFaultKind.strayInput,
      [_input(200), _input(200), _input(32)],
    ),
    ('a low button', LayoutFaultKind.smallControl, [_button(30)]),
    (
      'a card number in one run',
      LayoutFaultKind.longNumber,
      [const Text('4111111111111111')],
    ),
  ]) {
    testWidgets('finds $name', (tester) async {
      expect(await _faults(tester, column), contains(kind));
    });
  }

  testWidgets('what is covered is not measured', (tester) async {
    await _faults(tester, [
      const Padding(padding: EdgeInsets.only(left: 20), child: Text('word')),
    ]);
    await tester.pumpWidget(
      const MaterialApp(
        home: Stack(
          children: [
            Positioned(left: 20, top: 50, child: Text('word')),
            Positioned.fill(child: ColoredBox(color: Colors.white)),
          ],
        ),
      ),
    );
    expect(findLayoutFaults(_rules), isEmpty);
  });

  testWidgets('a golden off the grid fails, one left out does not', (
    tester,
  ) async {
    await _faults(tester, [_card(), const SizedBox(height: 19), _card()]);
    final comparator = LayoutCheckingComparator(
      _Pictures(),
      _rules,
      measures: (golden) => golden.path != 'preview.png',
    );

    expect(
      () => comparator.compare(Uint8List(0), Uri.parse('page.png')),
      throwsA(isA<TestFailure>()),
    );
    expect(
      await comparator.compare(Uint8List(0), Uri.parse('preview.png')),
      isTrue,
    );
  });
}
