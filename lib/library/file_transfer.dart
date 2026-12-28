import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

/// Android allows at most 255 bytes in a file name (UTF-8), so it must be lower than 256.
const maxNameBytes = 255;
const nameTooLongMessage = 'Your file name is too long. It must be lower than 256 bytes long.';

int utf8Bytes(String text) => utf8.encode(text).length;

class PasteProgress {
  const PasteProgress({
    this.name = '',
    this.done = 0,
    this.total = 0,
    this.item = 0,
    this.items = 0,
    this.elapsedMs = 0,
    this.bytesPerSec = 0,
  });
  final String name;
  final int done;
  final int total;
  final int item;
  final int items;
  final int elapsedMs;
  final int bytesPerSec;
  double get fraction => total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;
}

enum ConflictAction { replace, skip, keepBoth, cancel }

class ConflictChoice {
  const ConflictChoice(this.action, {this.applyToAll = false});
  final ConflictAction action;
  final bool applyToAll;
}

class PasteResult {
  int failed = 0;
  int skipped = 0;
  /// Items refused because they would delete or contain themselves (a folder into itself, or replacing the folder that holds the source).
  int blocked = 0;
  String? blockedPath;
  /// Entries left alone because a file and a folder have the same name.
  int clashed = 0;
  String? failedPath;
  bool cancelled = false;
  final List<String> completedSources = [];
  final List<(String, String)> moved = [];
  final List<(String, String)> copiedFiles = [];
  bool get ok => failed == 0 && !cancelled;
}

class PasteJob {
  PasteJob({required this.cut});
  final bool cut;
  bool _cancelled = false;
  bool get cancelled => _cancelled;
  final ValueNotifier<PasteProgress> progress = ValueNotifier(const PasteProgress());
  final ValueNotifier<bool> hidden = ValueNotifier(false);
  bool keepAwake = false;
  /// Asks the user what to do when the destination already exists.
  Future<ConflictChoice> Function(String srcPath, String dir, bool isDir, String label)? onConflict;
  /// Called when a file is skipped because its keep-both name would not fit in 255 bytes.
  VoidCallback? onNameTooLong;
  /// Choice the user made with "Apply to subsequent conflicts".
  ConflictChoice? sticky;
  void cancel() => _cancelled = true;

  Future<ConflictChoice> askConflict(String srcPath, String dir, bool isDir, String label) async {
    final ask = onConflict;
    if (ask == null) return const ConflictChoice(ConflictAction.keepBoth);
    return ask(srcPath, dir, isDir, label);
  }
}

class _Cancel implements Exception {
  const _Cancel();
}

Future<int> _sizeOf(String path) async {
  try {
    if (FileSystemEntity.isDirectorySync(path)) {
      var total = 0;
      await for (final e in Directory(path).list(recursive: true, followLinks: false)) {
        if (e is File) {
          try {
            total += await e.length();
          } catch (_) {}
        }
      }
      return total;
    }
    return await File(path).length();
  } catch (_) {
    return 0;
  }
}

/// The name keep-both saves under, or null when it would be over the byte limit.
String? keepBothName(String dir, String name, {required bool isDir}) {
  final keepName = p.basename(uniqueDest(dir, name, isDir: isDir));
  return utf8Bytes(keepName) <= maxNameBytes ? keepName : null;
}

const _doubleExtensions = ['.tar.gz', '.tar.bz2', '.tar.xz', '.tar.zst', '.tar.lz', '.tar.lzma', '.tar.z'];

(String, String) _splitName(String name, {required bool isDir}) {
  if (isDir) return (name, '');
  final lower = name.toLowerCase();
  for (final ext in _doubleExtensions) {
    if (lower.endsWith(ext) && name.length > ext.length) {
      return (name.substring(0, name.length - ext.length), name.substring(name.length - ext.length));
    }
  }
  return (p.basenameWithoutExtension(name), p.extension(name));
}

String uniqueDest(String dir, String name, {required bool isDir}) {
  var dest = p.join(dir, name);
  if (!_exists(dest)) return dest;
  final (stem, ext) = _splitName(name, isDir: isDir);
  var n = 1;
  while (true) {
    dest = p.join(dir, '$stem ($n)$ext');
    if (!_exists(dest)) return dest;
    n++;
  }
}

