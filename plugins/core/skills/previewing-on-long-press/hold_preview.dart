// The preview of SKILL.md as one Flutter file without other packages, for an
// app on iOS and Android. Copy it, then give it the project's own colors, type,
// copy, and steps.
//
//   HoldPreview(
//     page: (context) => FooPage(id: foo.id),
//     actions: [PreviewAction(icon: Icons.add, label: 'Add', run: () => …)],
//     child: FooRow(foo),
//   )
//
// The page names its own back button (`leading: const BackButton()`): in the
// window there is no route yet that would give it one.
//
// Left out on purpose: mouse and keyboard (section 7), actions that scroll, the
// spinner in the row, hiding the page's own buttons, and the web (section 8).
// Checked with Flutter 3.47.
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

const _hold = Duration(milliseconds: 420);
const _shrinkAfter = Duration(milliseconds: 80);
const _readAfter = Duration(milliseconds: 150);
const _shrinkTime = Duration(milliseconds: 320);

const _open = SpringDescription(mass: 1, stiffness: 361, damping: 28);
const _grow = SpringDescription(mass: 1, stiffness: 361, damping: 38);
const _close = SpringDescription(mass: 1, stiffness: 484, damping: 44);
const _return = SpringDescription(mass: 1, stiffness: 300, damping: 20);
const _chase = SpringDescription(mass: 1, stiffness: 220, damping: 22);

const _scale = .9, _tallest = .56, _margin = 24.0, _gap = 24.0;
const _lowest = 160.0, _corners = 26.0, _closes = 64.0, _stays = 48.0;

final class PreviewAction {
  final IconData icon;
  final String label;
  final VoidCallback run;
  final bool isDanger;

  const PreviewAction({
    required this.icon,
    required this.label,
    required this.run,
    this.isDanger = false,
  });
}

/// A row: a tap opens its [page], a long press the preview of it.
class HoldPreview extends StatefulWidget {
  final WidgetBuilder page;
  final List<PreviewAction> actions;

  /// What the row lies on, and its corners.
  final Color color;
  final double corners;

  /// The bar of the page under the safe area, which the preview cuts off.
  final double cut;

  /// Where the last thing on the page ends, from its top; null when the page is
  /// longer than the window.
  final double? pageEnd;

  /// Begins what the page reads while the row is still held, and drops it when
  /// the finger leaves without opening anything.
  final VoidCallback? onReadAhead;
  final VoidCallback? onReadDropped;

  /// For a screen reader, in the language of the app.
  final ({String preview, String open, String close}) labels;
  final Widget child;

  const HoldPreview({
    super.key,
    required this.page,
    required this.actions,
    this.color = Colors.white,
    this.corners = 16,
    this.cut = 40,
    this.pageEnd,
    this.onReadAhead,
    this.onReadDropped,
    this.labels = (preview: 'Preview', open: 'Open', close: 'Close'),
    required this.child,
  });

  @override
  State<HoldPreview> createState() => _HoldPreviewState();
}

