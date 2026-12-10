import 'package:flutter/material.dart';

import 'package:video_player_app/core/models.dart';
import 'package:video_player_app/mini/mini_chrome.dart';
import 'package:video_player_app/mini/mini_geom.dart';

/// Preview of a mini player style for the settings list. It draws the same
/// card widgets the player uses, at their real size on a phone-sized screen,
/// then scales the whole screen down.
class MiniStylePreview extends StatelessWidget {
  const MiniStylePreview({super.key, required this.style});

  final MiniPlayerStyle style;

  static const _screenW = 360.0;
  static const _screenH = 640.0;
  static const _navH = 80.0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Container(
        width: 96,
        height: 170,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: FittedBox(
            fit: BoxFit.fill,
            child: SizedBox(
              width: _screenW,
              height: _screenH,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  size: const Size(_screenW, _screenH),
                  padding: EdgeInsets.zero,
                  viewPadding: EdgeInsets.zero,
                  viewInsets: EdgeInsets.zero,
                ),
                child: _Screen(style: style),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Screen extends StatelessWidget {
  const _Screen({required this.style});

  final MiniPlayerStyle style;

  static const _title = 'Holiday clip.mp4';
  static const _channel = 'Movies';

  Widget _row(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          Container(
            width: 110,
            height: 62,
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 12, color: cs.outline.withValues(alpha: 0.35)),
                const SizedBox(height: 8),
                Container(height: 10, width: 90, color: cs.outline.withValues(alpha: 0.2)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _frame({List<Widget> over = const []}) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2B3A55), Color(0xFF6B4E8F)],
              ),
            ),
          ),
          ...over,
          const Align(alignment: Alignment.bottomCenter, child: MiniProgressLine(value: 0.35)),
        ],
      ),
    );
  }

  Widget _card(ColorScheme cs, Widget body) {
    return Positioned(
      right: 14,
      bottom: MiniStylePreview._navH + 14,
      width: 194,
      child: Material(
        color: cs.surface,
        elevation: 4,
        borderRadius: BorderRadius.circular(MiniGeom.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: body,
      ),
    );
  }

  Widget _mini(ColorScheme cs) {
    void noop() {}
    switch (style) {
      case MiniPlayerStyle.floating:
        return _card(
          cs,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _frame(),
              MiniTitleBar(title: _title, channel: _channel, playing: true, onPlay: noop, onClose: noop),
            ],
          ),
        );
      case MiniPlayerStyle.controlCard:
        return _card(
          cs,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _frame(
                over: [
                  Positioned(right: 4, top: 4, child: MiniRoundButton(icon: Icons.close_rounded, onTap: noop)),
                ],
              ),
              MiniTransportBar(playing: true, onBack: noop, onPlay: noop, onForward: noop),
            ],
          ),
        );
      case MiniPlayerStyle.tapOverlay:
        return _card(
          cs,
          _frame(
            over: [
              const ColoredBox(color: Color(0x99000000)),
              Positioned(left: 4, top: 4, child: MiniRoundButton(icon: Icons.open_in_full_rounded, onTap: noop)),
              Positioned(right: 4, top: 4, child: MiniRoundButton(icon: Icons.close_rounded, onTap: noop)),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MiniRoundButton(icon: Icons.replay_10_rounded, onTap: noop),
                    const SizedBox(width: 10),
                    MiniRoundButton(icon: Icons.pause_rounded, size: 40, iconSize: 26, onTap: noop),
                    const SizedBox(width: 10),
                    MiniRoundButton(icon: Icons.forward_10_rounded, onTap: noop),
                  ],
                ),
              ),
            ],
          ),
        );
      case MiniPlayerStyle.cornerCard:
        return _card(
          cs,
          _frame(
            over: [
              Positioned(left: 4, top: 4, child: MiniRoundButton(icon: Icons.pause_rounded, onTap: noop)),
              Positioned(right: 4, top: 4, child: MiniRoundButton(icon: Icons.close_rounded, onTap: noop)),
            ],
          ),
        );
      case MiniPlayerStyle.docked:
        return Positioned(
          left: 0,
          right: 0,
          bottom: MiniStylePreview._navH,
          height: MiniGeom.dockH,
          child: ColoredBox(
            color: cs.surface,
            child: Stack(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: (MiniGeom.dockH - 2) * 16 / 9,
                      height: MiniGeom.dockH - 2,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF2B3A55), Color(0xFF6B4E8F)],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.onSurface)),
                          Text(_channel, maxLines: 1, style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.7))),
                        ],
                      ),
                    ),
                    Icon(Icons.play_arrow, color: cs.onSurface),
                    const SizedBox(width: 12),
                    Icon(Icons.close, size: 22, color: cs.onSurface),
                    const SizedBox(width: 12),
                  ],
                ),
                const Align(alignment: Alignment.bottomCenter, child: MiniProgressLine(value: 0.35)),
              ],
            ),
          ),
        );
      case MiniPlayerStyle.pillDock:
        return Positioned(
          left: MiniGeom.pillSide,
          right: MiniGeom.pillSide,
          bottom: MiniStylePreview._navH + MiniGeom.pillGap,
          height: MiniGeom.pillH,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(MiniGeom.pillH / 2),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF2B3A55), Color(0xFF6B4E8F)],
                    ),
                  ),
                ),
                const DecoratedBox(decoration: miniPillScrim),
                Padding(
                  padding: const EdgeInsets.only(left: 20, right: 12),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                            Text(_channel, maxLines: 1, style: TextStyle(fontSize: 12, color: Color(0xB3FFFFFF))),
                          ],
                        ),
                      ),
                      MiniRoundButton(icon: Icons.pause, size: 36, iconSize: 22, color: const Color(0x40FFFFFF), onTap: noop),
                      const SizedBox(width: 6),
                      MiniRoundButton(icon: Icons.close, size: 36, iconSize: 20, color: const Color(0x40FFFFFF), onTap: noop),
                    ],
                  ),
                ),
                const Align(alignment: Alignment.bottomCenter, child: MiniProgressLine(value: 0.35)),
              ],
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: cs.surface)),
        const Positioned(
          left: 16,
          top: 36,
          child: Text('Videos', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 96,
          child: Column(children: [_row(cs), _row(cs), _row(cs), _row(cs)]),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: MiniStylePreview._navH,
          child: const NavigationBar(
            height: MiniStylePreview._navH,
            selectedIndex: 0,
            destinations: [
              NavigationDestination(icon: Icon(Icons.play_circle_outline), selectedIcon: Icon(Icons.play_circle), label: 'Videos'),
              NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: 'Folders'),
              NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
            ],
          ),
        ),
        _mini(cs),
      ],
    );
  }
}
