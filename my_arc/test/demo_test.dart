import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_arc/services/demo_auth_service.dart';
import 'package:my_arc/services/local_auth_service.dart';
import 'package:my_arc/state/session.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('interactive example saves separately from real accounts and does not import legacy data',()async{
    SharedPreferences.setMockInitialValues({SessionController.legacyStorageKey:'{"profileName":"Хувийн"}'});
    final example=SessionController(DemoAuthService());addTearDown(example.dispose);
    await example.restore();
    expect(example.isExample,isTrue);
    expect(example.legacyAvailable,isFalse);
    expect(await example.importLegacyData(),isFalse);
    expect(example.appState!.skills.length,3);
    final id=example.appState!.skills.first.id;
    example.appState!.saveNote(id,'Жишээний тэмдэглэл','');
    expect(await example.saveNow(),isTrue);
    final user=SessionController(await LocalAuthService.create());addTearDown(user.dispose);
    await user.signUp('Сараа','saraa@example.test','test-password');
    expect(user.appState!.growth.notes,isEmpty);
    expect(user.appState!.skills,isEmpty);
    user.appState!.addSkill('Хувийн чиглэл');await user.saveNow();
    final restored=SessionController(DemoAuthService());addTearDown(restored.dispose);
    await restored.restore();
    expect(restored.appState!.growth.notes.single.text,'Жишээний тэмдэглэл');
    expect(restored.appState!.skills.any((s)=>s.title=='Хувийн чиглэл'),isFalse);
    await user.signOut();
  });
}