class _HoldPreviewState extends State<HoldPreview>
    with SingleTickerProviderStateMixin {
  final _face = GlobalKey();
  late final _landing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  bool _isShrunk = false;
  bool _isLifted = false;
  bool _isOpen = false;
  bool _hasRead = false;

  @override
  void dispose() {
    _landing.dispose();
    super.dispose();
  }

  void _read() {
    _hasRead = true;
    widget.onReadAhead?.call();
  }

  void _onLeft({required bool isTaken}) {
    if (_hasRead && !isTaken) widget.onReadDropped?.call();
    _hasRead = false;
    if (mounted && _isShrunk) setState(() => _isShrunk = false);
  }

  void _tap() =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: widget.page));

  void _openPreview([PointerDownEvent? finger]) {
    final box = _face.currentContext?.findRenderObject();
    if (_isOpen || box is! RenderRepaintBoundary) return;
    _isOpen = true;
    if (finger != null) _Haptics.opened();
    late final OverlayEntry entry;
    final stage = _Stage(
      row: widget,
      // Drawn once, not in every frame of the way.
      picture: box.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      ),
      pictureSize: box.size,
      place: _place,
      finger: finger,
      navigator: Navigator.of(context),
      // Back closes the preview and not the page under it, and the swipe from
      // the left edge is off meanwhile. An entry of the overlay and no route:
      // a push takes the finger away that still holds the row.
      history: (entry) => ModalRoute.of(context)?.addLocalHistoryEntry(entry),
      onLifted: () => setState(() => _isLifted = true),
      onGone: ({required hasLanded}) {
        entry.remove();
        entry.dispose();
        _isOpen = false;
        if (!mounted) return;
        setState(() => _isLifted = false);
        if (hasLanded) _landing.forward(from: 0);
      },
    );
    final themes = InheritedTheme.capture(from: context, to: null);
    entry = OverlayEntry(builder: (context) => themes.wrap(stage));
    Overlay.of(context, rootOverlay: true).insert(entry);
  }

  /// The row as it is seen now; null once it is gone or out of sight.
  Rect? _place() {
    final box = _face.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return null;
    final rect = MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
    final screen = Offset.zero & MediaQuery.sizeOf(_face.currentContext!);
    return screen.overlaps(rect) ? rect : null;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    customSemanticsActions: {
      CustomSemanticsAction(label: widget.labels.preview): _openPreview,
    },
    child: RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        TapGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              TapGestureRecognizer.new,
              (tap) => tap.onTap = _tap,
            ),
        _HoldRecognizer: GestureRecognizerFactoryWithHandlers<_HoldRecognizer>(
          _HoldRecognizer.new,
          (hold) => hold
            ..onShrink = (() => setState(() => _isShrunk = true))
            ..onRead = _read
            ..onLeft = _onLeft
            ..onHeld = _openPreview,
        ),
      },
      child: AnimatedBuilder(
        animation: _landing,
        builder: (context, child) => Transform.scale(
          scale: 1 - .01 * sin(pi * _landing.value),
          child: child,
        ),
        child: AnimatedScale(
          scale: _isShrunk && !MediaQuery.disableAnimationsOf(context)
              ? .965
              : 1,
          duration: _shrinkTime,
          curve: Curves.easeOut,
          child: Opacity(
            opacity: _isLifted ? 0 : 1,
            child: RepaintBoundary(key: _face, child: widget.child),
          ),
        ),
      ),
    ),
  );
}

/// A finger that stands still on a row. Until [_hold] is over the touch may
/// become a tap or a scroll, after it neither.
class _HoldRecognizer extends PrimaryPointerGestureRecognizer {
  /// The one row that is held: a second finger holds nothing.
  static _HoldRecognizer? _active;

  late VoidCallback onShrink;
  late VoidCallback onRead;
  late void Function({required bool isTaken}) onLeft;
  late ValueChanged<PointerDownEvent> onHeld;

  _HoldRecognizer()
    : super(
        deadline: _hold,
        preAcceptSlopTolerance: 8,
        postAcceptSlopTolerance: null,
      );

