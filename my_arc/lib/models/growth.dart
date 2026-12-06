import 'data.dart';

enum MessageTone { fun, energetic, gentle, brief }

class RoadmapStep {
  const RoadmapStep({required this.id, required this.title, this.done = false});
  final int id;
  final String title;
  final bool done;
  RoadmapStep copyWith({String? title, bool? done}) =>
      RoadmapStep(id: id, title: title ?? this.title, done: done ?? this.done);
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'done': done};
  factory RoadmapStep.fromJson(Map<String, dynamic> j) => RoadmapStep(
      id: j['id'] as int, title: j['title'] as String, done: j['done'] == true);
}

class LearningNote {
  const LearningNote(
      {required this.id,
      required this.skillId,
      this.stepId,
      required this.text,
      required this.createdAt,
      this.link = ''});
  final int id, skillId;
  final int? stepId;
  final String text, link;
  final DateTime createdAt;
  Map<String, dynamic> toJson() => {
        'id': id,
        'skillId': skillId,
        'stepId': stepId,
        'text': text,
        'link': link,
        'createdAt': createdAt.toIso8601String()
      };
  factory LearningNote.fromJson(Map<String, dynamic> j) => LearningNote(
      id: j['id'] as int,
      skillId: j['skillId'] as int,
      stepId: j['stepId'] as int?,
      text: j['text'] as String,
      link: j['link'] as String? ?? '',
      createdAt: DateTime.parse(j['createdAt'] as String));
}

class FutureLetter {
  const FutureLetter(
      {required this.id,
      required this.text,
      required this.deliverAt,
      required this.createdAt,
      this.read = false});
  final int id;
  final String text;
  final DateTime deliverAt, createdAt;
  final bool read;
  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'deliverAt': deliverAt.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'read': read
      };
  factory FutureLetter.fromJson(Map<String, dynamic> j) => FutureLetter(
      id: j['id'] as int,
      text: j['text'] as String,
      deliverAt: DateTime.parse(j['deliverAt'] as String),
      createdAt: DateTime.parse(j['createdAt'] as String),
      read: j['read'] == true);
}

class ReminderSchedule {
  ReminderSchedule(
      {this.enabled = false, this.hour = 9, this.minute = 0, List<int>? days})
      : days = List.unmodifiable(days ?? [1, 2, 3, 4, 5, 6, 7]);
  final bool enabled;
  final int hour, minute;
  final List<int> days;
  ReminderSchedule copyWith(
          {bool? enabled, int? hour, int? minute, List<int>? days}) =>
      ReminderSchedule(
          enabled: enabled ?? this.enabled,
          hour: hour ?? this.hour,
          minute: minute ?? this.minute,
          days: days ?? this.days);
  Map<String, dynamic> toJson() =>
      {'enabled': enabled, 'hour': hour, 'minute': minute, 'days': days};
  factory ReminderSchedule.fromJson(Map<String, dynamic> j) => ReminderSchedule(
      enabled: j['enabled'] == true,
      hour: (j['hour'] as int? ?? 9).clamp(0, 23),
      minute: (j['minute'] as int? ?? 0).clamp(0, 59),
      days: (j['days'] as List? ?? [1, 2, 3, 4, 5, 6, 7])
          .whereType<int>()
          .where((d) => d >= 1 && d <= 7)
          .toSet()
          .toList());
}

class GrowthData {
  int nextId = 1;
  MessageTone tone = MessageTone.fun;
  bool animations = true;
  final Map<int, List<RoadmapStep>> roadmaps = {};
  final Map<int, String> reasons = {};
  final Map<String, ReminderSchedule> schedules = {};
  final List<LearningNote> notes = [];
  final List<FutureLetter> letters = [];
  final Set<String> celebrations = {};
  final Map<int, Set<String>> habitDays = {};
  final Map<int, Map<String, int>> progressHistory = {};
  final Map<String, DateTime> snoozes = {};
  int get newId => nextId++;
  ReminderSchedule scheduleFor(String key) =>
      schedules[key] ??
      ReminderSchedule(
          hour: key == 'evening'
              ? 21
              : key == 'morning'
                  ? 8
                  : 19);
  int percent(int skillId) {
    final steps = roadmaps[skillId] ?? [];
    return steps.isEmpty
        ? 0
        : (steps.where((s) => s.done).length * 100 / steps.length).round();
  }

