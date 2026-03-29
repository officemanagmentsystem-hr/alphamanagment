import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class ChartsSection extends StatelessWidget {
  const ChartsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20)],
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _MiniStat("TOTAL CALLS", "1.2K"),
              _MiniStat("AVG TIME", "3.5 MIN"),
              _MiniStat("RESOLVED", "92%"),
            ],
          ),
          const Divider(height: 50),
          const Text("CALL VOLUME TRENDS", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: LineChart(_chartData()),
          ),
        ],
      ),
    );
  }

  LineChartData _chartData() {
    return LineChartData(
      gridData: const FlGridData(show: false),
      titlesData: const FlTitlesData(show: false),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: const [FlSpot(0, 1), FlSpot(2, 3), FlSpot(4, 2), FlSpot(6, 4.5), FlSpot(8, 3.8), FlSpot(10, 5)],
          isCurved: true,
          color: Colors.blueAccent,
          barWidth: 3,
          belowBarData: BarAreaData(show: true, color: Colors.blueAccent.withOpacity(0.1)),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label, val;
  const _MiniStat(this.label, this.val);
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
        Text(val, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      ],
    );
  }
}