  var _touch = 0;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      _active == null && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _active = this;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onAnyPointer);
    final touch = ++_touch;
    void after(Duration time, VoidCallback run) => Future.delayed(time, () {
      if (_active == this && touch == _touch) run();
    });
    after(_shrinkAfter, onShrink);
    after(_readAfter, onRead);
  }

  void _onAnyPointer(PointerEvent event) {
    if (event is! PointerDownEvent || event.pointer == primaryPointer) return;
    resolve(GestureDisposition.rejected);
    _leave();
  }

  void _leave({bool isTaken = false}) {
    if (_active != this) return;
    _active = null;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onAnyPointer);
    onLeft(isTaken: isTaken);
  }

  @override
  void didExceedDeadlineWithEvent(PointerDownEvent event) {
    resolve(GestureDisposition.accepted);
    onHeld(event);
    _leave(isTaken: true);
  }

  @override
  void handlePrimaryPointer(PointerEvent event) {
    // Lifted in time it is a tap: what was read goes on to the page.
    if (event is PointerUpEvent) _leave(isTaken: true);
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      resolve(GestureDisposition.rejected);
    }
  }

  @override
  void rejectGesture(int pointer) {
    super.rejectGesture(pointer);
    _leave();
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    super.didStopTrackingLastPointer(pointer);
    _leave();
  }

  @override
  void dispose() {
    if (_active == this) {
      _active = null;
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_onAnyPointer);
    }
    super.dispose();
  }

  @override
  String get debugDescription => 'hold';
}

enum _Phase { preview, growing, closing, gone }

class _Stage extends StatefulWidget {
  final HoldPreview row;
  final ui.Image picture;
  final Size pictureSize;
  final ValueGetter<Rect?> place;
  final PointerDownEvent? finger;
  final NavigatorState navigator;
  final ValueChanged<LocalHistoryEntry> history;
  final VoidCallback onLifted;
  final void Function({required bool hasLanded}) onGone;

  const _Stage({
    required this.row,
    required this.picture,
    required this.pictureSize,
    required this.place,
    required this.finger,
    required this.navigator,
    required this.history,
    required this.onLifted,
    required this.onGone,
  });

  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> with SingleTickerProviderStateMixin {
  final _menuKey = GlobalKey();
  late final _rows = [for (final _ in widget.row.actions) GlobalKey()];
  late final _ticker = createTicker(_onTick);
  Duration _last = Duration.zero;

  /// The page is built once: the same one stands in the route it grows into.
  final _pageKey = GlobalKey();
  late final Widget _page = KeyedSubtree(
    key: _pageKey,
    child: RepaintBoundary(child: _Page(widget.row.page)),
  );

  late final _entry = LocalHistoryEntry(onRemove: _onBack);
  bool _isInHistory = true;

  var _phase = _Phase.preview;

  /// 0 the row, 1 the window, 2 the whole page.
  final _way = _Spring();
  final _card = (_Spring(), _Spring());
  final _tail = (_Spring(), _Spring());
  double _menu = 0, _gone = 0, _seen = 0, _closedAt = 1;

  /// Null until the actions are measured: then the window has its one place.
  Rect? _at;
  late Rect _start;
  bool _goesOn = true;

  /// Where a new touch has pulled, in its own way and not the window's.
  Offset? _pull;
  bool _wouldClose = false;

  /// The finger that opened it: it only chooses.
  late bool _isHeld = widget.finger != null;
  bool _hasMoved = false;
  int? _chosen;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    if (widget.finger case final finger?) {
      GestureBinding.instance.pointerRouter.addRoute(finger.pointer, _onFinger);
    }
    widget.history(_entry);
    SchedulerBinding.instance.addPostFrameCallback((_) => _begin());
  }

  @override
  void dispose() {
    _letFingerGo();
    _ticker.dispose();
    widget.picture.dispose();
    super.dispose();
  }

  void _begin() {
    if (!mounted) return;
    final screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.viewPaddingOf(context);
    final start = widget.place();
    if (start == null) return _leaveHistory(() => _end(hasLanded: false));
    final first = safe.top + _margin;
    final menu = _menuKey.currentContext!.size!.height;
    final free = screen.height - first - safe.bottom - _margin - _gap - menu;
    final end = widget.row.pageEnd;
    final whole = end == null ? double.infinity : (end - _cut) * _scale + 16;
    final height = max(
      _lowest,
      [whole, screen.height * _tallest, free].reduce(min),
    );
    setState(() {
      _start = start;
      _goesOn = whole > height + .5;
      _at = Rect.fromLTWH(
        screen.width * (1 - _scale) / 2,
        (start.top - 24).clamp(first, max(first, first + free - height)),
        screen.width * _scale,
        height,
      );
    });
    widget.onLifted();
    _run();
  }

