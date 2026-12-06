import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../models/data.dart';
import '../models/growth.dart';
import '../models/learning.dart';

enum ReportPeriod { week, month }

typedef Clock = DateTime Function();

/// Нэг хэрэглэгчийн бүх өгөгдөл. Хадгалах ажлыг [onChanged]-аар
/// SessionController хариуцна (үүлэн эсвэл төхөөрөмж дээр).
class AppState extends ChangeNotifier {
  AppState({
    required this.profileName,
    String? createdOn,
    List<Task>? tasks,
    List<Habit>? habits,
    List<Skill>? skills,
    this.filter = TaskFilter.today,
    this.period = ReportPeriod.week,
    Map<int, List<bool>>? learningChecks,
    Map<int, List<String>>? learningLog,
    Map<String, int>? history,
    GrowthData? growth,
    Clock? clock,
  })  : _clock = clock ?? DateTime.now,
        createdOn = createdOn ?? dateKey((clock ?? DateTime.now)()),
        tasks = tasks ?? <Task>[],
        habits = habits ?? <Habit>[],
        _skills = skills ?? <Skill>[],
        _learningChecks = learningChecks ?? <int, List<bool>>{},
        _learningLog = learningLog ?? <int, List<String>>{},
        history = history ?? <String, int>{},
        growth = growth ?? GrowthData() {
    _rollover();
  }

  /// Шинэ бүртгэл: ажил, дадал, чиглэл бүгд хоосон.
  factory AppState.fresh({required String profileName, Clock? clock}) =>
      AppState(profileName: profileName, clock: clock);

  /// Хадгалсан JSON-оос. Эвдэрсэн хэсэг байвал тэр хэсгийг л анхны утгаар авна.
  factory AppState.fromJson(Map<String, dynamic> json,
      {required String fallbackName, Clock? clock}) {
    final now = (clock ?? DateTime.now)();
    final today = dateKey(now);
    final yesterday = dateKey(addDays(now, -1));

    T? read<T>(T Function() parse) {
      try {
        return parse();
      } on Object {
        return null;
      }
    }

    final savedName = json['profileName'];
    return AppState(
      profileName: savedName is String && savedName.trim().isNotEmpty
          ? savedName.trim()
          : fallbackName,
      createdOn: read(() => json['createdOn'] as String),
      tasks: read(() => [
            for (final item in json['tasks'] as List<dynamic>)
              Task.fromJson(item as Map<String, dynamic>, today: today),
          ]),
      habits: read(() => [
            for (final item in json['habits'] as List<dynamic>)
              Habit.fromJson(item as Map<String, dynamic>,
                  today: today, yesterday: yesterday),
          ]),
      skills: read(() => [
            for (final item in json['skills'] as List<dynamic>)
              Skill.fromJson(item as Map<String, dynamic>),
          ]),
      filter: read(() => TaskFilter.values.byName(json['filter'] as String)) ??
          TaskFilter.today,
      period:
          read(() => ReportPeriod.values.byName(json['period'] as String)) ??
              ReportPeriod.week,
      learningChecks: read(() => <int, List<bool>>{
            for (final entry
                in (json['learningChecks'] as Map<String, dynamic>).entries)
              int.parse(entry.key):
                  (entry.value as List<dynamic>).cast<bool>().toList(),
          }),
      learningLog: read(() => _readLearningLog(json)),
      growth: read(
          () => GrowthData.fromJson(json['growth'] as Map<String, dynamic>?)),
      history: read(() => <String, int>{
            for (final entry
                in (json['history'] as Map<String, dynamic>).entries)
              entry.key: entry.value as int,
          }),
      clock: clock,
    );
  }

