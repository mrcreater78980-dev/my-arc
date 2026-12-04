// data.test.ts → Dart (flutter test)
import 'package:flutter_test/flutter_test.dart';
import 'package:my_arc/models/data.dart';
import 'package:my_arc/models/learning.dart';
import 'package:my_arc/state/app_state.dart';

const sampleTasks = [
  Task(
      id: 1,
      title: 'Хичээлийн даалгавар хийх',
      due: todayLabel,
      time: '18:00',
      done: true),
  Task(
      id: 2,
      title: 'Flutter UI зурах',
      due: todayLabel,
      time: '20:00',
      done: false),
  Task(
      id: 3,
      title: 'Git-ийн үндэс уншиж дуусгах',
      due: todayLabel,
      done: false),
  Task(id: 4, title: 'SQL дасгал 5 бодох', due: 'Маргааш', done: false),
  Task(id: 5, title: 'Англи үг 20 цээжлэх', due: 'Баасан', done: false),
];

const sampleHabits = [
  Habit(id: 1, title: 'Өглөө 6 цагт босох', streak: 7, done: true),
  Habit(id: 2, title: '10 хуудас ном унших', streak: 12, done: true),
  Habit(id: 3, title: 'Код бичих 1 цаг', streak: 5, done: false),
  Habit(id: 4, title: 'Англи хэл 20 минут', streak: 3, done: false),
];

List<int> ids(Iterable<Task> tasks) => tasks.map((t) => t.id).toList();

