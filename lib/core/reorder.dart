import 'package:flutter/material.dart';

Widget reorderDragHandle(int index, {Color? color}) {
  return ReorderableDragStartListener(
    index: index,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Icon(Icons.drag_handle, color: color),
    ),
  );
}

Widget reorderProxyDecorator(Widget child, int index, Animation<double> animation) {
  return AnimatedBuilder(
    animation: animation,
    builder: (context, child) {
      final t = Curves.easeInOut.transform(animation.value);
      return Material(
        elevation: 2 + 6 * t,
        borderRadius: BorderRadius.circular(12),
        shadowColor: Colors.black.withValues(alpha: 0.35),
        color: Theme.of(context).colorScheme.surfaceContainerHigh.withValues(alpha: 0.98),
        child: child,
      );
    },
    child: child,
  );
}
