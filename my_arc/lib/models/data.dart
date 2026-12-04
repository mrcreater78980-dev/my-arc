// data.ts → Dart
enum AppPage { home, tasks, habits, skills, progress }

enum TaskFilter { today, planned, completed }

const String todayLabel = 'Өнөөдөр';

/// Огноогүй хадгалагдсан хуучин суралцах сешнүүдэд өгөх огноо.
const String legacyDateKey = '2000-01-01';

// ---------------------------------------------------------------- Огноо

String _two(int value) => value.toString().padLeft(2, '0');

/// Орон нутгийн цагаар 'yyyy-MM-dd'. Тэмдэгт мөрөөр харьцуулахад дараалал зөв гарна.
String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${_two(date.month)}-${_two(date.day)}';

/// Өдөр нэмэх/хасах (цагийг хаяж, шөнө дундаар).
DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

DateTime? parseDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  return DateTime(year, month, day);
}

/// Өнөөдрийг оролцуулаад сүүлийн [count] өдөр, хуучнаас шинэ рүү.
/// [offset] нь хэдэн өдрөөр өмнө төгсөхийг заана (өмнөх 7 хоног: offset = 7).
List<DateTime> lastDays(DateTime now, int count, {int offset = 0}) => [
      for (var i = count - 1; i >= 0; i--) addDays(now, -(i + offset)),
    ];

const List<String> weekdayShort = ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'];
const List<String> weekdayLong = [
  'Даваа',
  'Мягмар',
  'Лхагва',
  'Пүрэв',
  'Баасан',
  'Бямба',
  'Ням'
];

String monthDayLabel(DateTime date) => '${date.month} сарын ${date.day}';

String longDateLabel(DateTime date) =>
    '${monthDayLabel(date)}, ${weekdayLong[date.weekday - 1]}';

String rangeLabel(DateTime start, DateTime end) => start.month == end.month
    ? '${start.month} сарын ${start.day}–${end.day}'
    : '${monthDayLabel(start)} – ${monthDayLabel(end)}';

/// [now]-оос (эсвэл өчигдрөөс) хойш тасралтгүй идэвхтэй байсан өдрийн тоо.
int dayStreak(Set<String> activeDays, DateTime now) {
  var cursor = DateTime(now.year, now.month, now.day);
  if (!activeDays.contains(dateKey(cursor))) cursor = addDays(cursor, -1);
  var count = 0;
  while (activeDays.contains(dateKey(cursor))) {
    count++;
    cursor = addDays(cursor, -1);
  }
  return count;
}

// ---------------------------------------------------------------- Загварууд

class Task {
  final int id;
  final String title;
  final String due;
  final String? time;
  final bool done;

  /// Дууссан өдөр ('yyyy-MM-dd').
  final String? doneOn;

  const Task({
    required this.id,
    required this.title,
    required this.due,
    this.time,
    required this.done,
    this.doneOn,
  });

  Task copyWith({bool? done}) => Task(
      id: id,
      title: title,
      due: due,
      time: time,
      done: done ?? this.done,
      doneOn: doneOn);

  /// Тэмдэглэх эсвэл буцаах. Өмнөх өдөр дууссан ажлыг буцаавал өнөөдрийн жагсаалтад орно.
  Task toggled(String today) => done
      ? Task(
          id: id,
          title: title,
          due: doneOn == today ? due : todayLabel,
          time: time,
          done: false)
      : Task(
          id: id,
          title: title,
          due: due,
          time: time,
          done: true,
          doneOn: today);

