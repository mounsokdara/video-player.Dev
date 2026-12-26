import 'package:flutter/material.dart';

import 'package:video_player_app/settings/settings.dart';

/// Pulses every [SkeletonBox] under it. Stays still when motion is reduced.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child});
  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (appSettings.reduceMotion || MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: FadeTransition(opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse), child: widget.child),
      );
}

/// One grey placeholder block. Without a size it fills its parent.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height, this.radius = 8, this.color});
  final double? width;
  final double? height;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color ?? Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}

/// Placeholder for a video frame that has not arrived yet. Sits on black.
class VideoSkeleton extends StatelessWidget {
  const VideoSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Skeleton(
        child: SizedBox.expand(child: SkeletonBox(radius: 0, color: Color(0xFF2B2B30))),
      );
}

/// Placeholder for a titled card of text, such as one release in the changelog.
class CardSkeleton extends StatelessWidget {
  const CardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget line(double part, {double height = 12}) => FractionallySizedBox(
          widthFactor: part,
          child: Padding(padding: const EdgeInsets.only(bottom: 10), child: SkeletonBox(height: height)),
        );
    return Skeleton(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [line(0.5, height: 18), line(0.25), line(0.95), line(0.8), line(0.9), line(0.6)],
        ),
      ),
    );
  }
}

/// Placeholder for a file name and, with [lines] set to 2, the folder name under it.
class LabelSkeleton extends StatelessWidget {
  const LabelSkeleton({super.key, this.lines = 2, this.color});
  final int lines;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    Widget line(double part, double height) => FractionallySizedBox(
          widthFactor: part,
          child: SkeletonBox(height: height, radius: 4, color: color),
        );
    return Skeleton(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [line(0.8, 10), if (lines > 1) ...[const SizedBox(height: 6), line(0.5, 8)]],
      ),
    );
  }
}
