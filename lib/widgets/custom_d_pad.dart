import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/robot_provider.dart';
import '../theme/app_theme.dart';

class CustomDPad extends StatelessWidget {
  const CustomDPad({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _DPadButton(iconEmoji: "⬆️", command: 'forward'),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const _DPadButton(iconEmoji: "⬅️", command: 'left'),
            const SizedBox(width: 80), // Space for center
            const _DPadButton(iconEmoji: "➡️", command: 'right'),
          ],
        ),
        const SizedBox(height: 16),
        const _DPadButton(iconEmoji: "⬇️", command: 'back'),
      ],
    );
  }
}

class _DPadButton extends StatefulWidget {
  final String iconEmoji;
  final String command;
  const _DPadButton({required this.iconEmoji, required this.command});

  @override
  State<_DPadButton> createState() => __DPadButtonState();
}

class __DPadButtonState extends State<_DPadButton> {
  bool _isPressed = false;

  void _onTapDown(dynamic _) {
    HapticFeedback.lightImpact();
    setState(() => _isPressed = true);
    context.read<RobotProvider>().sendCommand(widget.command);
  }

  void _onTapUp(dynamic _) {
    setState(() => _isPressed = false);
    context.read<RobotProvider>().sendCommand('stop');
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: () => _onTapUp(null),
      child: AnimatedScale(
        scale: _isPressed ? 0.9 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: 60,
          height: 60,
          decoration: AppTheme.glowDecoration(color: AppTheme.neonBlue, isCircle: true),
          child: Center(
            child: Text(
              widget.iconEmoji,
              style: const TextStyle(fontSize: 28),
            ),
          ),
        ),
      ),
    );
  }
}
