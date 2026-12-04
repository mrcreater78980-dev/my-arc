import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_arc/models/growth.dart';
import 'package:my_arc/services/growth_notices.dart';
import 'package:my_arc/state/app_state.dart';

void main() {
  test(
      'own roadmaps calculate progress through add, toggle, reorder and delete',
      () {
    final state = AppState.fresh(profileName: 'Т');
    addTearDown(state.dispose);
    state.addSkill('Гитар');
    final id = state.skills.single.id;
    expect(state.roadmapFor(id), isEmpty);
    state.saveStep(id, 'Аккорд');
    state.saveStep(id, 'Нэг дуу');
    final first = state.roadmapFor(id).first.id;
    state.toggleStep(id, first);
    expect(state.skills.single.progress, 50);
    final revision = state.celebrationRevision;
    state.toggleStep(id, first);
    state.toggleStep(id, first);
    expect(state.celebrationRevision, revision);
    expect(state.sessionsFor(id), 1);
    state.saveStep(id, 'Аккорд давтах', stepId: first);
    state.reorderSteps(id, 0, 2);
    expect(state.roadmapFor(id).last.title, 'Аккорд давтах');
    state.removeStep(id, state.roadmapFor(id).first.id);
    expect(state.skills.single.progress, 100);
    state.removeStep(id, first);
    expect(state.skills.single.progress, 0);
  });
  test(
      'notes, reasons, schedules, tone and letters survive JSON and notes retain dates',
      () {
    var clock = DateTime(2026, 12, 4, 10);
    final state = AppState.fresh(profileName: 'Т', clock: () => clock);
    addTearDown(state.dispose);
    state.addSkill('Англи хэл');
    final id = state.skills.single.id;
    state.saveStep(id, 'Танилцуулах');
    final step = state.roadmapFor(id).first.id;
    state.setReason(id, 'Англиар ярьдаг болно');
    state.saveNote(id, 'Өнөөдөр мэндчилж сурлаа', 'https://example.com',
        stepId: step);
    final note = state.notesFor(id).single;
    clock = clock.add(const Duration(hours: 1));
    state.saveNote(id, 'Өөрөө тайлбарлаж чадлаа', '', noteId: note.id);
    expect(state.notesFor(id).single.createdAt, note.createdAt);
    expect(state.notesFor(id, stepId: step).length, 1);
    state.setTone(MessageTone.gentle);
    state.setAnimations(false);
    state.setSchedule('skill:$id',
        ReminderSchedule(enabled: true, hour: 11, minute: 25, days: [1, 3, 5]));
    state.saveLetter('Хувийн нууц зурвас', clock.add(const Duration(days: 7)));
    state.snooze('skill:$id', clock.add(const Duration(minutes: 10)));
    final copy = AppState.fromJson(
        jsonDecode(jsonEncode(state.toJson())) as Map<String, dynamic>,
        fallbackName: 'X',
        clock: () => clock);
    addTearDown(copy.dispose);
    expect(copy.toJson(), state.toJson());
    expect(copy.growth.scheduleFor('skill:$id').days, [1, 3, 5]);
    copy.removeStep(id, step);
    expect(copy.notesFor(id).single.text, 'Өөрөө тайлбарлаж чадлаа');
    expect(() => state.saveNote(id, 'Bad', 'javascript:alert(1)'),
        throwsArgumentError);
  });
  test('scheduled reminders honor days, time, completion, and snoozes', () {
    var clock = DateTime(2026, 12, 4, 9); // Friday
    final state = AppState.fresh(profileName: 'Т', clock: () => clock);
    addTearDown(state.dispose);
    state.addHabit('Ус уух');
    state.setSchedule(
        'habit:1', ReminderSchedule(enabled: true, hour: 9, days: [5]));
    expect(dueNotices(state, clock).single.key, 'habit:1');
    expect(
        dueNotices(state, clock.subtract(const Duration(minutes: 1))), isEmpty);
    expect(dueNotices(state, clock.add(const Duration(minutes: 11))), isEmpty);
    state.snooze('habit:1', clock.add(const Duration(minutes: 10)));
    clock = clock.add(const Duration(minutes: 10));
    expect(dueNotices(state, clock).single.receipt, startsWith('snooze:'));
    state.applyHabitCompletion(1, clock);
    state.applyHabitCompletion(1, clock);
    expect(state.habits.single.done, isTrue);
    expect(state.habits.single.streak, 1);
    expect(state.growth.habitDays[1]!.length, 1);
    expect(dueNotices(state, clock), isEmpty);
    clock = DateTime(2026, 12, 5, 9);
    state.refreshDay();
    state.clearSnooze('habit:1');
    expect(dueNotices(state, clock), isEmpty);
  });
  test('future letters stay locked and notifications do not contain their text',
      () {
    var clock = DateTime(2026, 12, 4, 8);
    final state = AppState.fresh(profileName: 'Т', clock: () => clock);
    addTearDown(state.dispose);
    state.saveLetter(
        'Энэ бол миний хувийн зурвас', clock.add(const Duration(minutes: 2)));
    final id = state.growth.letters.single.id;
    state.readLetter(id);
    expect(state.growth.letters.single.read, isFalse);
    expect(dueNotices(state, clock), isEmpty);
    clock = clock.add(const Duration(minutes: 2));
    final notice = dueNotices(state, clock).single;
    expect(notice.key, 'letter:$id');
    expect(notice.body, isNot(contains('хувийн зурвас')));
    state.readLetter(id);
    expect(dueNotices(state, clock), isEmpty);
    expect(
        () => state.saveLetter(
            'хоцорсон', clock.subtract(const Duration(minutes: 1))),
        throwsArgumentError);
  });
  test(
      'celebrations respect disabled animations and never replay for the same task',
      () {
    final state = AppState.fresh(profileName: 'Т');
    addTearDown(state.dispose);
    state.setAnimations(false);
    state.addTask('Нэг ажил');
    state.toggleTask(1);
    expect(state.celebrationRevision, 0);
    state.setAnimations(true);
    state.toggleTask(1);
    state.toggleTask(1);
    expect(state.celebrationRevision, 0);
    state.addTask('Өөр ажил');
    state.toggleTask(2);
    expect(state.celebrationRevision, 1);
  });
}