  final Clock _clock;
  final GrowthData growth;
  int celebrationRevision = 0;
  String celebrationMessage = '';
  String? navigationTarget;
  String profileName;
  final String createdOn;
  List<Task> tasks;
  List<Habit> habits;
  List<Skill> _skills;
  TaskFilter filter;
  ReportPeriod period;
  final Map<int, List<bool>> _learningChecks;
  final Map<int, List<String>> _learningLog; // чиглэл → суралцсан өдрүүд
  final Map<String, int> history; // өдөр → тухайн өдрийн ахиц (%)
  String _day = '';

  /// Өөрчлөлт бүрийн дараа дуудагдана (хадгалах).
  VoidCallback? onChanged;

  DateTime get now => _clock();

  // ---------------------------------------------------------------- JSON

  Map<String, dynamic> toJson() => {
        'version': 3,
        'growth': growth.toJson(),
        'profileName': profileName,
        'createdOn': createdOn,
        'tasks': [for (final task in tasks) task.toJson()],
        'habits': [for (final habit in habits) habit.toJson()],
        'skills': [for (final skill in _skills) skill.toJson()],
        'filter': filter.name,
        'period': period.name,
        'learningChecks': {
          for (final entry in _learningChecks.entries)
            entry.key.toString(): List<bool>.of(entry.value),
        },
        'learningLog': {
          for (final entry in _learningLog.entries)
            entry.key.toString(): List<String>.of(entry.value),
        },
        'history': Map<String, int>.of(history),
      };

  String exportJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  static Map<int, List<String>> _readLearningLog(Map<String, dynamic> json) {
    final log = json['learningLog'];
    if (log is Map<String, dynamic>) {
      return {
        for (final entry in log.entries)
          int.parse(entry.key):
              (entry.value as List<dynamic>).cast<String>().toList(),
      };
    }
    // Хуучин хувилбар зөвхөн тоог нь хадгалдаг байсан.
    final legacy = json['learningSessions'];
    if (legacy is Map<String, dynamic>) {
      return {
        for (final entry in legacy.entries)
          int.parse(entry.key): List<String>.filled(
              entry.value as int, legacyDateKey,
              growable: true),
      };
    }
    return <int, List<String>>{};
  }

  // ---------------------------------------------------------------- Өдөр солигдох

  /// Апп удаан нээлттэй байж шөнө дунд өнгөрвөл өдрийн төлөвийг шинэчилнэ.
  void refreshDay() {
    final before = _day;
    _ensureToday();
    if (before != _day) _changed();
  }

  /// Цагтай зурвас, badge-ийг шинэчилнэ; энгийн tick cloud хадгалалт үүсгэхгүй.
  void refreshClock() {
    refreshDay();
    notifyListeners();
  }

  void _ensureToday() {
    if (dateKey(_clock()) != _day) _rollover();
  }

  void _rollover() {
    final current = _clock();
    final today = dateKey(current);
    final yesterday = dateKey(addDays(current, -1));
    habits = [for (final habit in habits) habit.normalized(today, yesterday)];
    tasks = [for (final task in tasks) task.rolledOver(today)];
    _day = today;
  }

  void _changed() {
    history[_day] = progress.percent;
    if (history.length > 400) {
      final keys = history.keys.toList()..sort();
      for (final key in keys.take(history.length - 400)) {
        history.remove(key);
      }
    }
    notifyListeners();
    onChanged?.call();
  }

  // ---------------------------------------------------------------- Тооцоолол

  DailyProgress get progress => dailyProgress(tasks, habits);
  int get habitDone => habits.where((h) => h.done).length;
  int get tasksDone => tasks.where((t) => t.done).length;
  int get totalLearningSessions =>
      _learningLog.values.fold(0, (sum, days) => sum + days.length);

  /// Дараалан идэвхтэй (ахиц > 0) байсан өдөр.
  int get activeStreak => dayStreak({
        for (final entry in history.entries)
          if (entry.value > 0) entry.key,
      }, _clock());

  int historyFor(String day) => history[day] ?? 0;

  /// Тухайн өдрүүдэд дуусгасан ажлын тоо.
  int tasksCompletedOn(Set<String> days) =>
      tasks.where((t) => t.done && days.contains(t.doneOn)).length;

