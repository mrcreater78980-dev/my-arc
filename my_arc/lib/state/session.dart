import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';
import '../services/reminder_service.dart';
import '../services/demo_auth_service.dart';
import 'app_state.dart';

/// Хэн нэвтэрсэн, түүний өгөгдөл, хадгалалтыг удирдана.
class SessionController extends ChangeNotifier with WidgetsBindingObserver {
  SessionController(this.auth, {this.reminders}) {
    _events = auth.events.listen(_onAuthEvent);
    WidgetsBinding.instance.addObserver(this);
  }

  /// Нэвтрэлт байхгүй үеийн хуучин (нэг хэрэглэгчийн) өгөгдлийн түлхүүр.
  static const legacyStorageKey = 'my_arc_state_v1';

  final AuthService auth;
  bool get isExample => auth is DemoAuthService;
  final ReminderService? reminders;
  late final StreamSubscription<AuthEvent> _events;

  AppUser? _user;
  AppState? _state;
  String? _loadError;
  bool _recovering = false;
  bool _signingOut = false;
  bool _syncFailed = false;
  bool _legacyAvailable = false;

  bool _dirty = false;
  Timer? _saveTimer;
  Future<void> _saving = Future<void>.value();

  AppUser? get user => _user;
  AppState? get appState => _state;

  /// Өгөгдөл ачаалж чадаагүй бол алдааны текст.
  String? get loadError => _loadError;

  /// Нууц үг сэргээх холбоосоор орж ирсэн.
  bool get recovering => _recovering;

  /// Сүүлийн хадгалалт амжилтгүй болсон.
  bool get syncFailed => _syncFailed;

  /// Нэвтрэлт нэмэгдэхээс өмнө энэ төхөөрөмж дээр хадгалсан өгөгдөл байгаа эсэх.
  bool get legacyAvailable => _legacyAvailable;

  // ---------------------------------------------------------------- Нэвтрэх / гарах

  /// Апп нээгдэхэд өмнөх сешнийг сэргээнэ.
  Future<void> restore() async {
    final current = auth.currentUser;
    if (current != null) await _openAndNotify(current);
  }

  Future<void> signIn(String email, String password) async {
    final user = await auth.signIn(email: email, password: password);
    await _openAndNotify(user);
  }

  /// `false` бол имэйлээ баталгаажуулах хэрэгтэй.
  Future<bool> signUp(String name, String email, String password) async {
    final user =
        await auth.signUp(name: name, email: email, password: password);
    if (user == null) return false;
    await _openAndNotify(user);
    return true;
  }

  Future<void> signOut() async {
    _signingOut = true;
    try {
      await _flush();
      await auth.signOut();
    } on AuthFailure catch (error) {
      // Сүлжээгүй байсан ч энэ төхөөрөмжөөс гаргана.
      debugPrint('Sign out: $error');
    } finally {
      _signingOut = false;
      _clear();
    }
  }

  Future<void> retryLoad() async {
    final user = _user;
    if (user == null) return;
    _loadError = null;
    notifyListeners();
    await _openAndNotify(user);
  }

  Future<void> updatePassword(String password) async {
    await auth.updatePassword(password);
    _recovering = false;
    final current = auth.currentUser;
    if (_state == null && current != null) {
      await _openAndNotify(current);
    } else {
      notifyListeners();
    }
  }

  void cancelRecovery() {
    _recovering = false;
    notifyListeners();
  }

  void _onAuthEvent(AuthEvent event) {
    switch (event) {
      case AuthEvent.passwordRecovery:
        _recovering = true;
        notifyListeners();
      case AuthEvent.signedOut:
        if (_user != null && !_signingOut) _clear();
    }
  }

  Future<void> _openAndNotify(AppUser user) async {
    _user = user;
    _loadError = null;
    try {
      final data = await auth.loadData(user);
      final state = data == null
          ? AppState.fresh(profileName: user.name)
          : AppState.fromJson(data, fallbackName: user.name);
      _attach(state);
      await reminders?.activate(user.id,
          tasks: state.tasks, habits: state.habits, skills: state.skills);
      // Шинэ хэрэглэгчийн мөрийг шууд үүсгэнэ.
      if (data == null) _markDirty(immediate: true);
      _legacyAvailable = await _hasLegacyData();
    } on AuthFailure catch (error) {
      // Ачаалж чадаагүй үед хоосон өгөгдөл ҮҮСГЭХГҮЙ — хадгалсныг дарж бичихгүйн тулд.
      _state = null;
      _loadError = error.message;
    } finally {
      notifyListeners();
    }
  }