void main() {
  test('a new account starts empty at 0% — nobody else\'s data shows up', () {
    final state = AppState.fresh(profileName: 'Сараа');
    expect(state.profileName, 'Сараа');
    expect(state.tasks, isEmpty);
    expect(state.habits, isEmpty);
    expect(state.skills, isEmpty);
    expect(state.toJson()['learningChecks'], isEmpty);
    expect(state.toJson()['learningLog'], isEmpty);
    expect(state.history, isEmpty);
    expect(state.activeStreak, 0);
    expect(state.progress, const DailyProgress(total: 0, done: 0, percent: 0));
  });

  test('task filters select today, upcoming and completed tasks', () {
    expect(ids(filterTasks(sampleTasks, TaskFilter.today)), [1, 2, 3]);
    expect(ids(filterTasks(sampleTasks, TaskFilter.planned)), [4, 5]);
    expect(ids(filterTasks(sampleTasks, TaskFilter.completed)), [1]);
  });

  test('daily progress counts only real completions and never exceeds 100%',
      () {
    expect(dailyProgress(sampleTasks, sampleHabits),
        const DailyProgress(total: 7, done: 3, percent: 43));
    expect(
      dailyProgress(
        [for (final t in sampleTasks) t.copyWith(done: true)],
        [for (final h in sampleHabits) h.copyWith(done: true)],
      ).percent,
      100,
    );
    expect(dailyProgress(const [], const []),
        const DailyProgress(total: 0, done: 0, percent: 0));
  });

  test('habit streak grows on consecutive days and resets after a missed day',
      () {
    var now = DateTime(2026, 11, 27, 9);
    final state = AppState.fresh(profileName: 'Т', clock: () => now);
    state.addHabit('Код бичих');
    state.toggleHabit(1);
    expect(state.habits.single.done, isTrue);
    expect(state.habits.single.streak, 1);

    now = DateTime(2026, 11, 28, 8);
    state.refreshDay();
    expect(state.habits.single.done, isFalse);
    expect(state.habits.single.streak, 1);
    state.toggleHabit(1);
    expect(state.habits.single.streak, 2);

    // Буцаавал өмнөх дараалал сэргэнэ.
    state.toggleHabit(1);
    expect(state.habits.single.done, isFalse);
    expect(state.habits.single.streak, 1);

    // 11/29-нд хийгээгүй тул 11/30-нд дараалал тасарна.
    now = DateTime(2026, 11, 30, 8);
    state.refreshDay();
    expect(state.habits.single.streak, 0);
  });

  test(
      'tasks finished on an earlier day leave the today list but stay completed',
      () {
    var now = DateTime(2026, 11, 28, 20);
    final state = AppState.fresh(profileName: 'Т', clock: () => now);
    state.addTask('Тайлан бичих');
    state.addTask('Дасгал хийх');
    state.toggleTask(1);
    expect(ids(filterTasks(state.tasks, TaskFilter.today)), [1, 2]);

    now = DateTime(2026, 11, 29, 7);
    state.refreshDay();
    expect(ids(filterTasks(state.tasks, TaskFilter.today)), [2]);
    expect(ids(filterTasks(state.tasks, TaskFilter.completed)), [1]);
    expect(state.tasks.first.due, '11 сарын 28');
    expect(state.tasksCompletedOn({'2026-11-28'}), 1);

    // Буцаавал өнөөдрийн жагсаалтад эргэж орно.
    state.toggleTask(1);
    expect(ids(filterTasks(state.tasks, TaskFilter.today)), [1, 2]);
  });

  test('Skill activity comes from the user\'s own actions', () {
    final now = DateTime(2026, 11, 29, 10);
    final state = AppState(
        profileName: 'Т', skills: List.of(skillCatalog), clock: () => now);
    state.addTask('A');
    state.toggleTask(1); // +40
    state.addHabit('B');
    state.toggleHabit(1); // +20
    state.logLearning(4); // +100

    final mobile = state.skillById(4);
    expect(mobile.progress, 5);
    expect(mobile.change, 5);
    expect(mobile.bars.first, 0);
    expect(mobile.bars.last, 5);
    expect(state.sessionsFor(4), 1);
    expect(state.skillStreak(4), 1);
    expect(state.activeStreak, 1);
  });

  test('saved data round-trips through JSON', () {
    final now = DateTime(2026, 11, 29, 10);
    final state = AppState.fresh(profileName: 'Т', clock: () => now);
    state.addTask('A');
    state.toggleTask(1);
    state.addHabit('B');
    state.toggleHabit(1);
    state.addSkill('Гитар');
    final skillId = state.skills.single.id;
    state.logLearning(skillId);
    state.toggleLearningCheck(skillId, 1);

    final restored =
        AppState.fromJson(state.toJson(), fallbackName: 'X', clock: () => now);
    expect(restored.profileName, 'Т');
    expect(restored.toJson(), state.toJson());
  });

  test('an old single-user save (before accounts) can be imported', () {
    final now = DateTime(2026, 11, 29, 10);
    final legacy = <String, dynamic>{
      'tasks': [
        {
          'id': 1,
          'title': 'Хуучин ажил',
          'due': 'Өнөөдөр',
          'time': null,
          'done': true
        },
      ],
      'habits': [
        {'id': 1, 'title': 'Ном унших', 'streak': 12, 'done': false},
      ],
      'skills': [
        for (final s in skillCatalog) s.copyWith(progress: 40).toJson()
      ],
      'filter': 'today',
      'period': 'week',
      'profileName': 'Бат',
      'learningChecks': {
        '4': [true, false],
      },
      'learningSessions': {'4': 2},
    };
    final state =
        AppState.fromJson(legacy, fallbackName: 'X', clock: () => now);
    expect(state.profileName, 'Бат');
    expect(state.tasks.single.doneOn, '2026-11-29');
    expect(state.habits.single.streak, 12);
    expect(state.habits.single.done, isFalse);
    expect(state.sessionsFor(4), 2);
    expect(state.skillById(4).progress, 40);
    expect(state.skillById(4).change, 0);
    expect(state.checksFor(4), [true, false]);
  });

  test('broken saved data falls back per section instead of crashing', () {
    final state = AppState.fromJson({'tasks': 'not a list', 'habits': null},
        fallbackName: 'Сараа');
    expect(state.profileName, 'Сараа');
    expect(state.tasks, isEmpty);
    expect(state.skills, isEmpty);
  });

  test('empty and partial saved skill lists stay exactly as saved', () {
    final empty = AppState.fresh(profileName: 'Шинэ');
    expect(
        AppState.fromJson(empty.toJson(), fallbackName: 'X').skills, isEmpty);
    final existing = AppState(
        profileName: 'Хуучин',
        skills: [skillCatalog[3].copyWith(progress: 40)]);
    final restored = AppState.fromJson(existing.toJson(), fallbackName: 'X');
    expect(restored.skills.length, 1);
    expect(restored.skills.single.id, 4);
    expect(restored.skills.single.progress, 40);
  });

  test('people can create non-programming skills with independent progress',
      () {
    final state = AppState.fresh(profileName: 'Сараа');
    state.addSkill('  Гитар  ');
    state.addSkill('Гүйлт');
    state.addSkill('   ');
    expect(state.skills.map((s) => s.title), ['Гитар', 'Гүйлт']);
    expect(state.skills.map((s) => s.id).toSet().length, 2);
    expect(state.skills.every((s) => s.id > 1000 && s.progress == 0), isTrue);
    final id = state.skills.first.id;
    expect(state.roadmapFor(id), isEmpty);
    state.saveStep(id, 'Эхний алхам');
    state.saveStep(id, 'Дараагийн алхам');
    state.toggleStep(id, state.roadmapFor(id).first.id);
    expect(state.skills.first.progress, 50);
    expect(state.skills.last.progress, 0);
    final restored = AppState.fromJson(state.toJson(), fallbackName: 'X');
    restored.addSkill('Зураг зурах');
    expect(restored.skills.map((s) => s.id).toSet().length, 3);
    expect(restored.skills.first.progress, 50);
  });

  test('category stats reflect the user\'s progress', () {
    final mobile = skillCatalog.firstWhere((s) => s.id == 4);
    expect(categoryStats(mobile, sessions: 0, streak: 0),
        const CategoryStats(steps: 0, sessions: 0, streak: 0));
    expect(
        categoryStats(mobile.copyWith(progress: 60), sessions: 12, streak: 3),
        const CategoryStats(steps: 3, sessions: 12, streak: 3));
    expect(
        categoryStats(mobile.copyWith(progress: 100), sessions: 20, streak: 1)
            .steps,
        5);
    expect(getLearningPlan(4).steps.first, 'Dart хэлний үндэс');
  });

  test('each category has its own five-step learning plan and two tasks', () {
    for (final skill in skillCatalog) {
      expect(getLearningPlan(skill.id).steps.length, 5);
      expect(getLearningPlan(skill.id).tasks.length, 2);
    }
    expect(getLearningPlan(1).steps, isNot(equals(getLearningPlan(4).steps)));
  });

  test('date helpers', () {
    final now = DateTime(2026, 3, 1, 12);
    expect(dateKey(addDays(now, -1)), '2026-02-28');
    expect(dayStreak({'2026-02-27', '2026-02-28'}, now), 2);
    expect(dayStreak({'2026-03-01', '2026-02-28', '2026-02-26'}, now), 2);
    expect(dayStreak(<String>{}, now), 0);
    expect(lastDays(now, 7).map(dateKey).toList().last, '2026-03-01');
    expect(rangeLabel(DateTime(2026, 11, 23), DateTime(2026, 11, 29)),
        '11 сарын 23–29');
    expect(longDateLabel(DateTime(2026, 11, 29)), '11 сарын 29, Ням');
  });

  test('smooth chart geometry is finite, bounded and handles empty data', () {
    final empty = chartGeometry(const []);
    expect(empty.line, '');
    expect(empty.area, '');
    expect(empty.points, isEmpty);

    final result = chartGeometry(const [-10, 20, 45, 75, 120]);
    expect(result.points.length, 5);
    expect(result.line.startsWith('M '), isTrue);
    expect(result.line.contains(' C '), isTrue);
    expect(result.area.endsWith(' Z'), isTrue);
    expect(result.line.contains('NaN'), isFalse);
    expect(
      result.points
          .every((p) => p.dx >= 8 && p.dx <= 292 && p.dy >= 8 && p.dy <= 118),
      isTrue,
    );
  });

  test('formatThousands mirrors toLocaleString("en-US")', () {
    expect(formatThousands(2040), '2,040');
    expect(formatThousands(840), '840');
    expect(formatThousands(1234567), '1,234,567');
  });
}
