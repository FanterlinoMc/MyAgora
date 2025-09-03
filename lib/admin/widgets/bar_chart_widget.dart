
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class SimpleBarChart extends StatelessWidget {
  final Map<String, num> data;
  final double height;
  const SimpleBarChart({super.key, required this.data, this.height = 220});

  @override
  Widget build(BuildContext context) {
    final entries = data.entries.toList();
    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                        i >= 0 && i < entries.length ? entries[i].key : '',
                        style: const TextStyle(fontSize: 10)),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(entries.length, (i) {
            return BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                  toY: entries[i].value.toDouble(),
                  color: Theme.of(context).colorScheme.primary)
            ]);
          }),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }
}
