import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:video_player_app/accessibility/live_caption/live_caption_overlay.dart';
import 'package:video_player_app/core/developer_log.dart';
import 'package:video_player_app/playback/engine.dart';

import 'package:video_player_app/native/android_bridge.dart';
import 'package:video_player_app/mini/mini_chrome.dart';
import 'package:video_player_app/mini/mini_geom.dart';
import 'package:video_player_app/mini/mini_motion.dart';
import 'package:video_player_app/player/player_picture.dart';
import 'package:video_player_app/playback/session.dart';
import 'package:video_player_app/settings/settings.dart';

class MiniPlayerOverlay extends StatefulWidget {
  const MiniPlayerOverlay({
    super.key,
    required this.pad,
    required this.bottomInset,
    required this.onExpand,
    required this.onClose,
    required this.onPrev,
    required this.onNext,
  });

  final EdgeInsets pad;

  final double bottomInset;
  final VoidCallback onExpand;
  final Future<void> Function() onClose;
  final Future<void> Function() onPrev;
  final Future<void> Function() onNext;

  @override
  State<MiniPlayerOverlay> createState() => _MiniPlayerOverlayState();
}

class _MiniPlayerOverlayState extends State<MiniPlayerOverlay>
    with TickerProviderStateMixin {
  Object? _capFor;
  EnginePositionListenable? _capPos;

  final GlobalKey _cardKey = GlobalKey();

  // One physics engine drives position, size and scale together.
  late final Ticker _ticker;
  final MiniSpring _sx = MiniSpring(0);
  final MiniSpring _sy = MiniSpring(0);
  final MiniSpring _sw = MiniSpring(MiniGeom.defW);
  final MiniSpring _sl =
      MiniSpring(1.0, restDistance: 0.0006, restVelocity: 0.02);
  bool _flying = false;
  bool _tickPrimed = false;
  Duration _lastTick = Duration.zero;
  bool Function()? _exitWhen;
  VoidCallback? _onFlightDone;
  VelocityTracker _vel = VelocityTracker.withKind(PointerDeviceKind.touch);
  VelocityTracker _wVel = VelocityTracker.withKind(PointerDeviceKind.touch);
  Duration _lastMoveStamp = Duration.zero;

  double _w = MiniGeom.defW;
  Offset? _pos;
  var _parked = false;
  int _parkSide = 0;
  bool _dismissed = false;
  bool _wasPlayingBeforePark = false;
  bool _moved = false;
  bool _gestureActive = false;
  bool _multi = false;

  final Map<int, Offset> _fingers = <int, Offset>{};
  final ValueNotifier<bool> _capture = ValueNotifier<bool>(false);
  bool _controlTouched = false;
  bool _downOnControl = false;
  bool _dragArmed = true;
  Offset _gStartFocal = Offset.zero;
  double _baseSpan = 0;
  double _slop = kTouchSlop;

  bool _arrowDragging = false;
  int _dragSide = 0;

  Size? _lastScreen;

  double _startW = MiniGeom.defW;
  // Finger-space values behind the rubber-banded width and top edge.
  double _startRawW = MiniGeom.defW;
  double _startRubberY = 0;
  Offset _startPos = Offset.zero;
  Offset _parentOrigin = Offset.zero;
  Offset _anchorInWidget = Offset.zero;

  PlaybackEngine? _ctrl;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onFrame);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onGlobalPointer);
    _bind();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bind();
  }

  void _syncArea(Size area) {
    if (_lastScreen == null) {
      _lastScreen = area;
      _w = MiniPhysics.defaultW(area);
      MiniMemory.w = _w;
    } else if (_lastScreen != area) {
      final old = _lastScreen!;
      _lastScreen = area;
      _repositionForScreenChange(old, area);
    }
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onGlobalPointer);
    _capture.dispose();
    _ticker.dispose();
    try {
      _ctrl?.removeListener(_onTick);
    } catch (_) {}
    super.dispose();
  }

  void _bind() {
    final next = PlaybackSession.controller;
    if (identical(next, _ctrl)) return;
    try {
      _ctrl?.removeListener(_onTick);
    } catch (_) {}
    _ctrl = next;
    _ctrl?.addListener(_onTick);
  }

  void _onTick() {
    if (!mounted) return;
    if (_gestureActive || _arrowDragging || _flying) return;
    final hi = MiniPhysics.maxWFor(_screen, _video);
    if (_w > hi + 2) {
      setState(() {
        _w = hi;
        MiniMemory.w = _w;
      });
      return;
    }
    setState(() {});
  }

  Size get _screen => _lastScreen ?? MediaQuery.sizeOf(context);

  Rect get _safe => MiniPhysics.safeZone(
        _screen,
        topInset: widget.pad.top,
        bottomInset: widget.bottomInset,
      );

  Size get _video => MiniPhysics.videoSize();

  double get _h => MiniPhysics.boxFor(_w, _video).height;

  Offset get _rawPos =>
      _pos ?? MiniPhysics.defaultPos(_screen, _w, _h, _safe);

  bool get _pinching => _multi && _gestureActive;

  double _overhang(Offset pos) {
    if (_parked || _pinching || _flying) return 0;
    final screenW = _screen.width;
    if (pos.dx < 0) return -pos.dx;
    if (pos.dx + _w > screenW) return pos.dx + _w - screenW;
    return 0;
  }

  int _sideFor(Offset pos) {
    if (_parked && _parkSide != 0) return _parkSide;
    if (_parked) {
      final screenW = _screen.width;
      if (pos.dx + _w / 2 < screenW / 2) return -1;
      return 1;
    }
    if (_pinching || _flying) return 0;
    final screenW = _screen.width;
    if (pos.dx < 0) return -1;
    if (pos.dx + _w > screenW) return 1;
    return 0;
  }

  double _arrowWidthFor(Offset pos) {
    if (_parked) return MiniGeom.arrowMaxW;
    if (_overhang(pos) <= 0) return 0;
    final o = _overhang(pos);
    final full = MiniGeom.parkT * _w;
    return (MiniGeom.arrowMaxW * (o / full))
        .clamp(0.0, MiniGeom.arrowMaxW)
        .toDouble();
  }

  void _repositionForScreenChange(Size oldSize, Size newSize) {
    if (_dismissed) return;

    _cancelFlight();

    final safe = MiniPhysics.safeZone(
      newSize,
      topInset: widget.pad.top,
      bottomInset: widget.bottomInset,
    );
    final video = MiniPhysics.videoSize();
    final newW = MiniPhysics.clampW(_w, newSize, video);
    final newH = MiniPhysics.boxFor(newW, video).height;

    if (_pos == null) {
      _w = newW;
      _pos = MiniPhysics.defaultPos(newSize, newW, newH, safe);
      return;
    }

    final current = _pos!;

    if (_parked) {
      final side = _parkSide != 0
          ? _parkSide
          : (current.dx + newW / 2 < newSize.width / 2 ? -1 : 1);
      final targetX = side < 0 ? -newW : newSize.width;
      final maxY = math.max(safe.top, safe.bottom - newH);
      final targetY = current.dy.clamp(safe.top, maxY).toDouble();
      _w = newW;
      _parked = true;
      _parkSide = side;
      _pos = Offset(targetX, targetY);
      return;
    }

    final maxX = math.max(safe.left, safe.right - newW);
    final maxY = math.max(safe.top, safe.bottom - newH);
    final x = current.dx.clamp(safe.left, maxX).toDouble();
    final y = current.dy.clamp(safe.top, maxY).toDouble();

    _w = newW;
    _pos = Offset(x, y);
  }

  void _pauseForPark() {
    final c = PlaybackSession.controller;
    if (c == null) return;
    try {
      if (c.value.isPlaying) {
        _wasPlayingBeforePark = true;
        unawaited(c.pause());
      }
    } catch (_) {}
  }

  void _resumeIfNeeded() {
    if (!_wasPlayingBeforePark) return;
    _wasPlayingBeforePark = false;
    final c = PlaybackSession.controller;
    if (c == null) return;
    unawaited(() async {
      try {
        await AndroidBridge.requestAudioFocus();
        await c.play();
      } catch (_) {}
      if (mounted) setState(() {});
    }());
  }

  Future<void> _togglePlay() async {
    if (_dismissed) return;
    final c = PlaybackSession.controller;
    if (c == null) return;
    try {
      if (c.value.isPlaying) {
        _wasPlayingBeforePark = false;
        await c.pause();
      } else {
        await AndroidBridge.requestAudioFocus();
        await c.play();
      }
      if (appSettings.backgroundPlay) {
        await PlaybackSession.syncNotification();
      } else {
        await AndroidBridge.stopBackground();
      }
    } catch (_) {}
    if (mounted) setState(() {});
  }

  void _markControlDown() => _controlTouched = true;

  Offset get _focal {
    var sum = Offset.zero;
    for (final p in _fingers.values) {
      sum += p;
    }
    return sum / _fingers.length.toDouble();
  }

  double get _span {
    if (_fingers.length < 2) return 0;
    final f = _focal;
    var total = 0.0;
    for (final p in _fingers.values) {
      total += (p - f).distance;
    }
    return total / _fingers.length;
  }

  void _rebase() {
    final box = _cardKey.currentContext?.findRenderObject() as RenderBox?;
    final cardGlobal = box?.localToGlobal(Offset.zero) ?? Offset.zero;
    _startW = _w;
    _startPos = _rawPos;
    // A new finger can land while the card is stretched past a limit. Undo
    // the rubber band here so the next move does not apply it a second time.
    _startRawW = _hardW(_w);
    final top = _safe.top;
    _startRubberY = _multi && _startPos.dy < top
        ? (_startPos.dy - top) / MiniGeom.rubber - (_startPos.dy - top)
        : 0;
    _parentOrigin = cardGlobal - _startPos;
    _anchorInWidget = _focal - _parentOrigin - _startPos;
    _baseSpan = math.max(_span, _slop);
  }

  void _onFingerDown(PointerDownEvent e, {required bool onCard}) {
    final control = _controlTouched;
    _controlTouched = false;
    if (_dismissed) return;
    _fingers[e.pointer] = e.position;
    if (_fingers.length == 1) {
      _cancelFlight();
      _vel = VelocityTracker.withKind(PointerDeviceKind.touch);
      _vel.addPosition(e.timeStamp, e.position);
      _lastMoveStamp = e.timeStamp;
      _gestureActive = true;
      _moved = false;
      _gStartFocal = e.position;
      _multi = false;
      _downOnControl = onCard && control;
      _dragArmed = !_downOnControl;
      _capture.value = true;
      final wasParked = _parked;
      if (wasParked || _parkSide != 0) {
        setState(() {
          _parked = false;
          _parkSide = 0;
        });
        if (wasParked) _resumeIfNeeded();
      }
    } else {
      _moved = true;
      _multi = true;
      _dragArmed = true;
      _wVel = VelocityTracker.withKind(PointerDeviceKind.touch);
      _wVel.addPosition(e.timeStamp, Offset(_w, 0));
      DeveloperLog.append('mini: finger ${_fingers.length} down${onCard ? '' : ' outside the card'}');
    }
    _rebase();
  }

  void _onFingerMove(PointerMoveEvent e) {
    if (!_gestureActive || _dismissed || !_fingers.containsKey(e.pointer)) return;
    _fingers[e.pointer] = e.position;
    final focal = _focal;
    _lastMoveStamp = e.timeStamp;
    if (!_multi) _vel.addPosition(e.timeStamp, focal);
    if (!_dragArmed) {
      if ((focal - _gStartFocal).distance <= _slop) return;
      _dragArmed = true;
      _rebase();
    }
    if ((focal - _gStartFocal).distance > _slop) {
      _moved = true;
    }

    var targetW = _startW;
    if (_fingers.length >= 2) {
      _moved = true;
      targetW = _softW(math.max(_startRawW * (_span / _baseSpan), _slop));
    }
    if (_multi) _wVel.addPosition(e.timeStamp, Offset(targetW, 0));
    final scale = _startW == 0 ? 1.0 : targetW / _startW;
    var newPos = focal - _parentOrigin - _anchorInWidget * scale;
    newPos = newPos.translate(0, _startRubberY);
    // Resistance is for resizing only; a one-finger drag follows the finger.
    final top = _safe.top;
    if (_multi && newPos.dy < top) {
      newPos = Offset(newPos.dx, top + (newPos.dy - top) * MiniGeom.rubber);
    }
    setState(() {
      _w = targetW;
      _pos = newPos;
    });
  }

  void _onFingerUp(PointerEvent e) {
    if (_fingers.remove(e.pointer) == null) return;
    if (e is PointerCancelEvent) _moved = true;
    if (_fingers.isNotEmpty) {
      _rebase();
      return;
    }
    _capture.value = false;
    var release = Offset.zero;
    var widthRelease = 0.0;
    if (e is PointerUpEvent) {
      // A pause before lifting means the user stopped: no fling.
      final idleMs = (e.timeStamp - _lastMoveStamp).inMilliseconds;
      if (idleMs <= MiniGeom.flingIdleMs) {
        if (_multi) {
          widthRelease = _wVel
              .getVelocity()
              .pixelsPerSecond
              .dx
              .clamp(-MiniGeom.widthMaxV, MiniGeom.widthMaxV)
              .toDouble();
        } else {
          release = _vel.getVelocity().pixelsPerSecond;
        }
      }
    }
    _finalizeGesture(release, widthRelease);
  }

  void _onGlobalPointer(PointerEvent e) {
    if (!_fingers.containsKey(e.pointer)) return;
    if (e is PointerMoveEvent) {
      _onFingerMove(e);
    } else if (e is PointerUpEvent || e is PointerCancelEvent) {
      _onFingerUp(e);
    }
  }

  void _finalizeGesture([Offset release = Offset.zero, double widthRelease = 0]) {
    if (!_gestureActive) return;
    _gestureActive = false;
    if (!_moved) {
      if (_downOnControl) return;
      if (_parked) {
        _unpark();
      } else {
        widget.onExpand();
      }
      return;
    }
    _settle(release, widthRelease);
  }

  void _onArrowPanStart(DragStartDetails _) {
    if (_dismissed) return;
    _cancelFlight();
    _multi = false;
    final wasParked = _parked;
    final oldSide = _parkSide;
    final effectiveSide = oldSide != 0 ? oldSide : _sideFor(_rawPos);
    setState(() {
      _parked = false;
      _parkSide = 0;
      _dismissed = false;
      _arrowDragging = true;
      _dragSide = effectiveSide == 0 ? 1 : effectiveSide;
    });
    if (wasParked && oldSide != 0) _resumeIfNeeded();
  }

  void _onArrowPanUpdate(DragUpdateDetails d) {
    if (!_arrowDragging) return;
    setState(() => _pos = _rawPos + d.delta);
  }

  void _onArrowPanEnd(DragEndDetails _) {
    if (!_arrowDragging) return;
    _arrowDragging = false;
    _dragSide = 0;
    _settle();
  }

  void _onArrowPanCancel() {
    if (!_arrowDragging) return;
    _arrowDragging = false;
    _dragSide = 0;
    _settle();
  }

  // ---- physics engine -------------------------------------------------

  void _startTicker() {
    if (!_ticker.isActive) {
      _tickPrimed = false;
      _ticker.start();
    }
  }

  void _cancelFlight() {
    _flying = false;
    _exitWhen = null;
    _onFlightDone = null;
  }

  void _liftTo(double target, double stiffness, double zeta) {
    _sl.target = target;
    _sl.configure(stiffness: stiffness, zeta: zeta);
    _startTicker();
  }

  double _softW(double w) {
    final hi = MiniPhysics.maxWFor(_screen, _video);
    final lo = math.min(MiniGeom.minW, hi);
    if (w > hi) return hi + (w - hi) * MiniGeom.rubber;
    if (w < lo) return lo - (lo - w) * MiniGeom.rubber;
    return w;
  }

  /// Inverse of [_softW].
  double _hardW(double w) {
    final hi = MiniPhysics.maxWFor(_screen, _video);
    final lo = math.min(MiniGeom.minW, hi);
    if (w > hi) return hi + (w - hi) / MiniGeom.rubber;
    if (w < lo) return lo - (lo - w) / MiniGeom.rubber;
    return w;
  }

  void _fly({
    required Offset to,
    required double w,
    required double stiffness,
    required double zeta,
    Offset velocity = Offset.zero,
    double widthVelocity = 0,
    bool Function()? exitWhen,
    VoidCallback? onDone,
  }) {
    final from = _rawPos;
    final speed = velocity.distance;
    final v = speed > MiniGeom.flingMaxV
        ? velocity * (MiniGeom.flingMaxV / speed)
        : velocity;
    _sx
      ..value = from.dx
      ..velocity = v.dx
      ..target = to.dx
      ..configure(stiffness: stiffness, zeta: zeta);
    _sy
      ..value = from.dy
      ..velocity = v.dy
      ..target = to.dy
      ..configure(stiffness: stiffness, zeta: zeta);
    _sw
      ..value = _w
      ..velocity = widthVelocity
      ..target = w
      ..configure(stiffness: MiniGeom.widthK, zeta: MiniGeom.widthZ);
    _exitWhen = exitWhen;
    _onFlightDone = onDone;
    _flying = true;
    _startTicker();
  }

  void _onFrame(Duration now) {
    if (!mounted) return;
    var remaining =
        _tickPrimed ? (now - _lastTick).inMicroseconds / 1e6 : 1 / 60;
    _tickPrimed = true;
    _lastTick = now;
    remaining = remaining.clamp(0.0, 0.05).toDouble();
    while (remaining > 1e-6) {
      final dt = math.min(remaining, MiniGeom.physicsStep);
      if (_flying) {
        _sx.step(dt);
        _sy.step(dt);
        _sw.step(dt);
      }
      _sl.step(dt);
      remaining -= dt;
    }

    VoidCallback? done;
    if (_flying) {
      _pos = Offset(_sx.value, _sy.value);
      _w = _sw.value;
      final exit = _exitWhen?.call() ?? false;
      final rest = _sx.atRest && _sy.atRest && _sw.atRest;
      if (exit || rest) {
        if (!exit) {
          _pos = Offset(_sx.target, _sy.target);
          _w = _sw.target;
        }
        done = _onFlightDone;
        _cancelFlight();
      }
    }
    if (!_flying && _sl.atRest) {
      _sl.snap(_sl.target);
      _ticker.stop();
      _tickPrimed = false;
    }
    setState(() {});
    done?.call();
  }

  // ---- release / settle ----------------------------------------------

  Offset _project(Offset from, Offset velocity) {
    // Where a flick would coast to under friction.
    final fx = FrictionSimulation(MiniGeom.flingDrag, from.dx, velocity.dx);
    final fy = FrictionSimulation(MiniGeom.flingDrag, from.dy, velocity.dy);
    return Offset(fx.finalX, fy.finalX);
  }

  void _settle([Offset velocity = Offset.zero, double widthVelocity = 0]) {
    _liftTo(1.0, MiniGeom.dropK, MiniGeom.dropZ);
    final screen = _screen;
    final video = _video;
    final settledW = MiniPhysics.clampW(_w, screen, video);
    final fromPos = _rawPos;
    final settledH = MiniPhysics.boxFor(settledW, video).height;
    final safe = _safe;
    final dismissThresholdY = screen.height - (settledH * 0.4);
    final fling = !_multi && velocity.distance > MiniGeom.flingMinV;
    final probe = fling ? _project(fromPos, velocity) : fromPos;
    final flingDismiss = fling &&
        velocity.dy > MiniGeom.flingDismissV &&
        velocity.dy.abs() > velocity.dx.abs() &&
        probe.dy >= dismissThresholdY;

    if (!_multi && (fromPos.dy >= dismissThresholdY || flingDismiss)) {
      // Swipe-down dismiss closes the mini player and stops playback via onClose.
      setState(() {
        _parked = false;
        _parkSide = 0;
        _dismissed = true;
      });
      _fly(
        to: Offset(fromPos.dx, screen.height + 20),
        w: _w,
        stiffness: MiniGeom.dismissK,
        zeta: MiniGeom.dismissZ,
        velocity: Offset(0, math.max(0.0, velocity.dy)),
        exitWhen: () => _sy.value >= screen.height,
        onDone: () => unawaited(widget.onClose()),
      );
      return;
    }

    final overhang = _overhang(probe);
    final full = MiniGeom.parkT * settledW;
    if (!_multi && overhang >= full) {
      final side = probe.dx < 0 ? -1 : 1;
      _pauseForPark();
      final targetX = side < 0 ? -settledW : screen.width;
      final maxY = math.max(safe.top, safe.bottom - settledH);
      final targetY = probe.dy.clamp(safe.top, maxY).toDouble();
      setState(() {
        _parked = true;
        _parkSide = side;
      });
      _fly(
        to: Offset(targetX, targetY),
        w: settledW,
        stiffness: MiniGeom.parkK,
        zeta: MiniGeom.parkZ,
        velocity: velocity,
      );
      return;
    }

    final fromH = MiniPhysics.boxFor(_w, video).height;
    final from = _multi
        ? fromPos + Offset((_w - settledW) / 2, (fromH - settledH) / 2)
        : fromPos;
    final to = MiniPhysics.edgeTarget(fling ? probe : from, settledW, settledH, safe);
    setState(() {
      _parked = false;
      _parkSide = 0;
    });
    _fly(
      to: to,
      w: settledW,
      // The soft, bouncy spring is kept for resizing; a drag snaps quickly.
      stiffness: _multi ? MiniGeom.posK : MiniGeom.dragK,
      zeta: _multi ? MiniGeom.posZ : MiniGeom.dragZ,
      velocity: velocity,
      widthVelocity: widthVelocity,
    );
  }

  void _unpark() {
    if (!_parked && _parkSide == 0) return;
    final side = _parkSide != 0 ? _parkSide : _sideFor(_rawPos);
    if (side == 0) return;
    final video = _video;
    final targetW = MiniPhysics.clampW(_w, _screen, video);
    final targetH = MiniPhysics.boxFor(targetW, video).height;
    final safe = _safe;
    final targetX =
        side < 0 ? safe.left : math.max(safe.left, safe.right - targetW);
    final maxY = math.max(safe.top, safe.bottom - targetH);
    final targetY = _rawPos.dy.clamp(safe.top, maxY).toDouble();
    setState(() {
      _parked = false;
      _parkSide = 0;
    });
    _resumeIfNeeded();
    _fly(
      to: Offset(targetX, targetY),
      w: targetW,
      stiffness: MiniGeom.unparkK,
      zeta: MiniGeom.unparkZ,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        if (!area.isFinite || area.isEmpty) return const SizedBox.shrink();
        _syncArea(area);
        return _buildOverlay(context);
      },
    );
  }

  Widget _buildOverlay(BuildContext context) {
    _bind();
    _slop = MediaQuery.gestureSettingsOf(context).touchSlop ?? kTouchSlop;
    final pos = _rawPos;
    final side = _sideFor(pos);
    final arrowW = _arrowWidthFor(pos);
    final h = _h;
    final scheme = Theme.of(context).colorScheme;
    final stroke = scheme.outline.withValues(alpha: 0.55);
    final arrowStroke = scheme.outline.withValues(alpha: 0.85);

    final int renderSide = _arrowDragging && _dragSide != 0 ? _dragSide : side;
    final double visibleArrowW = arrowW;
    final double hitArrowW =
        _arrowDragging ? MiniGeom.arrowMaxW : visibleArrowW;

    final bool showArrow = !_dismissed &&
        (_arrowDragging || (renderSide != 0 && visibleArrowW > 0.5));

    final double arrowLeft;
    if (renderSide < 0) {
      arrowLeft = pos.dx + _w;
    } else if (renderSide > 0) {
      arrowLeft = pos.dx - hitArrowW;
    } else {
      arrowLeft = 0;
    }
    final arrowTop = pos.dy + h / 2 - MiniGeom.arrowH / 2;

    var dismissProgress = 1.0;
    if (pos.dy > _screen.height - h) {
      final beyond = pos.dy - (_screen.height - h);
      dismissProgress = (1.0 - (beyond / (h * 0.6))).clamp(0.0, 1.0).toDouble();
    }
    final opacity = _dismissed ? 0.0 : dismissProgress;

    final c = PlaybackSession.controller;
    final item = PlaybackSession.item;
    if (!identical(_capFor, c)) {
      _capFor = c;
      _capPos = c == null ? null : EnginePositionListenable(c, () => c.value.position.inMilliseconds);
    }
    var playing = false;
    var progress = 0.0;
    try {
      playing = c?.value.isPlaying ?? false;
      final dur = c?.value.duration.inMilliseconds ?? 0;
      if (dur > 0) {
        progress =
            (c!.value.position.inMilliseconds / dur).clamp(0.0, 1.0).toDouble();
      }
    } catch (_) {}

    Widget frame;
    try {
      if (c != null && c.video != null) {
        frame = VideoPicture(
          looks: PictureLooks.current(),
          child: ColoredBox(
            color: Colors.black,
            child: AppVideo(engine: c, fit: BoxFit.contain, showLog: false),
          ),
        );
      } else {
        frame = ColoredBox(
          color: const Color(0xFF05060A),
          child: Icon(
            Icons.play_circle,
            color: scheme.onSurface.withValues(alpha: 0.5),
          ),
        );
      }
    } catch (_) {
      frame = const ColoredBox(color: Color(0xFF05060A));
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          key: const ValueKey('mini-capture'),
          child: ValueListenableBuilder<bool>(
            valueListenable: _capture,
            builder: (context, on, _) => IgnorePointer(
              ignoring: !on,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) => _onFingerDown(e, onCard: false),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
        Positioned(
          key: const ValueKey('mini-card'),
          left: pos.dx,
          top: pos.dy,
          width: _w,
          height: h,
          child: Transform.scale(
            scale: _sl.value,
            child: Opacity(
            opacity: opacity,
            child: IgnorePointer(
              ignoring: _dismissed || opacity < 0.1,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) => _onFingerDown(e, onCard: true),
                child: KeyedSubtree(
                  key: const ValueKey('mini-card-body'),
                  child: Stack(
                    children: [
                      Material(
                        key: _cardKey,
                        color: scheme.surface,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        surfaceTintColor: Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Expanded(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ColoredBox(
                                    color: const Color(0xFF05060A),
                                    child: frame,
                                  ),
                                  if (appSettings.liveCaption && item != null && _capPos != null)
                                    Positioned(
                                      key: const ValueKey('mini-live-caption'),
                                      left: 6,
                                      right: 6,
                                      bottom: 8,
                                      child: IgnorePointer(
                                        child: LiveCaptionOverlay(
                                          path: item.path,
                                          position: _capPos!,
                                          compact: true,
                                        ),
                                      ),
                                    ),
                                  Align(
                                    alignment: Alignment.bottomCenter,
                                    child: SizedBox(
                                      height: 3,
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 3,
                                        backgroundColor: Colors.white24,
                                        color: const Color(0xFF9E8CFF),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            MiniTransportBar(
                              title: item?.title ?? '',
                              playing: playing,
                              onPrev: () => unawaited(widget.onPrev()),
                              onPlay: () => unawaited(_togglePlay()),
                              onNext: () => unawaited(widget.onNext()),
                              onControlDown: _markControlDown,
                            ),
                          ],
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: stroke, width: 1.2),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ),
        ),
        if (showArrow)
          Positioned(
            left: arrowLeft,
            top: arrowTop,
            width: hitArrowW,
            height: MiniGeom.arrowH,
            child: IgnorePointer(
              ignoring: !_arrowDragging && hitArrowW < 6,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _unpark,
                onPanStart: _onArrowPanStart,
                onPanUpdate: _onArrowPanUpdate,
                onPanEnd: _onArrowPanEnd,
                onPanCancel: _onArrowPanCancel,
                child: Align(
                  alignment: renderSide < 0
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  child: SizedBox(
                    width: visibleArrowW.clamp(0.0, hitArrowW),
                    height: MiniGeom.arrowH,
                    child: Stack(
                      children: [
                        MiniStickyArrow(
                          side: renderSide == 0 ? 1 : renderSide,
                          width: visibleArrowW,
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.only(
                                  topLeft: renderSide > 0
                                      ? const Radius.circular(4)
                                      : Radius.zero,
                                  bottomLeft: renderSide > 0
                                      ? const Radius.circular(4)
                                      : Radius.zero,
                                  topRight: renderSide < 0
                                      ? const Radius.circular(4)
                                      : Radius.zero,
                                  bottomRight: renderSide < 0
                                      ? const Radius.circular(4)
                                      : Radius.zero,
                                ),
                                border:
                                    Border.all(color: arrowStroke, width: 1.2),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
