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

