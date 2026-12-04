import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_arc/main.dart';
import 'package:my_arc/services/local_auth_service.dart';
import 'package:my_arc/state/session.dart';

void main() {
  testWidgets('main app opens a local example and returns without signing in',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = SessionController(await LocalAuthService.create());
    addTearDown(session.dispose);
    await session.restore();
    await tester.pumpWidget(MyArcApp(session: session));
    await tester.pumpAndSettle();
    final exampleButton = find.text('Бүтээгчийн хуудсыг жишээ болгон үзэх');
    await tester.ensureVisible(exampleButton);
    await tester.tap(exampleButton);
    await tester.pumpAndSettle();
    expect(find.text('Жишээ · Энэ браузерт хадгална'), findsOneWidget);
    expect(find.text('Өнөөдрийн нэг жижиг ажлаа сонгох'), findsOneWidget);
    expect(session.user, isNull);
    expect(session.appState, isNull);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('← Жишээнээс гарах'));
    await tester.pumpAndSettle();
    expect(exampleButton, findsOneWidget);
    expect(find.text('Жишээ · Энэ браузерт хадгална'), findsNothing);
    expect(session.user, isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
