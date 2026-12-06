import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_arc/models/data.dart';
import 'package:my_arc/models/growth.dart';
import 'package:my_arc/screens/tasks_screen.dart';
import 'package:my_arc/services/growth_notices.dart';
import 'package:my_arc/state/app_state.dart';

void main() {
  test(
      'today tasks support time, snooze, idempotent completion and persistence',
      () {
    var clock = DateTime(2026, 12, 6, 9, 29);
    final state = AppState.fresh(profileName: 'Т', clock: () => clock);
    addTearDown(state.dispose);
    state.addTask('Хүнсээ цуглуулах');
    expect(dueNotices(state, clock), isEmpty);
    state.setSchedule(
        'task:1', ReminderSchedule(enabled: true, hour: 9, minute: 30));
    expect(state.tasks.single.time, '09:30');
    expect(dueNotices(state, clock), isEmpty);
    clock = DateTime(2026, 12, 6, 9, 30);
    final notice = dueNotices(state, clock).single;
    expect(notice.key, 'task:1');
    expect(notice.title, 'Хүнсээ цуглуулах');
    expect(notice.body, contains('Ажлын цаг'));
    state.snooze('task:1', clock.add(const Duration(minutes: 10)));
    clock = clock.add(const Duration(minutes: 10));
    expect(
        dueNotices(state, clock).single.receipt, startsWith('snooze:task:1'));
    final copy = AppState.fromJson(state.toJson(),
        fallbackName: 'Т', clock: () => clock);
    addTearDown(copy.dispose);
    expect(copy.tasks.single.time, '09:30');
    expect(dueNotices(copy, clock).single.key, 'task:1');
    copy.applyTaskCompletion(1, clock);
    final revision = copy.celebrationRevision;
    copy.applyTaskCompletion(1, clock);
    expect(copy.tasks.single.done, isTrue);
    expect(copy.tasks.single.doneOn, dateKey(clock));
    expect(copy.celebrationRevision, revision);
    expect(copy.growth.snoozes, isEmpty);
    expect(dueNotices(copy, clock), isEmpty);
    state.snooze('task:1', clock.add(const Duration(minutes: 10)));
    state.setSchedule('task:1', ReminderSchedule(enabled: false));
    expect(state.tasks.single.time, isNull);
    expect(state.growth.snoozes, isEmpty);
  });

  test(
      'dated tasks wait for their date and delayed completion keeps its event date',
      () {
    var clock = DateTime(2026, 12, 6, 9);
    final state = AppState(profileName: 'Т', clock: () => clock, tasks: const [
      Task(id: 1, title: 'Маргаашийн ажил', due: '2026-12-07', done: false),
    ]);
    addTearDown(state.dispose);
    state.setSchedule('task:1', ReminderSchedule(enabled: true, hour: 9));
    expect(dueNotices(state, clock), isEmpty);
    clock = DateTime(2026, 12, 7, 9);
    state.refreshDay();
    expect(dueNotices(state, clock).single.key, 'task:1');
    state.addTask('Оройн ажил');
    final completionAt = DateTime(2026, 12, 7, 23, 58);
    clock = DateTime(2026, 12, 8, 9);
    state.applyTaskCompletion(2, completionAt);
    final completed = state.tasks.firstWhere((task) => task.id == 2);
    expect(completed.doneOn, '2026-12-07');
    expect(completed.due, isNot(todayLabel));
    expect(filterTasks(state.tasks, TaskFilter.today), isEmpty);
  });

  testWidgets(
      'task reminder can be enabled in its row without selecting weekdays',
      (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState.fresh(profileName: 'Т')..addTask('Миний ажил');
    addTearDown(state.dispose);
    await tester.pumpWidget(AppScope(
        state: state,
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: TasksScreen())),
        )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'initial tasks list');
    await tester.tap(find.text('Сануулах цаг'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'reminder dialog');
    expect(find.byType(FilterChip), findsNothing);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'enabled reminder dialog');
    await tester.tap(find.text('Хадгалах'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'task with saved time');
    expect(state.growth.scheduleFor('task:1').enabled, isTrue);
    expect(state.growth.scheduleFor('task:1').days.length, 7);
    expect(state.tasks.single.time, '19:00');
    state.applyTaskCompletion(1, state.now);
    await tester.pumpAndSettle();
    expect(find.text('Сануулах цаг'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