  Map<String, dynamic> toJson() => {
        'nextId': nextId,
        'tone': tone.name,
        'animations': animations,
        'roadmaps': {
          for (final e in roadmaps.entries)
            '${e.key}': e.value.map((s) => s.toJson()).toList()
        },
        'reasons': {for (final e in reasons.entries) '${e.key}': e.value},
        'schedules': {
          for (final e in schedules.entries) e.key: e.value.toJson()
        },
        'notes': notes.map((n) => n.toJson()).toList(),
        'letters': letters.map((l) => l.toJson()).toList(),
        'celebrations': celebrations.toList(),
        'habitDays': {
          for (final e in habitDays.entries) '${e.key}': e.value.toList()
        },
        'progressHistory': {
          for (final e in progressHistory.entries) '${e.key}': e.value
        },
        'snoozes': {
          for (final e in snoozes.entries) e.key: e.value.toIso8601String()
        },
      };
  factory GrowthData.fromJson(Map<String, dynamic>? j) {
    final g = GrowthData();
    if (j == null) return g;
    // Өгөгдөл эвдэрсэн нэг бичлэг бусад тэмдэглэлийг унагахгүй.
    void read(void Function() f) {
      try {
        f();
      } on Object {/* retain other entries */}
    }

    read(() => g.nextId = (j['nextId'] as int? ?? 1).clamp(1, 1 << 30));
    read(() => g.tone = MessageTone.values.byName(j['tone'] as String));
    g.animations = j['animations'] != false;
    for (final e in (j['roadmaps'] as Map? ?? {}).entries) {
      read(() => g.roadmaps[int.parse('${e.key}')] = (e.value as List)
          .map((v) => RoadmapStep.fromJson(Map<String, dynamic>.from(v as Map)))
          .toList());
    }
    for (final e in (j['reasons'] as Map? ?? {}).entries) {
      read(() => g.reasons[int.parse('${e.key}')] = e.value as String);
    }
    for (final e in (j['schedules'] as Map? ?? {}).entries) {
      read(() => g.schedules['${e.key}'] =
          ReminderSchedule.fromJson(Map<String, dynamic>.from(e.value as Map)));
    }
    for (final v in j['notes'] as List? ?? []) {
      read(() => g.notes
          .add(LearningNote.fromJson(Map<String, dynamic>.from(v as Map))));
    }
    for (final v in j['letters'] as List? ?? []) {
      read(() => g.letters
          .add(FutureLetter.fromJson(Map<String, dynamic>.from(v as Map))));
    }
    g.celebrations
        .addAll((j['celebrations'] as List? ?? []).whereType<String>());
    for (final e in (j['habitDays'] as Map? ?? {}).entries) {
      read(() => g.habitDays[int.parse('${e.key}')] =
          (e.value as List).cast<String>().toSet());
    }
    for (final e in (j['progressHistory'] as Map? ?? {}).entries) {
      read(() => g.progressHistory[int.parse('${e.key}')] =
          Map<String, int>.from(e.value as Map));
    }
    for (final e in (j['snoozes'] as Map? ?? {}).entries) {
      read(() => g.snoozes['${e.key}'] = DateTime.parse(e.value as String));
    }
    final ids = [
      ...g.notes.map((n) => n.id),
      ...g.letters.map((l) => l.id),
      ...g.roadmaps.values.expand((s) => s).map((s) => s.id)
    ];
    for (final id in ids) {
      if (id >= g.nextId) g.nextId = id + 1;
    }
    return g;
  }
  GrowthData();
}

