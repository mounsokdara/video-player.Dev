import 'dart:convert';
import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

import 'package:video_player_app/core/models.dart';

enum LayoutMode { list, grid }

enum SortBy { name, date, size, duration, folder }

enum PlayMode { order, loopAll, repeatOne, shuffle, noAutoplay }

enum ScreenMode {
  fit,
  zoomed,
  original,
  stretch,
  ratio16_9,
  ratio4_3,
  ratio21_9,
  ratio2_35_1,
  ratio1_1,
  ratio9_16,
}

enum RotationMode { none, sensor, autoVideo, lockLandscape, lockPortrait, lockLandscapeLeft, lockPortraitUpsideDown }

class AppSettings {
  bool scanOnStart = true;
  bool autoRefresh = true;
  bool confirmDelete = true;
  bool showHiddenFolders = false;
  bool skipNomedia = true;
  bool resumePlayback = true;
  bool autoPlayNext = true;
  PlayMode playMode = PlayMode.order;
  double speed = 1.0;
  bool pitchShift = false;
  bool longPress2x = true;
  bool longPressVibration = true;
  bool doubleTapSeek = true;
  int doubleTapSeekSeconds = 10;
  bool pinchZoom = true;
  bool exclusiveGestures = true;
  ScreenMode screenMode = ScreenMode.fit;
  RotationMode rotation = RotationMode.sensor;
  bool rememberBackgroundPlay = false;
  bool backgroundPlay = false;
  bool pictureInPicture = true;
  bool alwaysHideNav = false;
  bool barsFollowController = true;
  bool mirror = false;
  bool invert = false;
  bool nightMode = false;
  bool extraDim = false;
  double contrast = 1.0;
  double saturation = 1.0;
  double gamma = 1.0;
  double hue = 0.0;
  double audioBalanceLeft = 1.0;
  double audioBalanceRight = 1.0;
  bool bassBoost = false;
  bool surround = false;
  List<int> eqBands = List.filled(10, 0);
  String eqPreset = 'Flat';
  ThemeMode themeMode = ThemeMode.system;
  bool dynamicColor = true;
  Color? seedColor;
  bool highContrast = false;
  bool grayscale = false;
  bool reduceMotion = false;
  bool largeControls = false;
  bool boldText = false;
  bool focusHighlight = false;
  double interfaceScale = 1.0;
  bool hapticFeedback = true;
  bool debugLog = false;
  bool videoLogOverlay = false;
  bool videoLogShowState = true;
  bool videoLogShowMedia = true;
  bool videoLogShowRender = true;
  bool videoLogShowDecoder = true;
  bool videoLogShowTiming = true;
  bool logPlayerEvents = true;
  bool logGestureEvents = false;
  bool logLifecycleEvents = false;
  bool showUnsupportedFiles = false;
  List<String> hiddenTabs = [];
  Set<String> bookmarks = {};
  Set<String> pinned = {};

  static const tabIds = <String>['videos', 'folders', 'settings'];

  static const tabLabels = <String, String>{
    'videos': 'Videos',
    'folders': 'Folders',
    'settings': 'More',
  };

  List<String> get visibleTabs {
    final vis = tabIds.where((t) => !hiddenTabs.contains(t)).toList();
    return vis.isEmpty ? ['videos'] : vis;
  }