  double get _cut => widget.row.cut + MediaQuery.viewPaddingOf(context).top;

  void _run() {
    if (_ticker.isActive || !mounted) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    // A long frame is no leap.
    final time = min((elapsed - _last).inMicroseconds / 1e6, .1);
    _last = elapsed;
    if (_phase == _Phase.gone) {
      _gone += time / .14;
      return _gone >= 1 ? _end(hasLanded: false) : setState(() {});
    }
    final isLeaving = _phase == _Phase.closing;
    final to = switch (_phase) {
      _Phase.closing => 0.0,
      _Phase.growing => 2.0,
      _ => 1.0,
    };
    if (_still) {
      _seen = (_seen + (isLeaving ? -time : time) / .15).clamp(0, 1);
      _way.x = max(to, 1);
    } else {
      _way.step(
        switch (_phase) {
          _Phase.closing => _close,
          _Phase.growing => _grow,
          _ => _open,
        },
        to,
        time,
      );
    }

    for (final (card, tail) in [(_card.$1, _tail.$1), (_card.$2, _tail.$2)]) {
      if (_pull == null) card.step(_return, 0, time, still: _still);
      tail.step(_chase, card.x * .8, time, still: _still);
    }
    _tail.$2.x = max(_tail.$2.x, _card.$2.x - 12);

    // In their own place from the first frame, and only once the window is in
    // its: they would ride on its edge.
    final stands = _menu > 0 || (1 - _way.x) * _at!.height < 4;
    final wanted = _phase == _Phase.preview && !_wouldClose && stands;
    _menu = (_menu + (wanted ? time / .22 : -time / .14)).clamp(0, 1);

    if (isLeaving && (_still ? _seen <= 0 : _way.x <= .002)) {
      return _end(hasLanded: !_still);
    }
    if (_phase == _Phase.growing && _way.x > 1.985) return _becomePage();
    final isAtRest =
        (to - _way.x).abs() < .001 &&
        _way.v.abs() < .01 &&
        (!_still || _seen == 1) &&
        _menu == (wanted ? 1 : 0) &&
        (_pull != null || _card.$1.restsAt(0) && _card.$2.restsAt(0)) &&
        _tail.$1.restsAt(_card.$1.x * .8) &&
        _tail.$2.restsAt(_card.$2.x * .8);
    if (isAtRest) _ticker.stop();
    setState(() {});
  }

  // --- The ways out ---------------------------------------------------------

  /// Back, or [_leaveHistory].
  void _onBack() {
    if (!_isInHistory) return;
    _isInHistory = false;
    _goBack();
  }

  void _leaveHistory(VoidCallback then) {
    if (_isInHistory) {
      _isInHistory = false;
      _entry.remove();
    }
    then();
  }

  void _closeIt() => _leaveHistory(_goBack);

  void _goBack() {
    if (_phase == _Phase.closing || _phase == _Phase.gone) return;
    _letFingerGo();
    _chosen = null;
    _pull = null;
    _closedAt = _way.x.clamp(.01, 1);
    _phase = widget.place() == null ? _Phase.gone : _Phase.closing;
    _run();
  }

  void _act(int index) {
    if (_phase != _Phase.preview) return;
    _letFingerGo();
    _Haptics.ticked();
    _leaveHistory(() {
      _phase = _Phase.gone;
      _run();
      widget.row.actions[index].run();
    });
  }

  void _growIt() {
    if (_phase != _Phase.preview || _at == null) return;
    _leaveHistory(() => _phase = _Phase.growing);
    _run();
  }

  /// The page that has grown goes on as an ordinary one, with the platform's
  /// own way back.
  void _becomePage() {
    _ticker.stop();
    widget.navigator.push(_GrownRoute<void>(builder: (_) => _page));
    _end(hasLanded: false);
  }

