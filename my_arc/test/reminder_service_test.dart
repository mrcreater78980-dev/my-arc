import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:my_arc/models/data.dart';
import 'package:my_arc/services/reminder_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  const timezoneChannel = MethodChannel('flutter_timezone');
  final calls = <MethodCall>[];
  final pending = <int, Map<String, dynamic>>{};
  var permission = true;
  var failScheduling = false;
  late ReminderService service;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    SharedPreferences.setMockInitialValues({});
    calls.clear();
    pending.clear();
    permission = true;
    failScheduling = false;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        timezoneChannel, (_) async => 'Asia/Ulaanbaatar');
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'initialize':
          return true;
        case 'requestNotificationsPermission':
        case 'areNotificationsEnabled':
          return permission;
        case 'pendingNotificationRequests':
          return pending.values.toList();
        case 'cancelAll':
          pending.clear();
          return null;
        case 'cancel':
          final args = call.arguments;
          pending.remove(args is Map ? args['id'] : args);
          return null;
        case 'zonedSchedule':
          if (failScheduling) throw PlatformException(code: 'schedule_failed');
          final args = Map<String, dynamic>.from(call.arguments as Map);
          pending[args['id'] as int] = args;
          return null;
        default:
          return null;
      }
    });
    service = ReminderService();
  });

  tearDown(() {
    service.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

  test('task, habit and goal reminders schedule, skip when done, and cancel',
      () async {
    const goal = Skill(
        id: 1,
        title: 'Flutter',
        progress: 40,
        change: 0,
        color: 'blue',
        icon: 'code',
        bars: [0, 0, 0, 0, 0, 0, 0]);
    const habit = Habit(id: 1, title: 'Унших', streak: 0, done: false);
    const task = Task(id: 1, title: 'Ном', due: todayLabel, done: false);
    await service.activate('a', tasks: [task], habits: [habit], skills: [goal]);
    await service.configure(ReminderKind.tasks,
        enable: true, hour: 8, minute: 15);
    await service.configure(ReminderKind.habits,
        enable: true, hour: 7, minute: 30);
    await service.configure(ReminderKind.goals, enable: true);
    expect(pending[4110]!['scheduledDateTime'], contains('08:15'));
    expect(pending[4111]!['scheduledDateTime'], contains('07:30'));
    expect(pending[4112]!['scheduledDateTime'], contains('09:00'));
    expect(pending.length, 3);

    // Бүх дадлыг хийвэл өнөөдрийнх алгасагдаж, ажил дуусвал сануулга цуцлагдана.
    final firstHabit = pending[4111]!['scheduledDateTime'] as String;
    await service.sync('a',
        tasks: [task.copyWith(done: true)],
        habits: [habit.copyWith(done: true)],
        skills: [goal]);
    expect(pending[4111]!['scheduledDateTime'],
        isNot(firstHabit.substring(0, 10)));
    expect(pending.containsKey(4110), isFalse);

    // Сэргээх: тохиргоо хэрэглэгч тус бүрээр хадгалагдана.
    await service.activate('a', tasks: [task], habits: [habit], skills: [goal]);
    expect(service.enabled(ReminderKind.habits), isTrue);
    expect(service.timeOf(ReminderKind.habits), (7, 30));
    await service.activate('b');
    expect(service.anyEnabled, isFalse);
    expect(pending, isEmpty);

    await service.activate('a', tasks: [task], habits: [habit], skills: [goal]);
    for (final kind in ReminderKind.values) {
      await service.configure(kind, enable: false);
    }
    expect(pending, isEmpty);
  });

  test('permission denial never enables or schedules reminders', () async {
    await service.activate('a');
    permission = false;
    await service.configure(ReminderKind.habits, enable: true);
    expect(service.enabled(ReminderKind.habits), isFalse);
    expect(service.error, isNotNull);
    expect(pending, isEmpty);
  });
}
