import 'package:flutter/widgets.dart';
import 'main.dart';
import 'services/demo_auth_service.dart';
import 'state/session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = SessionController(DemoAuthService());
  try {
    await session.restore();
    runApp(MyArcApp(session: session, isExample: true));
  } on Object catch (error) {
    runApp(StartupErrorApp(message: '$error'));
  }
}
