import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme/app_theme.dart';
import 'glass_container.dart';

class SensorCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final String iconEmoji; // Use emoji as bulletproof fallback
  final Color statusColor;
  final List<double>? history;

  const SensorCard({
    super.key,
    required this.title,
    required this.value,
    required this.unit,
    required this.iconEmoji,
    required this.statusColor,
    this.history,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 500;

    return GlassContainer(
      glowColor: statusColor.withOpacity(0.5),
      borderColor: statusColor.withOpacity(0.5),
      padding: EdgeInsets.symmetric(vertical: isMobile ? 8 : 16, horizontal: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Using emoji as a bulletproof icon fallback for web
          Text(
            iconEmoji,
            style: TextStyle(fontSize: isMobile ? 24 : 32),
          ),
          SizedBox(height: isMobile ? 4 : 12),
          Text(
            title,
            style: TextStyle(
              color: Colors.white70,
              fontSize: isMobile ? 12 : 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: isMobile ? 4 : 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isMobile ? 20 : 24,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      blurRadius: 10,
                      color: statusColor,
                      offset: const Offset(0, 0),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: isMobile ? 12 : 14,
                ),
              ),
            ],
          ),
          if (history != null && history!.isNotEmpty) ...[
            SizedBox(height: isMobile ? 8 : 16),
            SizedBox(
              height: isMobile ? 30 : 40,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  minX: 0,
                  maxX: 19,
                  lineBarsData: [
                    LineChartBarData(
                      spots: history!.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
                      isCurved: true,
                      color: statusColor,
                      barWidth: 2,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: statusColor.withOpacity(0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
