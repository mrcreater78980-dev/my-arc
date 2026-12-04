import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';

/// Supabase Auth + `user_data` хүснэгт (нэг хэрэглэгч = нэг мөр, JSON).
///
/// Хүснэгт ба хандалтын дүрмийг `supabase/schema.sql` үүсгэнэ.
class SupabaseAuthService implements AuthService {
  SupabaseAuthService._(this._client) {
    // Апп ажиллаж байх хугацаанд сонсоно (onAuthStateChange нь өмнөх үйл явдлыг давтан өгдөг).
    _client.auth.onAuthStateChange.listen(
      (state) {
        switch (state.event) {
          case AuthChangeEvent.passwordRecovery:
            _events.add(AuthEvent.passwordRecovery);
          case AuthChangeEvent.signedOut:
            _events.add(AuthEvent.signedOut);
          default:
            break;
        }
      },
      onError: (Object error) {
        // Жишээ нь: баталгаажуулах холбоосыг өөр төхөөрөмж дээр нээсэн.
        // Имэйл баталгаажсан хэвээр тул хэрэглэгч гараар нэвтэрч болно.
        debugPrint('Supabase auth: $error');
      },
    );
  }

  static const _table = 'user_data';
  static const _networkMessage =
      'Сүлжээнд холбогдож чадсангүй. Интернэтээ шалгаад дахин оролдоно уу.';

  final SupabaseClient _client;
  // Нэг сонсогчтой тул үйл явдлыг сонсогч ирэх хүртэл хадгалж байна.
  final StreamController<AuthEvent> _events = StreamController<AuthEvent>();

  static Future<SupabaseAuthService> initialize({
    required String url,
    required String publishableKey,
  }) async {
    await Supabase.initialize(url: url, publishableKey: publishableKey);
    return SupabaseAuthService._(Supabase.instance.client);
  }

  @override
  bool get isCloud => true;

  @override
  Stream<AuthEvent> get events => _events.stream;

  @override
  AppUser? get currentUser {
    final user = _client.auth.currentUser;
    return user == null ? null : _toAppUser(user);
  }

  /// Вэб дээр имэйлийн холбоос яг энэ хуудас руу буцна.
  String? get _redirectUrl =>
      kIsWeb ? '${Uri.base.origin}${Uri.base.path}' : null;

  @override
  Future<AppUser?> signUp({
    required String name,
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'name': name},
        emailRedirectTo: _redirectUrl,
      );
      final user = response.user;
      // Имэйл баталгаажуулалт асаалттай бол session ирэхгүй.
      if (response.session == null || user == null) return null;
      return _toAppUser(user);
    });
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) {
    return _guard(() async {
      final response = await _client.auth
          .signInWithPassword(email: email, password: password);
      final user = response.user;
      if (user == null) {
        throw const AuthFailure('Нэвтэрч чадсангүй. Дахин оролдоно уу.');
      }
      return _toAppUser(user);
    });
  }

  @override
  Future<void> signOut() => _guard(() => _client.auth.signOut());

  @override
  Future<void> sendPasswordReset(String email) => _guard(() =>
      _client.auth.resetPasswordForEmail(email, redirectTo: _redirectUrl));

  @override
  Future<void> updatePassword(String password) =>
      _guard(() => _client.auth.updateUser(UserAttributes(password: password)));

  @override
  Future<Map<String, dynamic>?> loadData(AppUser user) {
    return _guard(() async {
      final row = await _client
          .from(_table)
          .select('data')
          .eq('user_id', user.id)
          .maybeSingle();
      final data = row?['data'];
      return data is Map ? Map<String, dynamic>.from(data) : null;
    });
  }

  @override
  Future<void> saveData(AppUser user, Map<String, dynamic> data) {
    return _guard(() async {
      await _client.from(_table).upsert({
        'user_id': user.id,
        'data': data,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    });
  }

  AppUser _toAppUser(User user) {
    final email = user.email ?? '';
    final rawName = user.userMetadata?['name'];
    final name = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : nameFromEmail(email);
    return AppUser(id: user.id, email: email, name: name);
  }

  /// Supabase-ийн алдааг хэрэглэгчид ойлгомжтой [AuthFailure] болгоно.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } on AuthRetryableFetchException {
      throw const AuthFailure(_networkMessage);
    } on AuthException catch (error) {
      throw AuthFailure(_authMessage(error));
    } on PostgrestException catch (error) {
      throw AuthFailure(_databaseMessage(error));
    } on Exception catch (error) {
      debugPrint('Supabase: $error');
      throw const AuthFailure(_networkMessage);
    }
  }

  static const Map<String, String> _authMessages = {
    'invalid_credentials': 'Имэйл эсвэл нууц үг буруу байна.',
    'email_not_confirmed':
        'Имэйлээ баталгаажуулаагүй байна. Танд ирсэн холбоосыг дарна уу.',
    'user_already_exists':
        'Энэ имэйлээр бүртгэл аль хэдийн үүссэн байна. Нэвтэрнэ үү.',
    'email_exists':
        'Энэ имэйлээр бүртгэл аль хэдийн үүссэн байна. Нэвтэрнэ үү.',
    'weak_password':
        'Нууц үг хэт сул байна. Дор хаяж 6 тэмдэгт, үсэг тоо хольж бичээрэй.',
    'email_address_invalid': 'Имэйл хаяг буруу байна.',
    'email_address_not_authorized':
        'Энэ хаяг руу имэйл илгээх боломжгүй байна. Апп-ын эзэн Supabase дээр SMTP тохируулах '
            'эсвэл "Confirm email"-ийг унтраах хэрэгтэй.',
    'validation_failed': 'Оруулсан мэдээллээ шалгана уу.',
    'signup_disabled': 'Шинэ бүртгэл одоогоор хаалттай байна.',
    'email_provider_disabled': 'Имэйлээр бүртгүүлэх боломж хаалттай байна.',
    'over_email_send_rate_limit':
        'Хэт олон имэйл илгээлээ. Хэсэг хүлээгээд дахин оролдоно уу.',
    'over_request_rate_limit':
        'Хэт олон оролдлого хийлээ. Хэсэг хүлээгээд дахин оролдоно уу.',
    'same_password': 'Шинэ нууц үг хуучнаасаа өөр байх ёстой.',
    'session_expired': 'Сешн дууссан. Дахин нэвтэрнэ үү.',
    'session_not_found': 'Сешн дууссан. Дахин нэвтэрнэ үү.',
    'user_not_found': 'Ийм хэрэглэгч олдсонгүй.',
  };

  static String _authMessage(AuthException error) {
    final known = _authMessages[error.code];
    if (known != null) return known;
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return _authMessages['invalid_credentials']!;
    }
    if (message.contains('email not confirmed')) {
      return _authMessages['email_not_confirmed']!;
    }
    if (message.contains('already registered')) {
      return _authMessages['user_already_exists']!;
    }
    if (error.statusCode == '429') {
      return _authMessages['over_request_rate_limit']!;
    }
    return 'Алдаа гарлаа: ${error.message}';
  }

  static String _databaseMessage(PostgrestException error) {
    if (error.code == '42P01' || error.code == 'PGRST205') {
      return 'Өгөгдлийн хүснэгт олдсонгүй. supabase/schema.sql-г Supabase SQL Editor дээр ажиллуулна уу.';
    }
    if (error.code == '42501') {
      return 'Өгөгдөлд хандах эрхгүй байна. supabase/schema.sql доторх дүрмүүдийг шалгана уу.';
    }
    return 'Өгөгдөл хадгалахад алдаа гарлаа: ${error.message}';
  }
}
