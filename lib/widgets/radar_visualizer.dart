import 'package:flutter/material.dart';
import 'dart:math';
import '../theme/app_theme.dart';

class RadarVisualizer extends StatefulWidget {
  final double distance;
  final Color statusColor;

  const RadarVisualizer({
    super.key,
    required this.distance,
    required this.statusColor,
  });

  @override
  State<RadarVisualizer> createState() => _RadarVisualizerState();
}

class _RadarVisualizerState extends State<RadarVisualizer> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
       vsync: this,
       duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      height: 150,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.02),
        border: Border.all(color: widget.statusColor.withValues(alpha: 0.3), width: 1),
        boxShadow: [
           BoxShadow(
              color: widget.statusColor.withValues(alpha: 0.2),
              blurRadius: 20,
              spreadRadius: 5,
           )
        ]
      ),
      child: Stack(
         alignment: Alignment.center,
         children: [
           // Concentric circles
           for (int i = 1; i <= 3; i++)
             Container(
               width: 150 * (i / 3),
               height: 150 * (i / 3),
               decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: widget.statusColor.withValues(alpha: 0.15), width: 1),
               ),
             ),
           // Sweeping arm
           AnimatedBuilder(
             animation: _controller,
             builder: (context, child) {
               return Transform.rotate(
                 angle: _controller.value * 2 * pi,
                 child: Container(
                   width: 150,
                   height: 150,
                   decoration: BoxDecoration(
                     shape: BoxShape.circle,
                     gradient: SweepGradient(
                       colors: [
                         widget.statusColor.withValues(alpha: 0.0),
                         widget.statusColor.withValues(alpha: 0.1),
                         widget.statusColor.withValues(alpha: 0.6),
                       ],
                       stops: const [0.0, 0.8, 1.0],
                     ),
                   ),
                 ),
               );
             },
           ),
           // Distance text in center
           Container(
             decoration: BoxDecoration(
               color: AppTheme.backgroundDark,
               shape: BoxShape.circle,
             ),
             padding: const EdgeInsets.all(12),
             child: Text(
               "${widget.distance.toStringAsFixed(0)} cm",
               style: TextStyle(
                 color: widget.statusColor,
                 fontWeight: FontWeight.bold,
                 fontSize: 16,
               ),
             ),
           ),
         ],
      ),
    );
  }
}
