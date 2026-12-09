import 'package:flutter/foundation.dart';

import 'package:video_player_app/core/models.dart';

/// What the dock should play. A new [serial] means a brand new player.
class PlayerDockRequest {
  const PlayerDockRequest({
    required this.playlist,
    required this.index,
    required this.serial,
  });

  final List<VideoItem> playlist;
  final int index;
  final int serial;
}

/// The two way line between the dock card (the mini player) and the one
/// [PlayerPage] living inside it. The dock owns the animation, the page owns
/// the video, so there is only ever one video frame.
class PlayerDockLink {
  /// 0 is the small mini card, 1 is the full screen player.
  final ValueNotifier<double> open = ValueNotifier<double>(0);

  /// True while the dock is expanded (or expanding) to full screen.
  bool full = false;

  /// True once the dock is shutting down for good (playback is stopping).
  bool closing = false;

  // Set by the dock, called by the page.
  VoidCallback? requestMinimize;
  VoidCallback? requestClose;

  // Set by the page, called by the dock.
  Future<void> Function()? next;
  Future<void> Function()? prev;
  VoidCallback? detach;
  void Function(bool isFull)? onFull;
}
