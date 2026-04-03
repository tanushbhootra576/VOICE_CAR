import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../providers/robot_provider.dart';
import '../theme/app_theme.dart';
import 'glass_container.dart';

class VoiceControlPanel extends StatefulWidget {
  const VoiceControlPanel({super.key});

  @override
  State<VoiceControlPanel> createState() => _VoiceControlPanelState();
}

class _VoiceControlPanelState extends State<VoiceControlPanel> {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _text = "Tap the mic and speak a command";
  String _lastRecognizedCommand = "";

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
  }

  void _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) {
          if (val == 'done' || val == 'notListening') {
            setState(() => _isListening = false);
            _processCommand(_lastRecognizedCommand);
          }
        },
        onError: (val) => debugPrint('onError: $val'),
      );
      if (available) {
        setState(() {
          _isListening = true;
          _text = "Listening...";
          _lastRecognizedCommand = "";
        });
        _speech.listen(
          onResult: (val) => setState(() {
            _text = val.recognizedWords;
            _lastRecognizedCommand = val.recognizedWords;
          }),
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  void _processCommand(String text) async {
    if (text.isEmpty) return;
    String cmd = text.toLowerCase();
    final provider = context.read<RobotProvider>();

    String mappedCommand = "";
    if (cmd.contains("forward") || cmd.contains("go")) {
      mappedCommand = "forward";
    } else if (cmd.contains("back")) {
      mappedCommand = "back";
    } else if (cmd.contains("left")) {
      mappedCommand = "left";
    } else if (cmd.contains("right")) {
      mappedCommand = "right";
    } else if (cmd.contains("stop")) {
      mappedCommand = "stop";
    }

    if (mappedCommand.isEmpty) {
      setState(() {
         _text = "Command not recognized.";
      });
      return;
    }

    setState(() {
      _text = "Sending: ${mappedCommand.toUpperCase()}...";
    });

    // Short delay to let the user read the confirmation
    await Future.delayed(const Duration(milliseconds: 600));
    
    provider.sendCommand(mappedCommand);
    
    // Auto stop after sending command in voice mode unless it's a stop command itself
    if (mappedCommand != 'stop') {
        _delayedStop(provider);
    }
  }

  void _delayedStop(RobotProvider provider) {
     Future.delayed(const Duration(seconds: 2), () {
         provider.sendCommand('stop');
     });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: _listen,
          child: Container(
             padding: const EdgeInsets.all(20),
             decoration: AppTheme.glowDecoration(
                color: _isListening ? AppTheme.warningYellow : AppTheme.neonPurple,
                isCircle: true
             ),
             child: Icon(
                _isListening ? Icons.mic : Icons.mic_none,
                size: 48,
                color: _isListening ? AppTheme.warningYellow : AppTheme.neonPurple,
             ),
          ),
        ),
        const SizedBox(height: 24),
        GlassContainer(
          width: double.infinity,
          borderColor: AppTheme.neonPurple.withValues(alpha: 0.5),
          child: Text(
            _text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
