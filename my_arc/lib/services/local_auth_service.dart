import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';

/// Supabase тохируулаагүй үеийн нөөц горим.
///
/// Бүртгэл, өгөгдөл зөвхөн энэ төхөөрөмж (браузерын localStorage) дээр
/// хадгалагдана. Нэг компьютерийг хэд хэдэн хүн өөр өөрийн бүртгэлээр
/// ашиглаж болох ч өөр төхөөрөмжөөс нэвтрэх боломжгүй.
class LocalAuthService implements AuthService {
  LocalAuthService._(this._prefs, this._accounts, this._current);

  static const _accountsKey = 'my_arc_accounts_v1';
  static const _sessionKey = 'my_arc_session_v1';
  static String _dataKey(String userId) => 'my_arc_user_data_v1_$userId';

  final SharedPreferences _prefs;
  final Map<String, _LocalAccount> _accounts; // жижиг үсгээрх имэйл → бүртгэл
  AppUser? _current;

  static Future<LocalAuthService> create() async {
    final prefs = await SharedPreferences.getInstance();
    final accounts = <String, _LocalAccount>{};
    final raw = prefs.getString(_accountsKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          accounts[entry.key] =
              _LocalAccount.fromJson(entry.value as Map<String, dynamic>);
        }
      } on Object {
        // Эвдэрсэн бол хоосон жагсаалтаар эхэлнэ.
        accounts.clear();
      }
    }

    AppUser? current;
    final sessionId = prefs.getString(_sessionKey);
    if (sessionId != null) {
      for (final entry in accounts.entries) {
        if (entry.value.id == sessionId) {
          current = entry.value.toUser(entry.key);
        }
      }
    }
    return LocalAuthService._(prefs, accounts, current);
  }

  @override
  bool get isCloud => false;

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AuthEvent> get events => const Stream<AuthEvent>.empty();

  @override
  Future<AppUser?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw const AuthFailure(
          'Энэ имэйлээр бүртгэл аль хэдийн үүссэн байна. Нэвтэрнэ үү.');
    }
    final salt = _randomHex(16);
    final account = _LocalAccount(
      id: _randomHex(12),
      name: name,
      salt: salt,
      hash: _hash(password, salt),
    );
    _accounts[key] = account;
    await _prefs.setString(
        _accountsKey,
        jsonEncode({
          for (final entry in _accounts.entries)
            entry.key: entry.value.toJson(),
        }));
    await _prefs.setString(_sessionKey, account.id);
    final user = account.toUser(key);
    _current = user;
    return user;
  }

  @override
  Future<AppUser> signIn(
      {required String email, required String password}) async {
    final key = email.trim().toLowerCase();
    final account = _accounts[key];
    if (account == null || account.hash != _hash(password, account.salt)) {
      throw const AuthFailure('Имэйл эсвэл нууц үг буруу байна.');
    }
    await _prefs.setString(_sessionKey, account.id);
    final user = account.toUser(key);
    _current = user;
    return user;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    await _prefs.remove(_sessionKey);
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    throw const AuthFailure('Энэ горимд нууц үг сэргээх боломжгүй.');
  }

  @override
  Future<void> updatePassword(String password) async {
    throw const AuthFailure('Энэ горимд нууц үг солих боломжгүй.');
  }

  @override
  Future<Map<String, dynamic>?> loadData(AppUser user) async {
    final raw = _prefs.getString(_dataKey(user.id));
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  @override
  Future<void> saveData(AppUser user, Map<String, dynamic> data) async {
    final saved = await _prefs.setString(_dataKey(user.id), jsonEncode(data));
    if (!saved) throw const AuthFailure('Төхөөрөмж дээр хадгалж чадсангүй.');
  }

  static String _randomHex(int bytes) {
    final random = Random.secure();
    return [
      for (var i = 0; i < bytes; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0')
    ].join();
  }

  /// Нууц үгийг давс нэмж олон удаа SHA-256-аар хэшлэнэ (энгийн текстээр хадгалахгүй).
  static String _hash(String password, String salt) {
    List<int> bytes = utf8.encode('$salt:$password');
    for (var i = 0; i < 2000; i++) {
      bytes = sha256.convert(bytes).bytes;
    }
    return base64Url.encode(bytes);
  }
}

class _LocalAccount {
  const _LocalAccount(
      {required this.id,
      required this.name,
      required this.salt,
      required this.hash});

  final String id;
  final String name;
  final String salt;
  final String hash;

  AppUser toUser(String email) => AppUser(id: id, email: email, name: name);

  Map<String, Object?> toJson() =>
      {'id': id, 'name': name, 'salt': salt, 'hash': hash};

  factory _LocalAccount.fromJson(Map<String, dynamic> json) => _LocalAccount(
        id: json['id'] as String,
        name: json['name'] as String,
        salt: json['salt'] as String,
        hash: json['hash'] as String,
      );
}