  void _end({required bool hasLanded}) {
    _ticker.stop();
    _letFingerGo();
    widget.onGone(hasLanded: hasLanded);
  }

  // --- The finger that opened it --------------------------------------------

  void _onFinger(PointerEvent event) {
    switch (event) {
      case PointerMoveEvent():
        _hasMoved |= (event.position - widget.finger!.position).distance > 10;
        final next = _hasMoved ? _actionAt(event.position) : null;
        if (next == _chosen) return;
        setState(() => _chosen = next);
        if (next != null) _Haptics.ticked();
      case PointerUpEvent():
        final chosen = _chosen;
        _letFingerGo();
        // Only what was seen marked.
        if (chosen != null && _actionAt(event.position) == chosen) _act(chosen);
      case PointerCancelEvent():
        _letFingerGo();
        setState(() => _chosen = null);
      default:
    }
  }

  void _letFingerGo() {
    if (!_isHeld) return;
    _isHeld = false;
    GestureBinding.instance.pointerRouter.removeRoute(
      widget.finger!.pointer,
      _onFinger,
    );
  }

  int? _actionAt(Offset at) {
    if (_phase != _Phase.preview || !_isMenuSeen) return null;
    for (final (index, key) in _rows.indexed) {
      final box = key.currentContext?.findRenderObject();
      if (box is RenderBox && box.size.contains(box.globalToLocal(at))) {
        return index;
      }
    }
    return null;
  }

  bool get _isMenuSeen => _menu > .3;

  // --- A new touch ----------------------------------------------------------

  void _onPullStart(DragStartDetails _) {
    // Caught on its way back it goes on from there.
    _pull = Offset(
      _Give.side.wayOf(_card.$1.x),
      _Give.of(_card.$2.x).wayOf(_card.$2.x),
    );
  }

  void _onPull(DragUpdateDetails move) {
    if (_pull == null || _phase != _Phase.preview) return;
    final pull = _pull = _pull! + move.delta;
    _card.$1.x = _Give.side.at(pull.dx);
    _card.$2.x = _Give.of(pull.dy).at(pull.dy);
    final closes = _card.$2.x >= (_wouldClose ? _stays : _closes);
    if (closes != _wouldClose) _Haptics.ticked();
    _wouldClose = closes;
    _run();
    setState(() {});
  }

  void _onLetGo(Offset? speed) {
    final pull = _pull;
    _pull = null;
    if (pull == null || _phase != _Phase.preview) return;
    if (speed != null) {
      final isThrown =
          speed.dy > 450 && pull.dy > 40 && speed.dy > speed.dx.abs();
      if (speed.dy >= -100 && (_wouldClose || isThrown)) return _closeIt();
      final own = Offset(
        speed.dx * _Give.side.slopeAt(pull.dx),
        speed.dy * _Give.of(pull.dy).slopeAt(pull.dy),
      );
      final part = min(1, 1200 / max(own.distance, 1));
      _card.$1.v = own.dx * part;
      _card.$2.v = own.dy * part;
    }
    _wouldClose = false;
    _run();
  }

  // --- What is seen ---------------------------------------------------------

