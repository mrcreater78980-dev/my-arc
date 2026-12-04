import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../state/app_state.dart';
import 'auth_service.dart';

/// Бүртгэлүүдээс тусдаа, зөвхөн энэ браузерт хадгалагдах интерактив жишээ.
class DemoAuthService implements AuthService {
  static const storageKey = 'my_arc_example_state_v3';
  static const demoUser =
      AppUser(id: 'myarc-example-v3', email: '', name: 'Найз');
  @override
  bool get isCloud => false;
  @override
  AppUser get currentUser => demoUser;
  @override
  Stream<AuthEvent> get events => const Stream.empty();
  @override
  Future<Map<String, dynamic>?> loadData(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw != null) {
      try {
        return _decode(raw);
      } on Object {/* retain old value, use a fresh preview */}
    }
    final state = AppState.fresh(profileName: 'Найз');
    state.addTask('Өнөөдрийн нэг жижиг ажлаа сонгох');
    state.addTask('Дуртай зүйлдээ 10 минут гаргах');
    state.addHabit('Номын хоёр хуудас унших');
    state.addHabit('Жаахан алхаж салхилах');
    for (final title in ['Англи хэл', 'Flutter', 'Гитар']) {
      state.addSkill(title);
      final id = state.skills.last.id;
      state.saveStep(id, 'Юу сурахыг хүсэж байгаагаа бичих');
      state.saveStep(id, 'Эхний жижиг дасгалаа хийх');
      state.saveStep(id, 'Сурсан зүйлээ өөрийн үгээр тэмдэглэх');
    }
    final data = state.toJson();
    state.dispose();
    return data;
  }

  Map<String, dynamic> _decode(String value) =>
      Map<String, dynamic>.from(jsonDecode(value) as Map);
  @override
  Future<void> saveData(AppUser user, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(data));
  }

  @override
  Future<void> signOut() async {}
  Never _unsupported() => throw const AuthFailure(
      'Жишээнээс гараад өөрийн бүртгэлээр нэвтэрнэ үү.');
  @override
  Future<AppUser> signIn(
          {required String email, required String password}) async =>
      _unsupported();
  @override
  Future<AppUser?> signUp(
          {required String name,
          required String email,
          required String password}) async =>
      _unsupported();
  @override
  Future<void> sendPasswordReset(String email) async => _unsupported();
  @override
  Future<void> updatePassword(String password) async => _unsupported();
}
