import 'dart:async';

import 'package:flutter/material.dart';

import 'package:video_player_app/core/models.dart';
import 'package:video_player_app/library/library.dart';
import 'package:video_player_app/main.dart' show library;

Future<bool> deleteWithProgress(
  BuildContext context, {
  List<String> paths = const [],
  List<VideoItem> videos = const [],
}) async {
  final total = paths.length + videos.length;
  if (total == 0) return true;
  final needsAccess = videos.isNotEmpty || paths.any((x) => !isAppDataPath(x));
  if (needsAccess && !await library.requireAllFilesForOperation()) return false;
  if (!context.mounted) return false;
  final done = ValueNotifier<int>(0);
  final nav = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => PopScope(canPop: false, child: _DeleteDialog(done: done, total: total)),
  );
  var ok = true;
  try {
    for (final path in paths) {
      if (!await library.deletePath(path)) ok = false;
      done.value++;
    }
    for (final v in videos) {
      if (!await library.deleteVideos([v])) ok = false;
      done.value++;
    }
  } finally {
    if (nav.canPop()) nav.pop();
  }
  return ok;
}

class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog({required this.done, required this.total});

  final ValueNotifier<int> done;
  final int total;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Deleting'),
      content: ValueListenableBuilder<int>(
        valueListenable: done,
        builder: (_, n, __) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(value: total > 0 ? n / total : null),
            const SizedBox(height: 12),
            Text('$n of $total'),
          ],
        ),
      ),
    );
  }
}

const _internalLabel = 'Internal storage';

String _trimSlash(String path) => path.length > 1 && path.endsWith('/') ? path.substring(0, path.length - 1) : path;

/// The kind of storage when [path] is the root of one (internal storage, SD card, USB drive or other mounted
/// storage). Null for every other path.
String? rootStorageType(String path) {
  final clean = _trimSlash(path);
  if (clean == '/sdcard' || clean == '/storage/self/primary' || RegExp(r'^/storage/emulated/\d+$').hasMatch(clean)) {
    return _internalLabel;
  }
  for (final v in library.volumes) {
    if (v.path.isEmpty || _trimSlash(v.path) != clean) continue;
    if (v.isPrimary) return _internalLabel;
    if (v.isSd) return 'SD card';
    if (v.isUsb) return 'USB drive';
    return 'Mounted storage';
  }
  if (RegExp(r'^/storage/[^/]+$').hasMatch(clean) && clean != '/storage/emulated' && clean != '/storage/self') {
    return 'Mounted storage';
  }
  return null;
}

class RootDeleteGuard {
  RootDeleteGuard(this.paths, this.videos);
  final List<String> paths;
  final List<VideoItem> videos;
}

enum _RootChoice { cancel, skipInternal, skipMounted, proceed }

class _RootDecision {
  const _RootDecision(this.choice, {this.onlyVideos = true});
  final _RootChoice choice;
  final bool onlyVideos;
}

/// Asks before a storage root is deleted. Returns what is left to delete, or null when the user backs out.
Future<RootDeleteGuard?> guardRootDelete(
  BuildContext context, {
  required List<String> paths,
  required List<VideoItem> videos,
}) async {
  final roots = <String, String>{};
  for (final path in paths) {
    final type = rootStorageType(path);
    if (type != null) roots[path] = type;
  }
  if (roots.isEmpty) return RootDeleteGuard(paths, videos);
  final types = roots.values.toSet().toList();
  final decision = await showDialog<_RootDecision>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => _RootDeleteDialog(
      typeText: types.join(', '),
      hasInternal: types.contains(_internalLabel),
      hasMounted: types.any((t) => t != _internalLabel),
    ),
  );
  if (decision == null || decision.choice == _RootChoice.cancel) return null;
  final rest = paths.where((x) => !roots.containsKey(x)).toList();
  final vids = List<VideoItem>.from(videos);
  for (final entry in roots.entries) {
    if (decision.choice == _RootChoice.skipInternal && entry.value == _internalLabel) continue;
    if (decision.choice == _RootChoice.skipMounted && entry.value != _internalLabel) continue;
    if (decision.onlyVideos) {
      for (final v in library.videos) {
        if (v.path.startsWith('${_trimSlash(entry.key)}/') && !vids.any((x) => x.id == v.id)) vids.add(v);
      }
    } else {
      rest.add(entry.key);
    }
  }
  if (rest.isEmpty && vids.isEmpty) return null;
  return RootDeleteGuard(rest, vids);
}

class _RootDeleteDialog extends StatefulWidget {
  const _RootDeleteDialog({required this.typeText, required this.hasInternal, required this.hasMounted});
  final String typeText;
  final bool hasInternal;
  final bool hasMounted;

  @override
  State<_RootDeleteDialog> createState() => _RootDeleteDialogState();
}

class _RootDeleteDialogState extends State<_RootDeleteDialog> {
  static const _wait = 5;
  bool _know = false;
  bool _onlyVideos = true;
  int _left = _wait;
  Timer? _timer;

  // Checking the box starts the countdown, unchecking it resets it.
  void _setKnow(bool on) {
    _timer?.cancel();
    setState(() {
      _know = on;
      _left = _wait;
    });
    if (!on) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Shrinks a label rather than breaking a word.
  Widget _label(String text) => FittedBox(fit: BoxFit.scaleDown, child: Text(text, textAlign: TextAlign.center));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ready = _know && _left <= 0;
    return AlertDialog(
      title: Text('WARNING', style: TextStyle(color: scheme.error, fontWeight: FontWeight.w800)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Deleting ${widget.typeText} folders or mounted storage is going to delete all your file in your device storage! '
              'Are you sure you wanna do this right aways? and it cannot be undone',
            ),
            const SizedBox(height: 16),
            const Text('Check this box to confirm', style: TextStyle(fontWeight: FontWeight.w700)),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
              value: _know,
              onChanged: (v) => _setKnow(v ?? false),
              title: const Text('I know what im doing'),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
              value: _onlyVideos,
              onChanged: (v) => setState(() => _onlyVideos = v ?? true),
              title: const Text('Continue & delete only video file'),
            ),
          ],
        ),
      ),
      // One row with equal widths, so the buttons never stack on narrow screens.
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      actions: [
        Row(
          spacing: 6,
          children: [
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                onPressed: () => Navigator.pop(context, const _RootDecision(_RootChoice.cancel)),
                child: _label('Cancel'),
              ),
            ),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                  // Stays in the danger color while waiting for the confirmation.
                  disabledBackgroundColor: scheme.errorContainer,
                  disabledForegroundColor: scheme.onErrorContainer,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                onPressed: ready ? () => Navigator.pop(context, _RootDecision(_RootChoice.proceed, onlyVideos: _onlyVideos)) : null,
                child: _label(_know && _left > 0 ? 'Continue $_left' : 'Continue'),
              ),
            ),
            if (widget.hasInternal)
              Expanded(
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                  onPressed: () => Navigator.pop(context, _RootDecision(_RootChoice.skipInternal, onlyVideos: _onlyVideos)),
                  child: _label('Skip del\ninternal'),
                ),
              ),
            if (widget.hasMounted)
              Expanded(
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                  // With internal storage also selected this still deletes it, so it needs the confirmation.
                  onPressed: widget.hasInternal && !ready
                      ? null
                      : () => Navigator.pop(context, _RootDecision(_RootChoice.skipMounted, onlyVideos: _onlyVideos)),
                  child: _label('Skip\nmounted'),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