  /// Ахиц нь хадгалагдсан; сүүлийн 7 хоногийн өөрчлөлт, график нь суралцсан өдрүүдээс.
  List<Skill> get skills => [for (final skill in _skills) _withActivity(skill)];

  Skill _withActivity(Skill skill) {
    if (growth.roadmaps.containsKey(skill.id)) {
      final progress = growth.percent(skill.id);
      final snapshots = growth.progressHistory[skill.id] ?? {};
      final days = lastDays(_clock(), 7);
      int valueOn(String key) {
        final earlier =
            snapshots.keys.where((k) => k.compareTo(key) <= 0).toList()..sort();
        return earlier.isEmpty ? 0 : snapshots[earlier.last]!;
      }

      final before = valueOn(dateKey(addDays(_clock(), -7)));
      return skill.copyWith(
          progress: progress,
          change: progress - before,
          bars: days.map((d) => valueOn(dateKey(d))).toList());
    }
    final log = _learningLog[skill.id] ?? const <String>[];
    final days = [for (final day in lastDays(_clock(), 7)) dateKey(day)];
    final recent = log.where((day) => day.compareTo(days.first) >= 0).length;
    final bars = [
      for (final day in days)
        _clampPercent(
            skill.progress - 5 * log.where((d) => d.compareTo(day) > 0).length),
    ];
    return skill.copyWith(change: recent * 5, bars: bars);
  }

  static int _clampPercent(int value) =>
      value < 0 ? 0 : (value > 100 ? 100 : value);

  Skill skillById(int id) => skills.firstWhere((s) => s.id == id);
  int sessionsFor(int skillId) => _learningLog[skillId]?.length ?? 0;
  int skillStreak(int skillId) =>
      dayStreak((_learningLog[skillId] ?? const <String>[]).toSet(), _clock());

  List<bool> checksFor(int skillId) {
    final checks = _learningChecks[skillId];
    if (checks == null || checks.length < 2) return const [false, false];
    return checks;
  }

  // ---------------------------------------------------------------- Үйлдлүүд

  void setProfileName(String value) {
    final cleaned = value.trim();
    if (cleaned.isEmpty || cleaned == profileName) return;
    profileName = cleaned;
    _changed();
  }

  void toggleTask(int id) {
    _ensureToday();
    tasks = [for (final t in tasks) t.id == id ? t.toggled(_day) : t];
    if (tasks.any((t) => t.id == id && t.done)) {
      _celebrate('task:$id', 'За энэ ажлыг бол явуулчихлаа 😎');
    }
    _changed();
  }

  /// Мэдэгдлийн давтан ирсэн үйлдэл дууссан ажлыг буцааж нээхгүй.
  void applyTaskCompletion(int id, DateTime at) {
    _ensureToday();
    if (!tasks.any((task) => task.id == id && !task.done)) return;
    tasks = [
      for (final task in tasks)
        if (task.id == id)
          Task(
                  id: task.id,
                  title: task.title,
                  due: task.due,
                  time: task.time,
                  done: true,
                  doneOn: dateKey(at))
              .rolledOver(_day)
        else
          task,
    ];
    growth.snoozes.remove('task:$id');
    _celebrate('task:$id', 'За энэ ажлыг бол явуулчихлаа 😎');
    _changed();
  }

  void toggleHabit(int id) {
    _ensureToday();
    final yesterday = dateKey(addDays(_clock(), -1));
    habits = [
      for (final h in habits)
        if (h.id == id) h.toggled(_day, yesterday) else h,
    ];
    final habit = habits.where((h) => h.id == id).firstOrNull;
    if (habit != null) {
      final days = _habitDaysFor(habit);
      if (habit.done) {
        days.add(_day);
        _celebrate('habit:$id:$_day', 'Өөрийнхөө талд нэг гоё юм хийчихлээ 🫶');
      } else {
        days.remove(_day);
      }
    }
    _changed();
  }

