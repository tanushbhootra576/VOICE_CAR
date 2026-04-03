import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/robot_provider.dart';
import '../theme/app_theme.dart';
import 'glass_container.dart';

class AlertHistoryPanel extends StatelessWidget {
  const AlertHistoryPanel({super.key});

  String _formatTime(DateTime time) {
    return "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:${time.second.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RobotProvider>();
    final history = provider.alertHistory;

    return GlassContainer(
      borderColor: Colors.white10,
      glowColor: Colors.transparent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.history, color: Colors.white54, size: 20),
              SizedBox(width: 8),
              Text(
                "ALERT HISTORY",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (history.isEmpty)
             const Center(
               child: Padding(
                 padding: EdgeInsets.all(16.0),
                 child: Text("No recent alerts.", style: TextStyle(color: Colors.white54)),
               ),
             )
          else
             ListView.builder(
               shrinkWrap: true,
               physics: const NeverScrollableScrollPhysics(),
               itemCount: history.length > 5 ? 5 : history.length, // Show up to 5
               itemBuilder: (context, index) {
                 final alert = history[index];
                 final color = alert.level == SafetyStatus.danger ? AppTheme.dangerRed : AppTheme.warningYellow;
                 
                 return Padding(
                   padding: const EdgeInsets.only(bottom: 8.0),
                   child: Row(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                       Text(
                         _formatTime(alert.time),
                         style: const TextStyle(color: Colors.white54, fontSize: 12),
                       ),
                       const SizedBox(width: 12),
                       Expanded(
                         child: Text(
                           alert.message,
                           style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w500),
                         ),
                       ),
                     ],
                   ),
                 );
               },
             ),
        ],
      ),
    );
  }
}
