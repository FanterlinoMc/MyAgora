import 'dart:async';

import 'package:flutter/material.dart';

/// A small, self-contained widget that shows elapsed time since [start]
/// and updates every second. Color changes based on minutes elapsed.
class TimerBadge extends StatefulWidget {
  final DateTime start;
  final EdgeInsetsGeometry padding;

  const TimerBadge(
      {super.key,
      required this.start,
      this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4)});

  @override
  State<TimerBadge> createState() => _TimerBadgeState();
}

class _TimerBadgeState extends State<TimerBadge> {
  late Timer _timer;
  late Duration _elapsed;

  @override
  void initState() {
    super.initState();
    _elapsed = DateTime.now().difference(widget.start);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final updated = DateTime.now().difference(widget.start);
      if (mounted) setState(() => _elapsed = updated);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Color _colorForElapsed(BuildContext context) {
    final minutes = _elapsed.inMinutes;
    if (minutes >= 10) return Colors.red;
    if (minutes >= 5) return Colors.orange;
    return Colors.green;
  }

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${d.inHours > 0 ? '${d.inHours}:' : ''}$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorForElapsed(context);
    return Container(
      padding: widget.padding,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            _format(_elapsed),
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
