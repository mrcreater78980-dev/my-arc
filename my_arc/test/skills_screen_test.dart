import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_arc/app_shell.dart';
import 'package:my_arc/services/local_auth_service.dart';
import 'package:my_arc/state/app_state.dart';
import 'package:my_arc/state/session.dart';

void main() {
  for (final width in [390.0, 1280.0]) {
    testWidgets('empty workspace and custom skill flow at width $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final session = SessionController(await LocalAuthService.create());
      final state = AppState.fresh(profileName: 'Сараа');
      addTearDown(session.dispose);
      addTearDown(state.dispose);
      await tester.pumpWidget(SessionScope(
        session: session,
        child: AppScope(
          state: state,
          child: const MaterialApp(home: AppShell()),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('Програмчлал'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Ур чадвар').last);
      await tester.pumpAndSettle();
      expect(find.text('Өөрийн эхний чиглэлээ нэмээрэй'), findsOneWidget);
      await tester.tap(find.text('Чиглэл нэмэх'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Гитар');
      await tester.tap(find.text('Хадгалах'));
      await tester.pumpAndSettle();
      expect(state.skills.single.title, 'Гитар');
      expect(find.text('Өөрийн эхний чиглэлээ нэмээрэй'), findsNothing);

      expect(find.text('Замналаа өөрөө зохиоё'), findsOneWidget);
      expect(state.roadmapFor(state.skills.single.id), isEmpty);
      expect(find.textContaining('Python'), findsNothing);
    });
  }
}