  void setFilter(TaskFilter value) {
    filter = value;
    _changed();
  }

  void setPeriod(ReportPeriod value) {
    period = value;
    _changed();
  }

  void toggleLearningCheck(int skillId, int index) {
    final checks = List.of(checksFor(skillId));
    checks[index] = !checks[index];
    _learningChecks[skillId] = checks;
    _changed();
  }

  void logLearning(int skillId) {
    _ensureToday();
    final index = _skills.indexWhere((s) => s.id == skillId);
    if (index < 0 || _skills[index].progress >= 100) return;
    if (growth.roadmaps.containsKey(skillId)) {
      _learningLog[skillId] = [...?_learningLog[skillId], _day];
      _changed();
      return;
    }
    final progress = _clampPercent(_skills[index].progress + 5);
    _skills = [
      for (final s in _skills)
        if (s.id == skillId) s.copyWith(progress: progress) else s,
    ];
    _learningLog[skillId] = [...?_learningLog[skillId], _day];
    _changed();
  }

  void addTask(String title) {
    _ensureToday();
    tasks = [
      ...tasks,
      Task(
          id: _nextId(tasks.map((task) => task.id)),
          title: title,
          due: todayLabel,
          done: false),
    ];
    _changed();
  }

  void addHabit(String title) {
    _ensureToday();
    habits = [
      ...habits,
      Habit(
          id: _nextId(habits.map((habit) => habit.id)),
          title: title,
          streak: 0,
          done: false),
    ];
    _changed();
  }

  void addSkill(String title) {
    final cleaned = title.trim();
    if (cleaned.isEmpty) return;
    _ensureToday();
    // 1–10 нь хуучин программчлалын чиглэлүүдийн төлөвлөгөөний ID.
    final id = _nextId([1000, ..._skills.map((skill) => skill.id)]);
    growth.roadmaps[id] = [];
    _skills = [
      ..._skills,
      Skill(
        id: id,
        title: cleaned,
        progress: 0,
        change: 0,
        color: const ['blue', 'violet', 'teal'][_skills.length % 3],
        icon: 'book',
        bars: const [0, 0, 0, 0, 0, 0, 0],
      ),
    ];
    _changed();
  }

  List<RoadmapStep> roadmapFor(int skillId) {
    final own = growth.roadmaps[skillId];
    if (own != null) return List.unmodifiable(own);
    if (skillId > 10) return const [];
    final skill = _skills.where((s) => s.id == skillId).firstOrNull;
    if (skill == null) return const [];
    final titles = getLearningPlan(skillId).steps;
    final done = (skill.progress * titles.length / 100).floor();
    return [
      for (var i = 0; i < titles.length; i++)
        RoadmapStep(id: -skillId * 100 - i, title: titles[i], done: i < done)
    ];
  }

  void saveStep(int skillId, String title, {int? stepId}) {
    if (title.trim().isEmpty || !_skills.any((s) => s.id == skillId)) return;
    _ensureToday();
    final steps = List.of(roadmapFor(skillId));
    if (stepId == null) {
      steps.add(RoadmapStep(id: growth.newId, title: title.trim()));
    } else {
      final i = steps.indexWhere((s) => s.id == stepId);
      if (i < 0) return;
      steps[i] = steps[i].copyWith(title: title.trim());
    }
    growth.roadmaps[skillId] = steps;
    _recordProgress(skillId);
    _changed();
  }

  void toggleStep(int skillId, int stepId) {
    _ensureToday();
    final steps = List.of(roadmapFor(skillId));
    final i = steps.indexWhere((s) => s.id == stepId);
    if (i < 0) return;
    steps[i] = steps[i].copyWith(done: !steps[i].done);
    growth.roadmaps[skillId] = steps;
    if (steps[i].done &&
        !growth.celebrations.contains('step:$skillId:$stepId')) {
      _learningLog[skillId] = [...?_learningLog[skillId], _day];
      _celebrate(
          'step:$skillId:$stepId',
          steps.every((s) => s.done)
              ? 'Roadmap дуусчихлаа! Өөрөөрөө бахархах мөч 🎊'
              : 'Нэг алхам урагшилчихлаа 😎');
    }
    _recordProgress(skillId);
    _changed();
  }

