/// Нэвтрэлт ба хэрэглэгч бүрийн өгөгдөл хадгалах нийтлэг интерфэйс.
///
/// Хоёр хэрэгжүүлэлттэй:
/// * [SupabaseAuthService] — жинхэнэ бүртгэл, өгөгдөл үүлэнд (бүх төхөөрөмжөөс).
/// * [LocalAuthService] — Supabase тохируулаагүй үед, тухайн браузер дотор.
library;

/// Нэвтэрсэн хэрэглэгч.
class AppUser {
  const AppUser({required this.id, required this.email, required this.name});

  final String id;
  final String email;
  final String name;
}

/// Хэрэглэгчид шууд харуулж болох (монгол хэл дээрх) алдаа.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Нэвтрэлтийн гаднаас ирэх үйл явдал.
enum AuthEvent {
  /// Нууц үг сэргээх холбоосоор орж ирлээ — шинэ нууц үг асуух.
  passwordRecovery,

  /// Сешн дууссан эсвэл өөр цонхноос гарсан.
  signedOut,
}

abstract class AuthService {
  /// true: Supabase (үүлэн), false: зөвхөн энэ төхөөрөмж.
  bool get isCloud;

  /// Апп нээгдэхэд сэргээгдсэн хэрэглэгч (байхгүй бол null).
  AppUser? get currentUser;

  /// Гаднаас ирэх үйл явдлууд. Нэг л сонсогчтой.
  Stream<AuthEvent> get events;

  /// Шинэ бүртгэл. Имэйл баталгаажуулах шаардлагатай бол `null` буцаана.
  Future<AppUser?> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<AppUser> signIn({required String email, required String password});

  Future<void> signOut();

  /// Нууц үг сэргээх холбоосыг имэйлээр илгээнэ (зөвхөн үүлэн горимд).
  Future<void> sendPasswordReset(String email);

  /// Нууц үг сэргээх холбоосоор орсны дараа шинэ нууц үг тавина.
  Future<void> updatePassword(String password);

  /// Хэрэглэгчийн хадгалсан өгөгдөл. Шинэ хэрэглэгч бол `null`.
  Future<Map<String, dynamic>?> loadData(AppUser user);

  Future<void> saveData(AppUser user, Map<String, dynamic> data);
}

/// Имэйлийн @-ээс өмнөх хэсгийг нэр болгоно.
String nameFromEmail(String email) {
  final at = email.indexOf('@');
  final name = at > 0 ? email.substring(0, at) : email;
  return name.isEmpty ? 'Найз' : name;
}