  /// Өмнөх өдөр дууссан "Өнөөдөр"-ийн ажлыг өнөөдрийн жагсаалтаас гаргана.
  Task rolledOver(String today) {
    final finishedOn = doneOn;
    if (!done ||
        due != todayLabel ||
        finishedOn == null ||
        finishedOn == today) {
      return this;
    }
    final date = parseDateKey(finishedOn);
    return Task(
      id: id,
      title: title,
      due: date == null ? finishedOn : monthDayLabel(date),
      time: time,
      done: true,
      doneOn: finishedOn,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'due': due,
        'time': time,
        'done': done,
        'doneOn': doneOn,
      };

  factory Task.fromJson(Map<String, dynamic> json, {String? today}) {
    final done = json['done'] as bool;
    return Task(
      id: json['id'] as int,
      title: json['title'] as String,
      due: json['due'] as String,
      time: json['time'] as String?,
      done: done,
      // Хуучин өгөгдөлд огноо байгаагүй: дууссан ажлыг өнөөдөр дууссанд тооцно.
      doneOn: json['doneOn'] as String? ?? (done ? today : null),
    );
  }
}

class Habit {
  final int id;
  final String title;

  /// [lastDone] өдөр хүртэл дараалан хийсэн өдрийн тоо.
  final int streak;

  /// Өнөөдөр хийсэн эсэх.
  final bool done;

  /// Сүүлд хийсэн өдөр ('yyyy-MM-dd').
  final String? lastDone;

  const Habit({
    required this.id,
    required this.title,
    required this.streak,
    required this.done,
    this.lastDone,
  });

  Habit copyWith({bool? done}) => Habit(
      id: id,
      title: title,
      streak: streak,
      done: done ?? this.done,
      lastDone: lastDone);

  /// Шинэ өдөр: өнөөдөр ч, өчигдөр ч хийгээгүй бол дараалал тасарна.
  Habit normalized(String today, String yesterday) {
    final active = lastDone == today || lastDone == yesterday;
    return Habit(
      id: id,
      title: title,
      streak: active ? streak : 0,
      done: lastDone == today,
      lastDone: active ? lastDone : null,
    );
  }

  /// Өнөөдрийн тэмдэглэгээг нэмэх эсвэл буцаах.
  Habit toggled(String today, String yesterday) {
    if (done) {
      final previous = streak > 0 ? streak - 1 : 0;
      return Habit(
          id: id,
          title: title,
          streak: previous,
          done: false,
          lastDone: previous > 0 ? yesterday : null);
    }
    final continues = lastDone == yesterday;
    return Habit(
        id: id,
        title: title,
        streak: continues ? streak + 1 : 1,
        done: true,
        lastDone: today);
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'streak': streak,
        'done': done,
        'lastDone': lastDone,
      };

  factory Habit.fromJson(Map<String, dynamic> json,
      {required String today, required String yesterday}) {
    final streak = json['streak'] as int;
    final done = json['done'] as bool;
    return Habit(
      id: json['id'] as int,
      title: json['title'] as String,
      streak: streak,
      done: done,
      // Хуучин өгөгдөлд огноо байгаагүй: дарааллыг өчигдөр/өнөөдөр хүртэл үргэлжилсэнд тооцно.
      lastDone: json.containsKey('lastDone')
          ? json['lastDone'] as String?
          : (done ? today : (streak > 0 ? yesterday : null)),
    );
  }
}

class Skill {
  final int id;
  final String title;
  final String? technology;
  final int progress;
  final int change; // сүүлийн 7 хоногт нэмэгдсэн ахиц (%)
  final String color; // blue | violet | teal
  final String icon;
  final List<int> bars; // сүүлийн 7 өдрийн ахиц (%)

  const Skill({
    required this.id,
    required this.title,
    this.technology,
    required this.progress,
    required this.change,
    required this.color,
    required this.icon,
    required this.bars,
  });

  Skill copyWith({int? progress, int? change, List<int>? bars}) => Skill(
        id: id,
        title: title,
        technology: technology,
        progress: progress ?? this.progress,
        change: change ?? this.change,
        color: color,
        icon: icon,
        bars: bars ?? this.bars,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'technology': technology,
        'progress': progress,
        'change': change,
        'color': color,
        'icon': icon,
        'bars': bars,
      };