  void removeStep(int skillId, int stepId) {
    _ensureToday();
    growth.roadmaps[skillId] =
        roadmapFor(skillId).where((s) => s.id != stepId).toList();
    _recordProgress(skillId);
    _changed();
  }

  void reorderSteps(int skillId, int oldIndex, int newIndex) {
    final steps = List.of(roadmapFor(skillId));
    if (newIndex > oldIndex) newIndex--;
    if (oldIndex < 0 ||
        oldIndex >= steps.length ||
        newIndex < 0 ||
        newIndex >= steps.length) {
      return;
    }
    steps.insert(newIndex, steps.removeAt(oldIndex));
    growth.roadmaps[skillId] = steps;
    _changed();
  }

  void _recordProgress(int skillId) {
    final progress = growth.percent(skillId);
    growth.progressHistory.putIfAbsent(skillId, () => {})[_day] = progress;
    _skills = [
      for (final skill in _skills)
        skill.id == skillId ? skill.copyWith(progress: progress) : skill
    ];
  }

  void setReason(int skillId, String reason) {
    growth.reasons[skillId] = reason.trim();
    _changed();
  }

  void setTone(MessageTone value) {
    growth.tone = value;
    _changed();
  }

  void setAnimations(bool value) {
    growth.animations = value;
    _changed();
  }

  void setSchedule(String key, ReminderSchedule value) {
    if (value.enabled && value.days.isEmpty) {
      throw ArgumentError('Сануулах өдрөө сонгоно уу');
    }
    growth.schedules[key] = value;
    if (key.startsWith('task:')) {
      final id = int.tryParse(key.split(':').last);
      final time = value.enabled
          ? '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}'
          : null;
      tasks = [
        for (final task in tasks)
          if (task.id == id)
            Task(
                id: task.id,
                title: task.title,
                due: task.due,
                time: time,
                done: task.done,
                doneOn: task.doneOn)
          else
            task,
      ];
    }
    if (!value.enabled) growth.snoozes.remove(key);
    _changed();
  }

  void snooze(String key, DateTime until) {
    growth.snoozes[key] = until;
    _changed();
  }

  void clearSnooze(String key) {
    if (growth.snoozes.remove(key) != null) _changed();
  }

  void requestNavigation(String key) {
    navigationTarget = key;
    notifyListeners();
  }

  List<LearningNote> notesFor(int skillId, {int? stepId}) => growth.notes
      .where(
          (n) => n.skillId == skillId && (stepId == null || n.stepId == stepId))
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  void saveNote(int skillId, String text, String link,
      {int? stepId, int? noteId}) {
    if (text.trim().isEmpty) throw ArgumentError('Тэмдэглэлээ бичээрэй');
    if (!validResourceLink(link)) {
      throw ArgumentError('http:// эсвэл https:// холбоос оруулна уу');
    }
    final old = growth.notes.where((n) => n.id == noteId).firstOrNull;
    if (noteId != null && old == null) return;
    growth.notes.removeWhere((n) => n.id == noteId);
    growth.notes.add(LearningNote(
        id: noteId ?? growth.newId,
        skillId: skillId,
        stepId: old?.stepId ?? stepId,
        text: text.trim(),
        link: link.trim(),
        createdAt: old?.createdAt ?? now));
    _changed();
  }

  void removeNote(int id) {
    growth.notes.removeWhere((n) => n.id == id);
    _changed();
  }

