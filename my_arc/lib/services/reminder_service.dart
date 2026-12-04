import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/data.dart';

/// Мэдэгдлийн төрөл: өдрийн ажил, дадал, зорилго.
enum ReminderKind { tasks, habits, goals }

tz.TZDateTime nextDailyReminder(tz.TZDateTime now, int hour, int minute) {
  var next =
      tz.TZDateTime(now.location, now.year, now.month, now.day, hour, minute);
  if (!next.isAfter(now)) {
    next = tz.TZDateTime(
        now.location, now.year, now.month, now.day + 1, hour, minute);
  }
  return next;
}

/// Төхөөрөмж дээрх (local) сануулга. Хэрэглэгч тус бүрээр тохиргоо хадгална.
/// Хэт олон мэдэгдэл явуулахгүйн тулд:
///  * төрөл бүр өдөрт нэг л удаа (зорилго долоо хоногт нэг удаа),
///  * өнөөдрийн ажил/дадлыг бүгдийг нь хийсэн бол өнөөдрийнхийг алгасна,
///  * хийх ажил, дадал, зорилго байхгүй бол огт мэдэгдэхгүй.
class ReminderService extends ChangeNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  static const _ids = {
    ReminderKind.tasks: 4110,
    ReminderKind.habits: 4111,
    ReminderKind.goals: 4112,
  };
  static const _testId = 4119;
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'my_arc_reminders',
      'Сануулга',
      channelDescription: 'Ажил, дадал, зорилгын сануулга',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_notification',
    ),
    iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
  );
  static const _defaultTime = {
    ReminderKind.tasks: (9, 0),
    ReminderKind.habits: (19, 0),
    ReminderKind.goals: (9, 0),
  };

  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  final Map<ReminderKind, bool> _enabled = {
    for (final k in ReminderKind.values) k: false
  };
  final Map<ReminderKind, (int, int)> _time = Map.of(_defaultTime);
  List<Task> _tasks = [];
  List<Habit> _habits = [];
  List<Skill> _skills = [];
  String? error;
  String? _userId;
  bool _initialized = false;
  String? _signature;
  Future<void> _pending = Future.value();

  bool enabled(ReminderKind kind) => _enabled[kind] ?? false;
  (int, int) timeOf(ReminderKind kind) => _time[kind]!;
  bool get anyEnabled => _enabled.values.any((v) => v);

  Future<void> _run(Future<void> Function() action) {
    final operation = _pending.then((_) => action());
    _pending = operation.catchError((Object e) {
      debugPrint('Reminder: $e');
    });
    return operation;
  }

  Future<void> _initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ));
    _initialized = true;
  }

  Future<bool> _permission({bool request = false}) async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()!;
      return (request
              ? await android.requestNotificationsPermission()
              : await android.areNotificationsEnabled()) ??
          false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>()!;
    if (request) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return (await ios.checkPermissions())?.isEnabled ?? false;
  }

  String _key(ReminderKind kind, String field) =>
      'reminder.$_userId.${kind.name}.$field';

  /// Нэвтрэх/гарах/апп сэргэх үед: хэрэглэгчийн тохиргоог сэргээж, хуваарийг шинэчилнэ.
  Future<void> activate(String? userId,
          {List<Task> tasks = const [],
          List<Habit> habits = const [],
          List<Skill> skills = const []}) =>
      _run(() async {
        if (!supported) return;
        _userId = userId;
        _tasks = List.of(tasks);
        _habits = List.of(habits);
        _skills = List.of(skills);
        _signature = null;
        error = null;
        for (final k in ReminderKind.values) {
          _enabled[k] = false;
          _time[k] = _defaultTime[k]!;
        }
        try {
          await _initialize();
          // Өмнөх бүртгэлийн мэдэгдлүүдийг цэвэрлэнэ.
          await _plugin.cancelAll();
          if (userId != null) {
            final prefs = await SharedPreferences.getInstance();
            for (final k in ReminderKind.values) {
              _time[k] = (
                (prefs.getInt(_key(k, 'hour')) ?? _defaultTime[k]!.$1)
                    .clamp(0, 23),
                (prefs.getInt(_key(k, 'minute')) ?? _defaultTime[k]!.$2)
                    .clamp(0, 59),
              );
              _enabled[k] = prefs.getBool(_key(k, 'enabled')) ?? false;
            }
            if (anyEnabled && !await _permission()) {
              for (final k in ReminderKind.values) {
                _enabled[k] = false;
              }
              error = 'Утасны тохиргооноос MY ARC-ийн мэдэгдлийг зөвшөөрнө үү.';
            }
            await _schedule();
          }
        } on Object catch (e) {
          error = 'Сануулах тохиргоог сэргээж чадсангүй. Дахин асааж үзнэ үү.';
          debugPrint('Restore reminders: $e');
        }
        notifyListeners();
      });

  /// Ажил, дадал, ахиц өөрчлөгдөх бүрд дуудна.
  Future<void> sync(String userId,
          {required List<Task> tasks,
          required List<Habit> habits,
          required List<Skill> skills}) =>
      _run(() async {
        if (!supported || userId != _userId) return;
        _tasks = List.of(tasks);
        _habits = List.of(habits);
        _skills = List.of(skills);
        if (!anyEnabled) return;
        try {
          await _schedule();
        } on Object catch (e) {
          error = 'Сануулгыг шинэчилж чадсангүй. Тохиргооноос дахин асаана уу.';
          debugPrint('Sync reminders: $e');
        }
        notifyListeners();
      });

  Future<void> _schedule() async {
    final todayTasks = filterTasks(_tasks, TaskFilter.today);
    final pendingToday = todayTasks.where((t) => !t.done).length;
    final plannedTasks = _tasks.where((t) => !t.done).length;
    final habitsAllDone = _habits.isNotEmpty && _habits.every((h) => h.done);
    final goals = _skills.where((s) => s.progress < 100).toList()
      ..sort((a, b) => a.progress.compareTo(b.progress));
    final signature = [
      for (final k in ReminderKind.values) '${enabled(k)}${timeOf(k)}',
      pendingToday,
      todayTasks.isNotEmpty && pendingToday == 0,
      plannedTasks > 0,
      _habits.length,
      habitsAllDone,
      goals.isEmpty ? '' : goals.first.title,
    ].join('|');
    if (_signature == signature) return;
    for (final id in _ids.values) {
      await _plugin.cancel(id);
    }
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    final now = tz.TZDateTime.now(tz.local);

    Future<void> daily(ReminderKind kind, String title, String body,
        {required bool skipToday}) async {
      final (h, m) = timeOf(kind);
      var first = nextDailyReminder(now, h, m);
      if (skipToday && first.day == now.day && first.month == now.month) {
        first = first.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        _ids[kind]!,
        title,
        body,
        first,
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }

    if (enabled(ReminderKind.tasks) && plannedTasks > 0) {
      await daily(ReminderKind.tasks, 'MY ARC · Өнөөдрийн ажил',
          'Өнөөдрийн ажлаа шалгаад нэг алхам урагшлаарай.',
          skipToday: todayTasks.isNotEmpty && pendingToday == 0);
    }
    if (enabled(ReminderKind.habits) && _habits.isNotEmpty) {
      await daily(ReminderKind.habits, 'MY ARC · Дадлын цаг боллоо',
          'Өнөөдрийн дадлаа хийгээд тэмдэглээрэй.',
          skipToday: habitsAllDone);
    }
    if (enabled(ReminderKind.goals) && goals.isNotEmpty) {
      final (h, m) = timeOf(ReminderKind.goals);
      var monday = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
      while (monday.weekday != DateTime.monday || !monday.isAfter(now)) {
        monday = monday.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        _ids[ReminderKind.goals]!,
        'MY ARC · Зорилгын сануулга',
        '“${goals.first.title}” чиглэлд энэ долоо хоногт нэг алхам хийгээрэй.',
        monday,
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
    _signature = signature;
  }

  /// Нэг төрлийн сануулгыг асаах/унтраах, (хүсвэл) цагийг солих.
  Future<void> configure(ReminderKind kind,
          {required bool enable, int? hour, int? minute}) =>
      _run(() async {
        if (!supported || _userId == null) return;
        error = null;
        try {
          await _initialize();
          if (enable && !await _permission(request: true)) {
            _enabled[kind] = false;
            error =
                'Мэдэгдлийн зөвшөөрөл өгөөгүй байна. Утасны тохиргооноос MY ARC-ийн мэдэгдлийг зөвшөөрөөрэй.';
            return;
          }
          final old = (_enabled[kind], _time[kind]);
          _enabled[kind] = enable;
          _time[kind] = (hour ?? timeOf(kind).$1, minute ?? timeOf(kind).$2);
          _signature = null;
          try {
            await _schedule();
          } on Object {
            _enabled[kind] = old.$1 ?? false;
            _time[kind] = old.$2!;
            rethrow;
          }
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(_key(kind, 'enabled'), enable);
          await prefs.setInt(_key(kind, 'hour'), timeOf(kind).$1);
          await prefs.setInt(_key(kind, 'minute'), timeOf(kind).$2);
        } on Object catch (e) {
          error = 'Сануулгыг тохируулж чадсангүй. Дахин оролдоно уу.';
          debugPrint('Configure reminder: $e');
        } finally {
          notifyListeners();
        }
      });

  Future<void> sendTest() => _run(() async {
        if (!supported || !anyEnabled || _userId == null) return;
        error = null;
        try {
          if (!await _permission()) {
            error = 'Утасны тохиргооноос MY ARC-ийн мэдэгдлийг зөвшөөрнө үү.';
            return;
          }
          await _plugin.show(_testId, 'MY ARC · Сануулга',
              'Мэдэгдэл ажиллаж байна. Өнөөдөр нэг алхам урагш!', _details);
        } on Object catch (e) {
          error = 'Туршилтын мэдэгдлийг илгээж чадсангүй.';
          debugPrint('Test reminder: $e');
        } finally {
          notifyListeners();
        }
      });
}
