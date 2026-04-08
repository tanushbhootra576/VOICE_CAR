import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/robot_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/sensor_card.dart';
import '../widgets/custom_d_pad.dart';
import '../widgets/voice_control_panel.dart';
import '../widgets/emergency_stop_button.dart';
import '../widgets/radar_visualizer.dart';
import '../widgets/map_viewer.dart';
// Smart Rescue Bot Dashboard - Main Interface
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  int _controlMode = 0; // 0 = Manual, 1 = Voice

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RobotProvider>().connect();
    });
  }

  Widget _buildTopBar(RobotProvider provider) {
    String status = "DISCONNECTED";
    Color statusColor = Colors.grey;
    if (provider.connectionStatus == RobotStatus.connected) {
      status = "CONNECTED";
      statusColor = AppTheme.safeGreen;
    } else if (provider.connectionStatus == RobotStatus.connecting) {
      status = "CONNECTING...";
      statusColor = AppTheme.warningYellow;
    } else if (provider.connectionStatus == RobotStatus.reconnecting) {
      status = "RECONNECTING...";
      statusColor = AppTheme.warningYellow;
    }

    final isMobile = MediaQuery.of(context).size.width < 500;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Connection Status
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: statusColor, blurRadius: 10, spreadRadius: 2),
                      ],
                    ),
                  ),

                  const SizedBox(width: 6),
                  Text(
                    status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
              
              // Flashlight & Settings
              Row(
                children: [
                  IconButton(
                    iconSize: 22,
                    // Bulletproof emoji icons for web
                    icon: Text(provider.isFlashlightOn ? "🔦" : "💡", style: const TextStyle(fontSize: 20)),
                    onPressed: () => provider.toggleFlashlight(),
                  ),
                  IconButton(
                    iconSize: 22,
                    icon: const Text("⚙️", style: TextStyle(fontSize: 20)),
                    onPressed: () => _showSettingsDialog(context, provider),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Physics/Robot Status Indicator (Smaller for mobile)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                    color: provider.physicalState == PhysicalState.moving 
                    ? AppTheme.neonBlue.withOpacity(0.2) 
                    : (provider.physicalState == PhysicalState.danger ? AppTheme.dangerRed.withOpacity(0.2) : Colors.white10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: provider.physicalState == PhysicalState.moving ? AppTheme.neonBlue : (provider.physicalState == PhysicalState.danger ? AppTheme.dangerRed : Colors.white30))
                ),
                child: Text(
                    provider.physicalState.name.toUpperCase(),
                    style: TextStyle(
                       color: provider.physicalState == PhysicalState.moving ? AppTheme.neonBlue : (provider.physicalState == PhysicalState.danger ? AppTheme.dangerRed : Colors.white70),
                       fontSize: 10,
                       fontWeight: FontWeight.bold
                    ),
                ),
              ),
              
              // Auto Mode Switch (More compact)
              Row(
                children: [
                  const Text("AUTO MODE", style: TextStyle(fontSize: 10, color: Colors.white70)),
                  const SizedBox(width: 4),
                  Transform.scale(
                    scale: 0.8,
                    child: Switch(
                      value: provider.isAutoMode,
                      activeThumbColor: AppTheme.neonBlue,
                      activeTrackColor: AppTheme.neonBlue.withValues(alpha: 0.3),
                      onChanged: (val) => provider.toggleAutoMode(val),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog(BuildContext context, RobotProvider provider) {
    final numCtrl = TextEditingController(text: provider.emergencyNumber);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundDark,
        title: const Text("Settings", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: numCtrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: "Emergency Contact / 911",
            labelStyle: TextStyle(color: Colors.white70),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.neonBlue)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("CANCEL")),
          TextButton(
            onPressed: () {
              provider.emergencyNumber = numCtrl.text;
              Navigator.pop(ctx);
            }, 
            child: const Text("SAVE", style: TextStyle(color: AppTheme.neonBlue))
          )
        ],
      )
    );
  }

  Widget _buildSensorGrid(RobotProvider provider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // More aggressive breakpoint for modern phones
        final isMobileGrid = constraints.maxWidth < 650;
        final crossAxisCount = isMobileGrid ? 1 : 2;
        final aspectRatio = isMobileGrid ? 2.2 : 1.2;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: GridView.count(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: aspectRatio,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              SensorCard(
                title: "DISTANCE",
                value: provider.distance.toStringAsFixed(1),
                unit: "cm",
                iconEmoji: "📡", // Bulletproof
                statusColor: provider.distance < 15 ? AppTheme.dangerRed : AppTheme.neonBlue,
                history: provider.distanceHistory,
              ),
              SensorCard(
                title: "GAS LEVEL",
                value: provider.gasLevel.toStringAsFixed(1),
                unit: "%",
                iconEmoji: "💨", // Bulletproof
                statusColor: provider.gasLevel > 60 ? AppTheme.dangerRed : (provider.gasLevel > 30 ? AppTheme.warningYellow : AppTheme.safeGreen),
                history: provider.gasHistory,
              ),
              SensorCard(
                title: "FIRE DETECT",
                value: provider.fireDetected ? "ALERT" : "SAFE",
                unit: "",
                iconEmoji: "🔥", // Bulletproof
                statusColor: provider.fireDetected ? AppTheme.dangerRed : AppTheme.safeGreen,
              ),
              SensorCard(
                title: "TEMP",
                value: provider.temperature.toStringAsFixed(1),
                unit: "°C",
                iconEmoji: "🌡️", // Bulletproof
                statusColor: provider.temperature > 50 ? AppTheme.dangerRed : AppTheme.neonBlue,
                history: provider.tempHistory,
              ),
              SensorCard(
                title: "HUMID",
                value: provider.humidity.toStringAsFixed(1),
                unit: "%",
                iconEmoji: "💧", // Bulletproof
                statusColor: provider.humidity > 80 ? AppTheme.warningYellow : AppTheme.neonBlue,
              ),
            ],
          ),
        );
      }
    );
  }

  Widget _buildControlTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _controlMode = 0),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _controlMode == 0 ? AppTheme.neonBlue.withOpacity(0.2) : Colors.transparent,
                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
                  border: Border(
                     bottom: BorderSide(
                        color: _controlMode == 0 ? AppTheme.neonBlue : Colors.transparent,
                        width: 2,
                     )
                  )
                ),
                child: const Center(
                  child: Text("MANUAL", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _controlMode = 1),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _controlMode == 1 ? AppTheme.neonPurple.withValues(alpha: 0.2) : Colors.transparent,
                  border: Border(
                     bottom: BorderSide(
                        color: _controlMode == 1 ? AppTheme.neonPurple : Colors.transparent,
                        width: 2,
                     )
                  )
                ),
                child: const Center(
                  child: Text("VOICE", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _controlMode = 2),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _controlMode == 2 ? AppTheme.neonCyan.withValues(alpha: 0.2) : Colors.transparent,
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
                  border: Border(
                     bottom: BorderSide(
                        color: _controlMode == 2 ? AppTheme.neonCyan : Colors.transparent,
                        width: 2,
                     )
                  )
                ),
                child: const Center(
                  child: Text("MAP", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RobotProvider>();

    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 1.5,
                colors: [AppTheme.backgroundLight, AppTheme.backgroundDark],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  children: [
                    _buildTopBar(provider),
                    
                    // Alert Banner (Enhanced for Fire)
                    if (provider.currentSafetyStatus != SafetyStatus.safe)
                      Column(
                        children: [
                          _PulseAlertBanner(
                            title: provider.fireDetected ? "!!! FIRE DETECTED !!!" : (provider.currentSafetyStatus == SafetyStatus.danger ? "CRITICAL DANGER DETECTED!" : "WARNING: SENSORS HIGH"),
                            isFire: provider.fireDetected,
                            color: provider.currentSafetyStatus == SafetyStatus.danger ? AppTheme.dangerRed : AppTheme.warningYellow,
                          ),
                          
                          // Emergency Direct Actions (FIRE ONLY)
                          if (provider.fireDetected)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () => provider.callEmergency(),
                                          icon: const Icon(Icons.phone),
                                          label: const Text("CALL FIRE RESCUE", style: TextStyle(fontSize: 12)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppTheme.dangerRed.withValues(alpha: 0.2),
                                            foregroundColor: Colors.white,
                                            side: const BorderSide(color: AppTheme.dangerRed),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () => provider.sendCommand('STOP'),
                                          icon: const Icon(Icons.send),
                                          label: const Text("SEND LOCATION", style: TextStyle(fontSize: 12)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppTheme.neonBlue.withValues(alpha: 0.2),
                                            foregroundColor: Colors.white,
                                            side: const BorderSide(color: AppTheme.neonBlue),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: () => provider.findNearbyFirefighters(),
                                      icon: const Icon(Icons.local_fire_department),
                                      label: const Text("FIND NEARBY FIRE STATIONS", style: TextStyle(fontSize: 12)),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.orange.withValues(alpha: 0.2),
                                        foregroundColor: Colors.orange,
                                        side: const BorderSide(color: Colors.orange),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),

                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            const SizedBox(height: 16),
                            
                            RadarVisualizer(
                               distance: provider.distance,
                               statusColor: provider.distance < 15 ? AppTheme.dangerRed : AppTheme.neonCyan,
                            ),
                            const SizedBox(height: 20),
                            
                            _buildSensorGrid(provider),
                            const SizedBox(height: 30),
                            
                            _buildControlTabs(),
                            const SizedBox(height: 30),
                            
                            AnimatedSwitcher(
                               duration: const Duration(milliseconds: 300),
                               child: _controlMode == 0 
                                   ? const CustomDPad(key: ValueKey(0)) 
                                   : (_controlMode == 1 
                                       ? const VoiceControlPanel(key: ValueKey(1))
                                       : const Padding(
                                           padding: EdgeInsets.symmetric(horizontal: 16),
                                           child: SizedBox(height: 350, child: MapViewer(key: ValueKey(2))),
                                         )),
                            ),

                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
                    
                    const Padding(
                      padding: EdgeInsets.only(bottom: 20),
                      child: EmergencyStopButton(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class _PulseAlertBanner extends StatefulWidget {
  final String title;
  final bool isFire;
  final Color color;

  const _PulseAlertBanner({required this.title, required this.isFire, required this.color});

  @override
  _PulseAlertBannerState createState() => _PulseAlertBannerState();
}

class _PulseAlertBannerState extends State<_PulseAlertBanner> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 500;

    return FadeTransition(
      opacity: _controller,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: EdgeInsets.all(isMobile ? 8 : 12),
        decoration: BoxDecoration(
          color: widget.color.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: widget.color,
              blurRadius: 15,
              spreadRadius: 5,
            )
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(widget.isFire ? "🔥" : "⚠️", style: TextStyle(fontSize: isMobile ? 22 : 28)),
            const SizedBox(width: 8),
            Flexible(
               child: Text(
                 widget.title,
                 style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: isMobile ? 14 : 18),
                 overflow: TextOverflow.ellipsis,
               ),
            ),
          ],
        ),
      ),
    );
  }
}