  void _attach(AppState state) {
    _state?.onChanged = null;
    state.onChanged = _markDirty;
    _state = state;
  }

  void _clear() {
    unawaited(reminders?.activate(null));
    _saveTimer?.cancel();
    _saveTimer = null;
    _dirty = false;
    _state?.onChanged = null;
    _state = null;
    _user = null;
    _loadError = null;
    _recovering = false;
    _syncFailed = false;
    _legacyAvailable = false;
    notifyListeners();
  }

  // ---------------------------------------------------------------- Хадгалах

  void _markDirty({bool immediate = false}) {
    final user = _user;
    final state = _state;
    if (user != null && state != null) {
      unawaited(reminders?.sync(user.id,
          tasks: List.of(state.tasks),
          habits: List.of(state.habits),
          skills: List.of(state.skills)));
    }
    _dirty = true;
    _saveTimer?.cancel();
    if (immediate) {
      unawaited(_flush());
    } else {
      _saveTimer =
          Timer(const Duration(milliseconds: 700), () => unawaited(_flush()));
    }
  }

  void retrySave() => _markDirty(immediate: true);
  Future<bool> saveNow() async {
    await _flush();
    return !_syncFailed;
  }

  Future<void> _flush() {
    _saveTimer?.cancel();
    _saveTimer = null;
    final user = _user;
    final state = _state;
    if (!_dirty || user == null || state == null) return _saving;
    _dirty = false;
    final snapshot = state.toJson();
    _saving = _saving.then((_) async {
      try {
        await auth.saveData(user, snapshot);
        _setSyncFailed(false);
      } on Object catch (error) {
        debugPrint('Save failed: $error');
        // Хэрэглэгч солигдоогүй бол дараагийн өөрчлөлтөөр дахин илгээнэ.
        if (identical(_user, user)) _dirty = true;
        _setSyncFailed(true);
      }
    });
    return _saving;
  }

  void _setSyncFailed(bool value) {
    if (_syncFailed == value || _user == null) return;
    _syncFailed = value;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _state?.refreshDay();
      unawaited(reminders?.activate(_user?.id,
          tasks: _state?.tasks ?? const [],
          habits: _state?.habits ?? const [],
          skills: _state?.skills ?? const []));
    } else {
      // Таб хаагдах, апп далд орохоос өмнө хүлээгдэж буй өөрчлөлтийг илгээнэ.
      unawaited(_flush());
    }
  }

  // ---------------------------------------------------------------- Хуучин өгөгдөл

  Future<bool> _hasLegacyData() async {
    if (isExample) return false;
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.containsKey(legacyStorageKey);
    } on Object {
      return false;
    }
  }

  /// Нэвтрэлт нэмэгдэхээс өмнөх энэ төхөөрөмжийн өгөгдлийг одоогийн бүртгэлд шилжүүлнэ.
  Future<bool> importLegacyData() async {
    if (isExample) return false;
    final user = _user;
    if (user == null || _state == null) return false;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(legacyStorageKey);
    if (raw == null) return false;
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return false;
    }
    if (decoded is! Map<String, dynamic>) return false;
    _attach(AppState.fromJson(decoded, fallbackName: user.name));
    _dirty = true;
    await _flush();
    await preferences.remove(legacyStorageKey);
    _legacyAvailable = false;
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    unawaited(_events.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

/// SessionController-ийг мод даяар түгээх.
class SessionScope extends InheritedNotifier<SessionController> {
  const SessionScope(
      {super.key, required SessionController session, required super.child})
      : super(notifier: session);

  /// Өөрчлөгдөхөд дахин зурагдана.
  static SessionController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SessionScope>()!.notifier!;

  /// Зөвхөн үйлдэл дуудах (дахин зурагдахгүй).
  static SessionController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SessionScope>()!.notifier!;
}