  bool hideTab(String id, bool hide) {
    if (!tabIds.contains(id)) return false;
    if (hide) {
      final remaining = tabIds.where((t) => t != id && !hiddenTabs.contains(t)).length;
      if (remaining == 0) return false;
      if (!hiddenTabs.contains(id)) hiddenTabs = [...hiddenTabs, id];
    } else {
      hiddenTabs = hiddenTabs.where((t) => t != id).toList();
    }
    return true;
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    scanOnStart = p.getBool('scanOnStart') ?? true;
    autoRefresh = p.getBool('autoRefresh') ?? true;
    confirmDelete = p.getBool('confirmDelete') ?? true;
    showHiddenFolders = p.getBool('showHiddenFolders') ?? false;
    skipNomedia = p.getBool('skipNomedia') ?? true;
    resumePlayback = p.getBool('resumePlayback') ?? true;
    autoPlayNext = p.getBool('autoPlayNext') ?? true;
    playMode = PlayMode.values[p.getInt('playMode') ?? 0];
    speed = p.getDouble('speed') ?? 1.0;
    pitchShift = p.getBool('pitchShift') ?? false;
    longPress2x = p.getBool('longPress2x') ?? true;
    longPressVibration = p.getBool('longPressVibration') ?? true;
    doubleTapSeek = p.getBool('doubleTapSeek') ?? true;
    doubleTapSeekSeconds = p.getInt('doubleTapSeekSeconds') ?? 10;
    pinchZoom = p.getBool('pinchZoom') ?? true;
    exclusiveGestures = p.getBool('exclusiveGestures') ?? true;
    screenMode = ScreenMode.values[p.getInt('screenMode') ?? 0];
    rotation = RotationMode.values[p.getInt('rotation') ?? 1];
    rememberBackgroundPlay = p.getBool('rememberBackgroundPlay') ?? false;
    backgroundPlay = p.getBool('backgroundPlay') ?? false;
    pictureInPicture = p.getBool('pictureInPicture') ?? true;
    alwaysHideNav = p.getBool('alwaysHideNav') ?? false;
    barsFollowController = p.getBool('barsFollowController') ?? true;
    mirror = p.getBool('mirror') ?? false;
    invert = p.getBool('invert') ?? false;
    nightMode = p.getBool('nightMode') ?? false;
    extraDim = p.getBool('extraDim') ?? false;
    contrast = p.getDouble('contrast') ?? 1.0;
    saturation = p.getDouble('saturation') ?? 1.0;
    gamma = p.getDouble('gamma') ?? 1.0;
    hue = p.getDouble('hue') ?? 0.0;
    audioBalanceLeft = p.getDouble('audioBalanceLeft') ?? 1.0;
    audioBalanceRight = p.getDouble('audioBalanceRight') ?? 1.0;
    bassBoost = p.getBool('bassBoost') ?? false;
    surround = p.getBool('surround') ?? false;
    final bands = p.getStringList('eqBands');
    if (bands != null && bands.length == 10) {
      eqBands = bands.map(int.parse).toList();
    }
    eqPreset = p.getString('eqPreset') ?? 'Flat';
    final tm = p.getInt('themeMode');
    themeMode = tm == null ? ThemeMode.system : ThemeMode.values[tm.clamp(0, 2)];
    dynamicColor = p.getBool('dynamicColor') ?? true;
    final seed = p.getInt('seedColor');
    seedColor = seed == null ? null : Color(seed);
    highContrast = p.getBool('highContrast') ?? false;
    grayscale = p.getBool('grayscale') ?? false;
    reduceMotion = p.getBool('reduceMotion') ?? false;
    largeControls = p.getBool('largeControls') ?? false;
    boldText = p.getBool('boldText') ?? false;
    focusHighlight = p.getBool('focusHighlight') ?? false;
    interfaceScale = p.getDouble('interfaceScale') ?? 1.0;
    hapticFeedback = p.getBool('hapticFeedback') ?? true;
    debugLog = p.getBool('debugLog') ?? false;
    videoLogOverlay = p.getBool('videoLogOverlay') ?? false;
    videoLogShowState = p.getBool('videoLogShowState') ?? true;
    videoLogShowMedia = p.getBool('videoLogShowMedia') ?? true;
    videoLogShowRender = p.getBool('videoLogShowRender') ?? true;
    videoLogShowDecoder = p.getBool('videoLogShowDecoder') ?? true;
    videoLogShowTiming = p.getBool('videoLogShowTiming') ?? true;
    logPlayerEvents = p.getBool('logPlayerEvents') ?? true;
    logGestureEvents = p.getBool('logGestureEvents') ?? false;
    logLifecycleEvents = p.getBool('logLifecycleEvents') ?? false;
    showUnsupportedFiles = p.getBool('showUnsupportedFiles') ?? false;
    hiddenTabs = List<String>.from(p.getStringList('hiddenTabs') ?? const []);
    hiddenTabs.removeWhere((t) => !tabIds.contains(t));
    if (hiddenTabs.length >= tabIds.length) {
      hiddenTabs = hiddenTabs.take(tabIds.length - 1).toList();
    }
    bookmarks = (p.getStringList('bookmarks') ?? const []).toSet();
    pinned = (p.getStringList('pinned') ?? const []).toSet();
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('scanOnStart', scanOnStart);
    await p.setBool('autoRefresh', autoRefresh);
    await p.setBool('confirmDelete', confirmDelete);
    await p.setBool('showHiddenFolders', showHiddenFolders);
    await p.setBool('skipNomedia', skipNomedia);
    await p.setBool('resumePlayback', resumePlayback);
    await p.setBool('autoPlayNext', autoPlayNext);
    await p.setInt('playMode', playMode.index);
    await p.setDouble('speed', speed);
    await p.setBool('pitchShift', pitchShift);
    await p.setBool('longPress2x', longPress2x);
    await p.setBool('longPressVibration', longPressVibration);
    await p.setBool('doubleTapSeek', doubleTapSeek);
    await p.setInt('doubleTapSeekSeconds', doubleTapSeekSeconds);
    await p.setBool('pinchZoom', pinchZoom);
    await p.setBool('exclusiveGestures', exclusiveGestures);
    await p.setInt('screenMode', screenMode.index);
    await p.setInt('rotation', rotation.index);
    await p.setBool('rememberBackgroundPlay', rememberBackgroundPlay);
    await p.setBool('backgroundPlay', backgroundPlay);
    await p.setBool('pictureInPicture', pictureInPicture);
    await p.setBool('alwaysHideNav', alwaysHideNav);
    await p.setBool('barsFollowController', barsFollowController);
    await p.setBool('mirror', mirror);
    await p.setBool('invert', invert);
    await p.setBool('nightMode', nightMode);
    await p.setBool('extraDim', extraDim);
    await p.setDouble('contrast', contrast);
    await p.setDouble('saturation', saturation);
    await p.setDouble('gamma', gamma);
    await p.setDouble('hue', hue);
    await p.setDouble('audioBalanceLeft', audioBalanceLeft);
    await p.setDouble('audioBalanceRight', audioBalanceRight);
    await p.setBool('bassBoost', bassBoost);
    await p.setBool('surround', surround);
    await p.setStringList('eqBands', eqBands.map((e) => e.toString()).toList());
    await p.setString('eqPreset', eqPreset);
    await p.setInt('themeMode', themeMode.index);
    await p.setBool('dynamicColor', dynamicColor);
    if (seedColor != null) {
      await p.setInt('seedColor', seedColor!.value);
    } else {
      await p.remove('seedColor');
    }
    await p.setBool('highContrast', highContrast);
    await p.setBool('grayscale', grayscale);
    await p.setBool('reduceMotion', reduceMotion);
    await p.setBool('largeControls', largeControls);
    await p.setBool('boldText', boldText);
    await p.setBool('focusHighlight', focusHighlight);
    await p.setDouble('interfaceScale', interfaceScale);
    await p.setBool('hapticFeedback', hapticFeedback);
    await p.setBool('debugLog', debugLog);
    await p.setBool('videoLogOverlay', videoLogOverlay);
    await p.setBool('videoLogShowState', videoLogShowState);
    await p.setBool('videoLogShowMedia', videoLogShowMedia);
    await p.setBool('videoLogShowRender', videoLogShowRender);
    await p.setBool('videoLogShowDecoder', videoLogShowDecoder);
    await p.setBool('videoLogShowTiming', videoLogShowTiming);
    await p.setBool('logPlayerEvents', logPlayerEvents);
    await p.setBool('logGestureEvents', logGestureEvents);
    await p.setBool('logLifecycleEvents', logLifecycleEvents);
    await p.setBool('showUnsupportedFiles', showUnsupportedFiles);
    await p.setStringList('hiddenTabs', hiddenTabs);
    await p.setStringList('bookmarks', bookmarks.toList());
    await p.setStringList('pinned', pinned.toList());
  }

  void setEqBands(List<int> bands) {
    if (bands.length == 10) eqBands = List<int>.from(bands);
  }
}

final appSettings = AppSettings();