  /// The window, its corners, and the part of its way to the whole page.
  (RRect, double scale, double cut) _window(Size screen) {
    final at = _at!;
    final grow = clampDouble(_way.x - 1, 0, 1);
    if (_phase == _Phase.growing && _way.x > 1) {
      final rect = Rect.lerp(_pulled(at, 1), Offset.zero & screen, grow)!;
      final corners = grow < .3
          ? ui.lerpDouble(_corners, 44, grow / .3)!
          : 44 * clampDouble((1 - grow) / .08, 0, 1);
      return (
        RRect.fromRectAndRadius(rect, Radius.circular(corners)),
        ui.lerpDouble(_scale, 1, grow)!,
        _cut * (1 - grow),
      );
    }
    if (_still) {
      return (_round(_pulled(at, 1), 1), _scale, _cut);
    }
    final way = clampDouble(_way.x, 0, 1);
    final row = _phase == _Phase.closing ? widget.place() ?? _start : _start;
    // Going back it folds to the height of the row before it arrives.
    final high = _phase == _Phase.closing
        ? pow(max(0, (way - .3) / .7), 1.5).toDouble()
        : way;
    final rect = Rect.fromLTWH(
      ui.lerpDouble(row.left, at.left, way)!,
      // 3% too far, in its place only.
      ui.lerpDouble(row.top, at.top, _way.x)!,
      ui.lerpDouble(row.width, at.width, way)!,
      ui.lerpDouble(row.height, at.height, high)!,
    );
    final from = max(_scale, row.width / screen.width);
    return (
      _round(_pulled(rect, way), way),
      ui.lerpDouble(from, _scale, way)!,
      _cut,
    );
  }

  Rect _pulled(Rect rect, double way) {
    final small = _still
        ? 1.0
        : 1 - .03 * clampDouble(_card.$2.x / _closes, 0, 1);
    return Rect.fromCenter(
      center: rect.center + Offset(_card.$1.x, _card.$2.x) * way,
      width: rect.width * small,
      height: rect.height * small,
    );
  }

  RRect _round(Rect rect, double way) => RRect.fromRectAndRadius(
    rect,
    Radius.circular(ui.lerpDouble(widget.row.corners, _corners, way)!),
  );

