import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_arc/services/local_auth_service.dart';
import 'package:my_arc/state/app_state.dart';
import 'package:my_arc/state/session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('new accounts stay empty; returning users keep only their own data',
      () async {
    final legacy = AppState.fresh(profileName: 'Жишээ')
      ..addSkill('Программчлал');
    SharedPreferences.setMockInitialValues({
      SessionController.legacyStorageKey: jsonEncode(legacy.toJson()),
    });
    final session = SessionController(await LocalAuthService.create());
    addTearDown(session.dispose);

    await session.signUp('Бат', 'bat@example.test', 'test-password');
    expect(session.appState!.skills, isEmpty);
    session.appState!.addSkill('Гитар');
    session.appState!.addTask('Дасгал хийх');
    final id = session.appState!.skills.single.id;
    session.appState!.saveStep(id, 'Эхний алхам');
    session.appState!.toggleStep(id, session.appState!.roadmapFor(id).first.id);
    session.appState!.setReason(id,'Дуртай дуугаа тоглоно');
    session.appState!.saveNote(id,'Өнөөдөр нэг аккорд сурлаа','https://example.com');
    session.appState!.saveLetter('Зөвхөн Батад',session.appState!.now.add(const Duration(days:7)));
    await session.signOut();

    await session.signUp('Сараа', 'saraa@example.test', 'test-password');
    expect(session.appState!.tasks, isEmpty);
    expect(session.appState!.habits, isEmpty);
    expect(session.appState!.skills, isEmpty);
    expect(session.appState!.growth.notes,isEmpty);
    expect(session.appState!.growth.letters,isEmpty);
    await session.signOut();

    await session.signIn('bat@example.test', 'test-password');
    expect(session.appState!.skills.single.title, 'Гитар');
    expect(session.appState!.skills.single.progress, 100);
    expect(session.appState!.tasks.single.title, 'Дасгал хийх');
    expect(session.appState!.growth.notes.single.text,'Өнөөдөр нэг аккорд сурлаа');
    expect(session.appState!.growth.letters.single.text,'Зөвхөн Батад');
    expect(session.appState!.growth.reasons[id],'Дуртай дуугаа тоглоно');
    await session.signOut();

    await session.signIn('saraa@example.test', 'test-password');
    expect(session.appState!.skills, isEmpty);
    expect(session.appState!.tasks, isEmpty);
    await session.signOut();
  });
}