  factory Skill.fromJson(Map<String, dynamic> json) => Skill(
        id: json['id'] as int,
        title: json['title'] as String,
        technology: json['technology'] as String?,
        progress: json['progress'] as int,
        change: json['change'] as int,
        color: json['color'] as String,
        icon: json['icon'] as String,
        bars: (json['bars'] as List<dynamic>).cast<int>().toList(),
      );
}

const List<int> _emptyBars = [0, 0, 0, 0, 0, 0, 0];

/// Хуучин программчлалын чиглэлүүд. Шинэ бүртгэлд автоматаар нэмэхгүй.
const List<Skill> skillCatalog = [
  Skill(
    id: 1,
    title: 'Програмчлалын үндэс',
    technology: 'Python',
    progress: 0,
    change: 0,
    color: 'blue',
    icon: 'code',
    bars: _emptyBars,
  ),
  Skill(
    id: 2,
    title: 'Өгөгдлийн бүтэц ба алгоритм',
    progress: 0,
    change: 0,
    color: 'violet',
    icon: 'network',
    bars: _emptyBars,
  ),
  Skill(
    id: 3,
    title: 'Вэб хөгжүүлэлт',
    progress: 0,
    change: 0,
    color: 'teal',
    icon: 'globe',
    bars: _emptyBars,
  ),
  Skill(
    id: 4,
    title: 'Гар утасны апп',
    technology: 'Flutter, Dart',
    progress: 0,
    change: 0,
    color: 'blue',
    icon: 'phone',
    bars: _emptyBars,
  ),
  Skill(
    id: 5,
    title: 'Өгөгдлийн сан',
    technology: 'SQL',
    progress: 0,
    change: 0,
    color: 'violet',
    icon: 'database',
    bars: _emptyBars,
  ),
  Skill(
    id: 6,
    title: 'Git ба GitHub',
    progress: 0,
    change: 0,
    color: 'teal',
    icon: 'git',
    bars: _emptyBars,
  ),
  Skill(
    id: 7,
    title: 'Backend ба API',
    progress: 0,
    change: 0,
    color: 'blue',
    icon: 'server',
    bars: _emptyBars,
  ),
  Skill(
    id: 8,
    title: 'Программ хангамжийн зохиомж',
    progress: 0,
    change: 0,
    color: 'violet',
    icon: 'layers',
    bars: _emptyBars,
  ),
  Skill(
    id: 9,
    title: 'Тест ба алдаа засах',
    progress: 0,
    change: 0,
    color: 'teal',
    icon: 'bug',
    bars: _emptyBars,
  ),
  Skill(
    id: 10,
    title: 'Англи хэл ба карьер',
    progress: 0,
    change: 0,
    color: 'blue',
    icon: 'book',
    bars: _emptyBars,
  ),
];

List<Task> filterTasks(List<Task> tasks, TaskFilter filter) {
  switch (filter) {
    case TaskFilter.completed:
      return tasks.where((t) => t.done).toList();
    case TaskFilter.planned:
      return tasks.where((t) => t.due != todayLabel && !t.done).toList();
    case TaskFilter.today:
      return tasks.where((t) => t.due == todayLabel).toList();
  }
}

class DailyProgress {
  final int total;
  final int done;
  final int percent;

  const DailyProgress(
      {required this.total, required this.done, required this.percent});

  @override
  bool operator ==(Object other) =>
      other is DailyProgress &&
      other.total == total &&
      other.done == done &&
      other.percent == percent;

  @override
  int get hashCode => Object.hash(total, done, percent);

  @override
  String toString() =>
      'DailyProgress(total: $total, done: $done, percent: $percent)';
}

/// Өнөөдрийн ажил + дадлаас хэд нь хийгдсэн.
DailyProgress dailyProgress(List<Task> tasks, List<Habit> habits) {
  final today = tasks.where((t) => t.due == todayLabel).toList();
  final total = today.length + habits.length;
  final done =
      today.where((t) => t.done).length + habits.where((h) => h.done).length;
  return DailyProgress(
    total: total,
    done: done,
    percent: total == 0 ? 0 : (done / total * 100).round(),
  );
}

/// JS-ийн toLocaleString("en-US")-тэй адил: 2040 → "2,040"
String formatThousands(int value) {
  final s = value.abs().toString();
  final buf = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}
