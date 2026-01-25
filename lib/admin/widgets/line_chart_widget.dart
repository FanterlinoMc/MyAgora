// lib/admin/widgets/line_chart_widget.dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class SimpleLineChart extends StatelessWidget {
  final List<MapEntry<DateTime, num>> points; // sorted
  final double height;
  const SimpleLineChart({super.key, required this.points, this.height = 220});

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox(height: 220, child: Center(child: Text('No data')));
    final minX = 0.0;
    final maxX = (points.length - 1).toDouble();
    final spots = <FlSpot>[];
    for (var i = 0; i < points.length; i++) {
      spots.add(FlSpot(i.toDouble(), points[i].value.toDouble()));
    }
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          titlesData: const FlTitlesData(show: false),
          minX: minX, maxX: maxX,
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          lineBarsData: [
            LineChartBarData(spots: spots, color: Theme.of(context).colorScheme.primary, isCurved: true, dotData: const FlDotData(show: false)),
          ],
        ),
      ),
    );
  }
}