/// Name for a copy pasted into its own folder: clip_copy(1).mp4, or null when it would be over the byte limit.
String? sameFolderCopyName(String dir, String name, {required bool isDir}) {
  final (stem, ext) = _splitName(name, isDir: isDir);
  var n = 1;
  while (_exists(p.join(dir, '${stem}_copy($n)$ext'))) {
    n++;
  }
  final copyName = '${stem}_copy($n)$ext';
  return utf8Bytes(copyName) <= maxNameBytes ? copyName : null;
}

bool _exists(String path) => FileSystemEntity.typeSync(path, followLinks: false) != FileSystemEntityType.notFound;

Future<bool> dirIsWritable(String dir) async {
  try {
    final d = Directory(dir);
    if (!await d.exists()) return false;
    final probe = File(p.join(dir, '.vp_write_${DateTime.now().microsecondsSinceEpoch}'));
    await probe.writeAsBytes(const [0], flush: true);
    await probe.delete();
    return true;
  } catch (_) {
    return false;
  }
}

/// Copy, cut and paste rules:
/// - A folder is always a folder. Folder onto folder merges them without asking, even when the source is inside
///   the destination. Every file that clashes inside them is asked about on its own.
/// - A file replaces only a file. A file and a folder with one name never replace each other.
/// - Nothing is removed until what takes its place is complete, and no folder is deleted unless it is empty
///   or is this paste's own temporary copy.
Future<PasteResult> transferAll(List<String> sources, String dir, PasteJob job) async {
  final result = PasteResult();
  final totals = <String, int>{};
  var total = 0;
  for (final s in sources) {
    if (job.cancelled) break;
    totals[s] = await _sizeOf(s);
    total += totals[s]!;
  }
  var done = 0;
  var lastTick = 0;
  var serial = 0;
  final clock = Stopwatch()..start();

  void tick(String name, int item, {bool force = false}) {
    if (!force && clock.elapsedMilliseconds - lastTick < 100) return;
    lastTick = clock.elapsedMilliseconds;
    final ms = clock.elapsedMilliseconds.clamp(1, 1 << 30);
    final bps = (done * 1000) ~/ ms;
    job.progress.value = PasteProgress(
      name: name,
      done: done,
      total: total,
      item: item,
      items: sources.length,
      elapsedMs: ms,
      bytesPerSec: bps,
    );
  }

  FileSystemEntityType typeOf(String path) => FileSystemEntity.typeSync(path, followLinks: false);

  Future<void> copyFile(File src, String dest, int item, List<(String, String)> copied) async {
    final out = File(dest).openWrite();
    // A failed open is reported through flush/close below; keep it from also escaping as an unhandled error.
    unawaited(out.done.then<void>((_) {}, onError: (Object _) {}));
    var sinceFlush = 0;
    try {
      await for (final chunk in src.openRead()) {
        if (job.cancelled) throw const _Cancel();
        out.add(chunk);
        done += chunk.length;
        sinceFlush += chunk.length;
        if (sinceFlush >= 4 * 1024 * 1024) {
          await out.flush();
          sinceFlush = 0;
        }
        tick(p.basename(src.path), item);
      }
      await out.flush();
    } finally {
      await out.close();
    }
    try {
      File(dest).setLastModifiedSync(src.lastModifiedSync());
    } catch (_) {}
    copied.add((src.path, dest));
  }

  Future<void> copyDir(Directory src, String dest, int item, List<(String, String)> copied, String rel,
      Set<String> skip) async {
    Directory(dest).createSync();
    // Listed up front, so the copy never walks into entries made while it runs.
    final entries = await src.list(followLinks: false).toList();
    for (final e in entries) {
      if (job.cancelled) throw const _Cancel();
      final target = p.join(dest, p.basename(e.path));
      final sub = p.join(rel, p.basename(e.path));
      if (skip.contains(sub)) continue;
      if (e is File) {
        await copyFile(e, target, item, copied);
      } else if (e is Directory) {
        await copyDir(e, target, item, copied, sub, skip);
      }
    }
  }

  /// Removes this paste's own temporary copy. Never call it on anything the user made.
  void discard(String temp) {
    try {
      if (typeOf(temp) == FileSystemEntityType.directory) {
        Directory(temp).deleteSync(recursive: true);
      } else if (typeOf(temp) != FileSystemEntityType.notFound) {
        File(temp).deleteSync();
      }
    } catch (_) {}
  }

  void renameEntry(String from, String to) {
    switch (typeOf(from)) {
      case FileSystemEntityType.directory:
        Directory(from).renameSync(to);
      case FileSystemEntityType.link:
        Link(from).renameSync(to);
      default:
        File(from).renameSync(to);
    }
  }

  /// Moves [from] to [to] by renaming, merging folders. Entries that cannot be placed stay where they are
  /// and are added to [left].
  void place(String from, String to, List<(String, String)> placed, List<String> left, String rel,
      Set<String> skip, Map<String, String> names) {
    if (skip.contains(rel)) {
      left.add(from);
      return;
    }
    final newName = names[rel];
    if (newName != null) to = p.join(p.dirname(to), newName);
    final old = typeOf(to);
    final fromDir = typeOf(from) == FileSystemEntityType.directory;
    if (old != FileSystemEntityType.notFound && fromDir != (old == FileSystemEntityType.directory)) {
      result.clashed++;
      left.add(from);
      return;
    }
    if (old == FileSystemEntityType.directory) {
      for (final e in Directory(from).listSync(followLinks: false)) {
        final name = p.basename(e.path);
        place(e.path, p.join(to, name), placed, left, p.join(rel, name), skip, names);
      }
      try {
        Directory(from).deleteSync(); // Only succeeds when empty.
      } catch (_) {}
      return;
    }
    // A file renamed over a file replaces it in one step, so the old file is never missing.
    renameEntry(from, to);
    placed.add((from, to));
  }

  bool under(String root, String path) => path == root || p.isWithin(root, path);
  String rebase(String path, String from, String to) => to + path.substring(from.length);

  for (var i = 0; i < sources.length; i++) {
    if (job.cancelled) break;
    final src = sources[i];
    final isDir = FileSystemEntity.isDirectorySync(src);
    if (!isDir && !File(src).existsSync()) {
      result.failed++;
      result.failedPath ??= src;
      continue;
    }
    if (isDir && (p.equals(src, dir) || p.isWithin(src, dir))) {
      result.blocked++;
      result.blockedPath ??= src;
      continue;
    }
    if (job.cut && p.equals(p.dirname(src), dir)) {
      result.completedSources.add(src);
      continue;
    }
    var dest = p.join(dir, p.basename(src));
    // What the user chose for each clash, keyed by the path inside [src] ('' is [src] itself).
    final skip = <String>{};
    final names = <String, String>{};

    /// Asks about every clash before anything is written.
    Future<void> resolve(String from, String to, String rel) async {
      if (job.cancelled) return;
      // A cut takes the source away first, so its own entries are not in the way.
      if (job.cut && under(src, to)) return;
      final old = typeOf(to);
      if (old == FileSystemEntityType.notFound) return;
      final fromDir = typeOf(from) == FileSystemEntityType.directory;
      final toDir = old == FileSystemEntityType.directory;
      if (fromDir && toDir) {
        for (final e in Directory(from).listSync(followLinks: false)) {
          final name = p.basename(e.path);
          await resolve(e.path, p.join(to, name), p.join(rel, name));
        }
        return;
      }
      final parent = p.dirname(to);
      final label = p.join(p.basename(src), rel.isEmpty ? null : rel);
      final choice = job.sticky ?? await job.askConflict(from, parent, fromDir, label);
      if (choice.action == ConflictAction.cancel || job.cancelled) {
        job.cancel();
        return;
      }
      if (choice.applyToAll) job.sticky = ConflictChoice(choice.action, applyToAll: true);
      if (choice.action == ConflictAction.replace && fromDir == toDir) return;
      if (choice.action == ConflictAction.keepBoth) {
        // A free name that no other entry coming from the same source folder uses.
        final (stem, ext) = _splitName(p.basename(from), isDir: fromDir);
        var n = 1;
        String name;
        do {
          name = '$stem (${n++})$ext';
        } while (_exists(p.join(parent, name)) || _exists(p.join(p.dirname(from), name)));
        if (utf8Bytes(name) <= maxNameBytes) {
          names[rel] = name;
          return;
        }
        job.onNameTooLong?.call();
      } else if (choice.action == ConflictAction.replace) {
        result.clashed++;
      }
      skip.add(rel);
      result.skipped++;
    }

    if (!job.cut && p.equals(p.dirname(src), dir)) {
      // Pasting into the same folder never asks: the copy gets its own name.
      final copyName = sameFolderCopyName(dir, p.basename(src), isDir: isDir);
      if (copyName == null) {
        job.onNameTooLong?.call();
        result.skipped++;
        continue;
      }
      dest = p.join(dir, copyName);
    } else {
      try {
        await resolve(src, dest, '');
      } catch (_) {
        result.failed++;
        result.failedPath ??= dir;
        continue;
      }
      if (job.cancelled) break;
      if (skip.contains('')) continue;
      final newName = names.remove('');
      if (newName != null) dest = p.join(dir, newName);
    }
    tick(p.basename(src), i + 1, force: true);

    final placed = <(String, String)>[];
    final left = <String>[];
    final copied = <(String, String)>[];
    String? temp;
    try {
      if (job.cut) {
        var from = src;
        // Merging a folder into one that holds it: step it out first, so it never merges into itself.
        // The name is visible, so nothing is hidden if the app is killed here.
        if (isDir && p.isWithin(dest, src)) {
          from = uniqueDest(dir, p.basename(src), isDir: true);
          Directory(src).renameSync(from);
        }
        var renamed = true;
        try {
          place(from, dest, placed, left, '', skip, names);
        } on FileSystemException {
          // Another volume cannot be renamed into: copy below. Anything else is a real failure.
          if (placed.isNotEmpty || from != src) rethrow;
          renamed = false;
        } finally {
          // Report every entry under its original path, and put back what could not be merged.
          for (var k = 0; k < placed.length; k++) {
            placed[k] = (rebase(placed[k].$1, from, src), placed[k].$2);
          }
          result.moved.addAll(placed);
          if (from != src && typeOf(from) != FileSystemEntityType.notFound && !_exists(src)) {
            Directory(p.dirname(src)).createSync(recursive: true);
            Directory(from).renameSync(src);
          }
        }
        if (renamed) {
          done += totals[src] ?? 0;
          if (left.isEmpty) result.completedSources.add(src);
          tick(p.basename(src), i + 1, force: true);
          continue;
        }
      }

      // Copy to a temporary name, and touch the destination only once the copy is complete.
      temp = p.join(dir, '.vp_paste_${DateTime.now().microsecondsSinceEpoch}_${serial++}');
      if (isDir) {
        await copyDir(Directory(src), temp, i + 1, copied, '', skip);
      } else {
        await copyFile(File(src), temp, i + 1, copied);
      }
      if (job.cancelled) throw const _Cancel();
      // Skipped entries were never copied; [names] still applies inside the temporary copy.
      place(temp, dest, placed, left, '', skip, names);
      final arrived = <(String, String)>[];
      for (final (from, to) in copied) {
        if (left.any((l) => under(l, to))) continue;
        for (final (a, b) in placed) {
          if (under(a, to)) {
            arrived.add((from, rebase(to, a, b)));
            break;
          }
        }
      }
      result.copiedFiles.addAll(arrived);
      if (job.cut) {
        // Delete exactly what arrived, then the folders that are now empty.
        for (final (from, _) in arrived) {
          try {
            File(from).deleteSync();
          } catch (_) {}
        }
        if (isDir) _removeEmptyDirs(Directory(src));
        result.moved.addAll(arrived);
      }
      if (left.isEmpty && skip.isEmpty) result.completedSources.add(src);
    } on _Cancel {
      break;
    } catch (_) {
      result.failed++;
      result.failedPath ??= dir;
    } finally {
      if (temp != null) discard(temp);
    }
  }
  result.cancelled = job.cancelled;
  tick('', sources.length, force: true);
  return result;
}

void _removeEmptyDirs(Directory dir) {
  try {
    for (final e in dir.listSync(followLinks: false)) {
      if (e is Directory) _removeEmptyDirs(e);
    }
    dir.deleteSync();
  } catch (_) {}
}
