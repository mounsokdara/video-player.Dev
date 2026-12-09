import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:video_player_app/playback/session.dart';

class MiniGeom {
  MiniGeom._();
  static const defW = 168.0;
  static const minW = 96.0;
  static const maxW = 420.0;
  static const fallbackAr = 16 / 9;
  static const barH = 40.0;
  static const safeInset = 16.0;
  static const topGap = 8.0;
  static const compactW = 200.0;
  static const arrowMaxW = 28.0;
  static const arrowH = 96.0;
  static const parkT = 0.6;

  // Release / fling
  static const flingMinV = 350.0;
  static const flingDismissV = 1100.0;
  static const flingMaxV = 1800.0;
  static const flingIdleMs = 90;
  static const flingDrag = 0.02;
  static const widthMaxV = 900.0;

  // Springs: stiffness (k) and damping ratio (z); z < 1 bounces.
  static const physicsStep = 1 / 240;
  static const posK = 150.0;
  static const posZ = 0.62;
  static const widthK = 180.0;
  static const widthZ = 0.5;
  static const parkK = 200.0;
  static const parkZ = 0.9;
  static const unparkK = 170.0;
  static const unparkZ = 0.7;
  static const dismissK = 300.0;
  static const dismissZ = 1.0;

  // Open and close (mini card <-> full screen), one spring for the whole card
  static const openK = 260.0;
  static const openZ = 0.86;
  static const closeK = 300.0;
  static const closeZ = 0.92;
  static const popScale = 0.84;
  static const cardRadius = 14.0;
  // Docked bar style
  static const dockH = 64.0;

  // Lift on grab, bouncy drop on release
  static const liftAmount = 0.05;
  static const liftK = 520.0;
  static const liftZ = 0.8;
  static const dropK = 260.0;
  static const dropZ = 0.4;
}

class MiniPhysics {
  MiniPhysics._();

  static Size videoSize() {
    try {
      final s = PlaybackSession.controller?.value.size;
      if (s != null && s.width > 1 && s.height > 1) return s;
    } catch (_) {}
    final item = PlaybackSession.item;
    if (item != null && item.width > 1 && item.height > 1) {
      return Size(item.width.toDouble(), item.height.toDouble());
    }
    return const Size(216, 122);
  }

  static double aspect(Size video) {
    if (video.width <= 0 || video.height <= 0) return MiniGeom.fallbackAr;
    if (video.height >= video.width) return 9 / 16;
    return 16 / 9;
  }

  static Size boxFor(double w, Size video) {
    final ar = aspect(video);
    return Size(w, w / ar + MiniGeom.barH);
  }

  static double maxWFor(Size area, [Size? video]) {
    final v = video ?? videoSize();
    final short = math.min(area.width, area.height);
    final ar = aspect(v);
    final minBoxH = MiniGeom.barH + 80;
    final capH = math.max(minBoxH, area.height - MiniGeom.safeInset * 2 - MiniGeom.topGap);
    final maxBoxH = math.max(minBoxH, math.min(area.height * 0.6, capH));
    final fromH = (maxBoxH - MiniGeom.barH) * ar;
    final fromW = math.min(area.width - MiniGeom.safeInset * 2, short * 0.72);
    final hi = math.min(MiniGeom.maxW, math.min(fromH, fromW));
    return math.max(72.0, hi);
  }

  static double defaultW(Size screen, [Size? video]) {
    final short = math.min(screen.width, screen.height);
    return clampW(short * 0.36, screen, video);
  }

  static double clampW(double w, Size screen, [Size? video]) {
    final hi = maxWFor(screen, video);
    final lo = math.min(MiniGeom.minW, hi);
    return w.clamp(lo, hi).toDouble();
  }

  static Rect safeZone(Size area, {required double topInset, required double bottomInset, double leftInset = 0, double rightInset = 0}) {
    const m = MiniGeom.safeInset;
    final l = m + leftInset;
    final t = topInset + MiniGeom.topGap;
    final r = math.max(l, area.width - m - rightInset);
    final b = math.max(t, area.height - m - bottomInset);
    return Rect.fromLTRB(l, t, r, b);
  }

  static Offset edgeTarget(Offset p, double w, double h, Rect safe) {
    final leftX = safe.left;
    final rightX = math.max(safe.left, safe.right - w);
    final goLeft = (p.dx + w / 2) < (safe.left + safe.right) / 2;
    final maxY = math.max(safe.top, safe.bottom - h);
    return Offset(goLeft ? leftX : rightX, p.dy.clamp(safe.top, maxY).toDouble());
  }

  static Offset defaultPos(Size screen, double w, double h, Rect safe) {
    return Offset(
      math.max(safe.left, safe.right - w),
      math.max(safe.top, safe.bottom - h),
    );
  }
}