  void saveLetter(String text, DateTime deliverAt, {int? letterId}) {
    if (text.trim().isEmpty || !deliverAt.isAfter(now)) {
      throw ArgumentError('Зурвасаа бичээд ирээдүйн цаг сонгоно уу');
    }
    final old = growth.letters.where((l) => l.id == letterId).firstOrNull;
    if (old != null && !old.deliverAt.isAfter(now)) {
      throw ArgumentError('Ирсэн зурвасыг өөрчлөхгүй');
    }
    growth.letters.removeWhere((l) => l.id == letterId);
    growth.letters.add(FutureLetter(
        id: letterId ?? growth.newId,
        text: text.trim(),
        deliverAt: deliverAt,
        createdAt: old?.createdAt ?? now));
    _changed();
  }

  void readLetter(int id) {
    final i = growth.letters.indexWhere((l) => l.id == id);
    if (i < 0 || growth.letters[i].deliverAt.isAfter(now)) return;
    final old = growth.letters[i];
    growth.letters[i] = FutureLetter(
        id: old.id,
        text: old.text,
        deliverAt: old.deliverAt,
        createdAt: old.createdAt,
        read: true);
    _changed();
  }

  void removeLetter(int id) {
    growth.letters.removeWhere((l) => l.id == id);
    _changed();
  }

  String get weeklyWin {
    final start = dateKey(addDays(now, -6));
    final sessions = _learningLog.values.fold<int>(0,
        (sum, log) => sum + log.where((d) => d.compareTo(start) >= 0).length);
    if (sessions > 0) {
      return 'Энэ 7 хоногт $sessions суралцах алхам хийжээ 🔥 Чимээгүйхэн урагшлаад л байна.';
    }
    final done = tasksCompletedOn(lastDays(now, 7).map(dateKey).toSet());
    if (done > 0) {
      return 'Энэ 7 хоногт $done ажил дуусгасан байна 😎 Өөртөө баяр хүргэе!';
    }
    final habits = growth.habitDays.values.fold<int>(
        0, (s, days) => s + days.where((d) => d.compareTo(start) >= 0).length);
    return habits > 0
        ? 'Энэ 7 хоногт өөрийнхөө төлөө $habits дадал хийжээ 🫶'
        : 'Өөрийн хэмнэлээр, нэг жижиг алхмаар 🌱';
  }

  void _celebrate(String key, String message) {
    if (!growth.celebrations.add(key)) return;
    celebrationMessage = message;
    if (growth.animations) celebrationRevision++;
  }

  /// Notification action-ыг давхар toggle хийхгүй, зөвхөн гүйцэтгэлийг нэмнэ.
  void applyHabitCompletion(int id, DateTime at) {
    final i = habits.indexWhere((h) => h.id == id);
    if (i < 0) return;
    final day = dateKey(at);
    final days = _habitDaysFor(habits[i]);
    if (habits[i].lastDone != null) days.add(habits[i].lastDone!);
    if (!days.add(day)) return;
    _ensureToday();
    final streak = dayStreak(days, now);
    final sorted = days.toList()..sort();
    habits[i] = Habit(
        id: id,
        title: habits[i].title,
        streak: streak,
        done: days.contains(_day),
        lastDone: sorted.last);
    if (day == _day) {
      _celebrate(
          'habit:$id:$day', 'Дадлаа хийчихлээ! Өөртөө нэг баяр хүргэ 😎');
    }
    _changed();
  }

  Set<String> _habitDaysFor(Habit habit) =>
      growth.habitDays.putIfAbsent(habit.id, () {
        final end =
            habit.lastDone == null ? null : parseDateKey(habit.lastDone!);
        return {
          if (end != null)
            for (var i = 0; i < habit.streak.clamp(0, 3660); i++)
              dateKey(addDays(end, -i))
        };
      });

  int _nextId(Iterable<int> ids) =>
      ids.fold<int>(0, (largest, id) => id > largest ? id : largest) + 1;
}

/// Provider багцгүйгээр төлөвийг мод даяар түгээх.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