  /// How much of the row's words and of its color is over the page: the two
  /// texts are never seen together.
  (double words, double ground) get _rowOver {
    final way = _way.x;
    if (_still || _phase == _Phase.growing) return (0, 0);
    if (_phase == _Phase.closing) {
      final back = way / _closedAt;
      return (
        clampDouble((.52 - back) / .22, 0, 1),
        clampDouble((.64 - back) / .14, 0, 1),
      );
    }
    return (
      clampDouble((.2475 - way) / .124, 0, 1),
      clampDouble((.45 - way) / .2025, 0, 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isReady = _at != null;
    final dim = (_still ? _seen : clampDouble(_way.x * 2, 0, 1)) * (1 - _gone);
    final seen = (_still ? _seen : 1.0) * (1 - clampDouble(_gone, 0, 1));
    final menu = _Menu(
      key: _menuKey,
      actions: widget.row.actions,
      keys: _rows,
      chosen: _chosen,
      onAction: (index) {
        if (!_isHeld && _isMenuSeen) _act(index);
      },
    );
    final menuWidth = min(
      screen.width * _scale,
      264 *
          clampDouble(MediaQuery.textScalerOf(context).scale(16) / 16, 1, 1.5),
    );
    final at = _at ?? Rect.zero;
    return BlockSemantics(
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                button: true,
                label: widget.row.labels.close,
                onTap: _closeIt,
                sortKey: const OrdinalSortKey(2),
                child: ColoredBox(
                  color: Colors.black.withValues(
                    alpha: dim * (isDark ? .65 : .5),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                gestures: {
                  TapGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        TapGestureRecognizer
                      >(
                        TapGestureRecognizer.new,
                        (tap) => tap.onTapUp = (up) {
                          if (_isHeld || !isReady) return;
                          final (window, _, _) = _window(screen);
                          window.contains(up.globalPosition)
                              ? _growIt()
                              : _closeIt();
                        },
                      ),
                  _PullRecognizer:
                      GestureRecognizerFactoryWithHandlers<_PullRecognizer>(
                        _PullRecognizer.new,
                        (pull) => pull
                          ..mayStart = (() =>
                              !_isHeld && _phase == _Phase.preview)
                          ..onStart = _onPullStart
                          ..onUpdate = _onPull
                          ..onLetGo = _onLetGo,
                      ),
                },
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  // Laid out and not seen until it knows its place.
                  opacity: isReady ? seen : 0,
                  child: isReady ? _buildWindow(screen) : _page,
                ),
              ),
            ),
            if (isReady)
              Positioned.fromRect(
                rect: at,
                child: IgnorePointer(
                  child: Semantics(
                    button: true,
                    label: widget.row.labels.open,
                    onTap: _growIt,
                    sortKey: const OrdinalSortKey(0),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            Positioned(
              left: at.left + _tail.$1.x,
              top: at.bottom + _gap + _tail.$2.x,
              width: menuWidth,
              child: Semantics(
                sortKey: const OrdinalSortKey(1),
                child: IgnorePointer(
                  ignoring: !_isMenuSeen,
                  child: Opacity(
                    opacity:
                        clampDouble((_menu - .3) / .3, 0, 1) *
                        (1 - clampDouble(_gone, 0, 1)),
                    alwaysIncludeSemantics: true,
                    child: Transform.scale(
                      alignment: Alignment.topLeft,
                      scale: _still
                          ? 1
                          : .92 + .08 * Curves.easeOut.transform(_menu),
                      child: menu,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The page is laid out at its full size; only the window over it moves.
  Widget _buildWindow(Size screen) {
    final (window, scale, cut) = _window(screen);
    final (words, ground) = _rowOver;
    final color = Theme.of(context).scaffoldBackgroundColor;
    final grow = clampDouble(_way.x - 1, 0, 1);
    final fade = _goesOn
        ? clampDouble(min((_way.x - .5) * 2, 1 - grow / .3), 0, 1)
        : 0.0;
    final rect = window.outerRect;
    return ClipRRect(
      clipper: _WindowClip(window),
      child: Stack(
        children: [
          Positioned.fill(
            child: Transform(
              // Its picture is resized, not its letters drawn anew.
              filterQuality: _phase == _Phase.growing
                  ? FilterQuality.low
                  : null,
              transform: Matrix4.identity()
                ..translateByDouble(
                  rect.center.dx - screen.width / 2 * scale,
                  rect.top - cut * scale,
                  0,
                  1,
                )
                ..scaleByDouble(scale, scale, 1, 1),
              child: ExcludeFocus(child: ExcludeSemantics(child: _page)),
            ),
          ),
          if (fade > 0)
            Positioned(
              left: rect.left,
              top: rect.bottom - 56,
              width: rect.width,
              height: 56,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      color.withValues(alpha: 0),
                      color.withValues(alpha: fade),
                    ],
                  ),
                ),
              ),
            ),
          if (Theme.of(context).brightness == Brightness.dark && grow < 1)
            Positioned.fromRect(
              rect: rect,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: .18 * clampDouble(_way.x, 0, 1) * (1 - grow),
                    ),
                  ),
                  borderRadius: BorderRadius.all(window.tlRadius),
                ),
              ),
            ),
          if (ground > 0)
            Positioned.fill(
              child: ColoredBox(
                color: widget.row.color.withValues(alpha: ground),
              ),
            ),
          if (words > 0)
            Positioned(
              left: rect.left,
              top: rect.top,
              width: rect.width,
              height:
                  rect.width *
                  widget.pictureSize.height /
                  widget.pictureSize.width,
              child: RawImage(
                image: widget.picture,
                fit: BoxFit.fill,
                opacity: AlwaysStoppedAnimation(words),
              ),
            ),
        ],
      ),
    );
  }
}

/// The page with a main scroll of its own, which it keeps from the window to the
/// route: with one of the route its list would be built anew there.
class _Page extends StatefulWidget {
  final WidgetBuilder builder;

  const _Page(this.builder);

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PrimaryScrollController(
    controller: _scroll,
    child: Builder(builder: widget.builder),
  );
}

class _WindowClip extends CustomClipper<RRect> {
  final RRect window;

  const _WindowClip(this.window);

  @override
  RRect getClip(Size size) => window;

  @override
  bool shouldReclip(_WindowClip oldClipper) => window != oldClipper.window;
}

class _Menu extends StatelessWidget {
  final List<PreviewAction> actions;
  final List<GlobalKey> keys;
  final int? chosen;
  final ValueChanged<int> onAction;

  const _Menu({
    super.key,
    required this.actions,
    required this.keys,
    required this.chosen,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      // In the dark lighter than the page, or it is lost on the dim.
      color: colors.brightness == Brightness.dark
          ? colors.surfaceContainerHigh
          : colors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, action) in actions.indexed) ...[
            if (action.isDanger && index > 0) const Divider(height: 1),
            InkWell(
              key: keys[index],
              onTap: () => onAction(index),
              child: ColoredBox(
                color: colors.onSurface.withValues(
                  alpha: index == chosen ? .08 : 0,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Row(
                      spacing: 12,
                      children: [
                        Icon(
                          action.icon,
                          color: action.isDanger ? colors.error : null,
                        ),
                        Expanded(
                          child: Text(
                            action.label,
                            style: TextStyle(
                              fontSize: 16,
                              color: action.isDanger ? colors.error : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Comes without a motion, for the preview has made it, and leaves as any page.
class _GrownRoute<T> extends MaterialPageRoute<T> {
  _GrownRoute({required super.builder});

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 300);
}

/// Hears one finger that pulls the window; one that is taken away lets go with
/// no speed and closes nothing.
class _PullRecognizer extends PanGestureRecognizer {
  late ValueGetter<bool> mayStart;

  /// Null: the touch was taken away.
  late ValueChanged<Offset?> onLetGo;
  bool _isTracking = false;
  bool _isCancelled = false;

  _PullRecognizer() {
    // Twice this is the slop of a pan: 8 px.
    gestureSettings = const DeviceGestureSettings(touchSlop: 4);
    onEnd = (end) =>
        onLetGo(_isCancelled ? null : end.velocity.pixelsPerSecond);
  }

  @override
  bool isPointerAllowed(PointerEvent event) =>
      !_isTracking && super.isPointerAllowed(event) && mayStart();

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _isTracking = true;
    _isCancelled = false;
    super.addAllowedPointer(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerCancelEvent) _isCancelled = true;
    super.handleEvent(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _isTracking = false;
    super.didStopTrackingLastPointer(pointer);
  }
}

/// How far the window goes for a way of the finger.
enum _Give {
  down(.8, 240),
  up(.55, 72),
  side(.55, 32);

  final double first;
  final double limit;

  const _Give(this.first, this.limit);

  static _Give of(double vertical) => vertical > 0 ? down : up;

  double at(double way) =>
      way.sign * limit * (1 - 1 / (1 + first * way.abs() / limit));

  double slopeAt(double way) => first / pow(1 + first * way.abs() / limit, 2);

  double wayOf(double at) {
    final part = min(at.abs() / limit, .95);
    return at.sign * limit / first * (1 / (1 - part) - 1);
  }
}

class _Spring {
  double x = 0;
  double v = 0;

  bool restsAt(double to) => (x - to).abs() < .1 && v.abs() < 1;

  void step(
    SpringDescription spring,
    double to,
    double time, {
    bool still = false,
  }) {
    if (still) {
      x = to;
      v = 0;
      return;
    }
    final way = SpringSimulation(spring, x, to, v);
    x = way.x(time);
    v = way.dx(time);
  }
}

abstract final class _Haptics {
  /// Android's own feedback of a long press; on iOS the same call is a long
  /// buzz.
  static void opened() => defaultTargetPlatform == TargetPlatform.android
      ? HapticFeedback.vibrate()
      : HapticFeedback.mediumImpact();

  static void ticked() => HapticFeedback.selectionClick();
}