bool validResourceLink(String value) {
  if (value.trim().isEmpty) return true;
  final uri = Uri.tryParse(value.trim());
  return uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.isNotEmpty;
}

String encouragement(MessageTone tone, String key, DateTime day,
    {String reason = ''}) {
  const morning = [
    'Өглөөний мэнд ээ ☀️ Өнөөдөр нэг жижиг юм амжуулаад өөрөөрөө жаахан бахархчихъя.',
    'Шинэ өдөр, шинэ боломж 😎 Өнөөдөр чиний өдөр. Өөрийнхөө талд нэг алхам!',
    'Өглөөний мэнд! Бүгдийг хийх албагүй. Эхний жижиг алхмаа хийчихье 🌱',
    'Өнөөдрийн гол дүр сэрчихсэн үү? ☀️ Өөрийн хэмнэлээр эхэлье.',
    'Өчигдрийг нөхөх шаардлагагүй. Өнөөдрөөс нэг жижиг юм хийе 🫶',
    'Шинэ өдрийн мэнд! Хийж чадах жижиг зүйлээсээ эхэл 😌',
    'Өөрийнхөө төлөө цаг гаргах өдөр ирлээ. Сайхан эхлүүлье ✨',
  ];
  const evening = [
    'Өнөөдрийн ээлж дууслаа 🌙 Дуусаагүй юм байж л байг. Сайхан амраарай.',
    'Өнөөдөр ямар ч өдөр байсан, одоо өөртөө жаахан зөөлөн хандаарай 🫶',
    'Батарейгаа цэнэглэх цаг 🔋 Маргааш үргэлжлүүлж болно. Сайхан амар!',
    'Өөрийнхөө талд байсанд баярлалаа. Одоо тайван амраарай 🌙',
    'Өнөөдрийг энд хүргэчихлээ 😌 Өөртөө баярлаад амаръя.',
    'Бүхнийг амжуулах албагүй шүү. Чамд амралт хэрэгтэй 🌙',
    'Өнөөдрийн хуудас хаагдлаа. Маргааш дахиад нэг шинэ хуудас ✨',
  ];
  if (key == 'letter') {
    return 'Өнгөрсөн үеийн чи зурвас үлдээжээ 👀 Нээгээд үзэх үү?';
  }
  if (reason.isNotEmpty && day.day % 3 == 0) {
    return 'Чи “$reason” гэж бичсэн. Өнөөдөр 5 минут өөртөө гаргая 🌱';
  }
  if (tone == MessageTone.brief) {
    return key == 'morning'
        ? 'Шинэ өдрийн мэнд ☀️'
        : key == 'evening'
            ? 'Сайхан амраарай 🌙'
            : 'Өөрийнхөө төлөө нэг жижиг алхам.';
  }
  if (tone == MessageTone.gentle) {
    return key == 'evening'
        ? 'Өөртөө зөөлөн хандаарай. Тайван амар 🌙'
        : 'Өөрийн хэмнэлээр, нэг жижиг алхмаар 🌱';
  }
  if (tone == MessageTone.energetic) {
    return key == 'evening'
        ? 'Өнөөдрийн ээлж дууслаа! Одоо цэнэглэгдье 🔋'
        : 'За, өнөөдрийн жижиг ялалтаа авчихъя 🔥';
  }
  if (key == 'morning') return morning[(day.day - 1) % morning.length];
  if (key == 'evening') return evening[(day.day - 1) % evening.length];
  if (key.startsWith('task:')) {
    return 'Ажлын цаг ирлээ 😎 Нэг жижиг алхмаас эхэлчихье.';
  }
  return key.startsWith('habit:')
      ? 'Дадлын цаг ирлээ 😎 Жижигхэн юм хийчихээд өөрөөрөө бахархчихъя.'
      : 'Сурах цаг болчихлоо 👀 Өнөөдрийн 5 минутаа хийчих үү?';
}

String shortDay(DateTime day) =>
    '${dateKey(day)} · ${day.hour.toString().padLeft(2, '0')}:${day.minute.toString().padLeft(2, '0')}';
