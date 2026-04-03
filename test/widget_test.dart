import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_rescue_app/main.dart'; // assuming your package name in pubspec is smart_rescue_app
import 'package:smart_rescue_app/providers/robot_provider.dart';

void main() {
  testWidgets('Dashboard renders correctly', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => RobotProvider()),
        ],
        child: const SmartRescueApp(),
      ),
    );

    // Verify that the title or base elements are present
    expect(find.text('AUTO MODE'), findsOneWidget);
  });
}
