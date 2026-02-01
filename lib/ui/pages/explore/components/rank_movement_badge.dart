import 'package:flutter/material.dart';

class RankMovementBadge extends StatelessWidget {
  final int delta; // positive => up, negative => down, 0 => neutral
  const RankMovementBadge({required this.delta, super.key});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Widget child;
    if (delta > 0) {
      bg = Colors.green;
      child = Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.arrow_upward, size: 12, color: Colors.white)
        ],
      );
    } else if (delta < 0) {
      bg = Colors.red;
      child = Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.arrow_downward, size: 12, color: Colors.white)
        ],
      );
    } else {
      bg = Colors.grey;
      child =
          const Icon(Icons.fiber_manual_record, size: 10, color: Colors.white);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: DefaultTextStyle(
          style: const TextStyle(color: Colors.white, fontSize: 12),
          child: child),
    );
  }
}
