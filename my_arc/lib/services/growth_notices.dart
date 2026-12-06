import '../models/data.dart';
import '../models/growth.dart';
import '../state/app_state.dart';

class GrowthNotice {
  const GrowthNotice(this.key, this.title, this.body, this.receipt);
  final String key, title, body, receipt;
}

bool noticeEligible(AppState state, String key, {DateTime? at}) {
  if (key.startsWith('task:')) {
    final id = int.tryParse(key.split(':').last);
    final today = at ?? state.now;
    return state.tasks.any((task) =>
        task.id == id &&
        !task.done &&
        (task.due == todayLabel ||
            task.due == dateKey(today) ||
            task.due == monthDayLabel(today)));
  }
  if (key.startsWith('habit:')) {
    final id = int.tryParse(key.split(':').last);
    return state.habits.any((h) => h.id == id && !h.done);
  }
  if (key.startsWith('skill:')) {
    final id = int.tryParse(key.split(':').last);
    return state.skills.any((s) => s.id == id && s.progress < 100);
  }
  if (key.startsWith('letter:')) {
    final id = int.tryParse(key.split(':').last);
    return state.growth.letters
        .any((l) => l.id == id && !l.read && !l.deliverAt.isAfter(state.now));
  }
  return key == 'morning' || key == 'evening' || key == 'test';
}

GrowthNotice makeNotice(AppState state, String key, String receipt) {
  String title = key == 'morning'
      ? 'Өглөөний мэнд ☀️'
      : key == 'evening'
          ? 'Сайхан амраарай 🌙'
          : 'MY ARC · Чиний жижиг алхам';
  String reason = '';
  if (key.startsWith('task:')) {
    title = state.tasks.firstWhere((t) => 'task:${t.id}' == key).title;
  }
  if (key.startsWith('habit:')) {
    title = state.habits.firstWhere((h) => 'habit:${h.id}' == key).title;
  }
  if (key.startsWith('skill:')) {
    final skill = state.skills.firstWhere((s) => 'skill:${s.id}' == key);
    title = 'Сурах цаг · ${skill.title}';
    reason = state.growth.reasons[skill.id] ?? '';
  }
  if (key.startsWith('letter:')) {
    return GrowthNotice(key, 'Өөрөөс чинь зурвас иржээ 💌',
        encouragement(state.growth.tone, 'letter', state.now), receipt);
  }
  return GrowthNotice(
      key,
      title,
      encouragement(state.growth.tone, key, state.now, reason: reason),
      receipt);
}

List<GrowthNotice> dueNotices(AppState state, DateTime now) {
  final result = <GrowthNotice>[];
  for (final e in state.growth.schedules.entries) {
    final s = e.value;
    if (!s.enabled ||
        !s.days.contains(now.weekday) ||
        !noticeEligible(state, e.key, at: now)) {
      continue;
    }
    final at = DateTime(now.year, now.month, now.day, s.hour, s.minute);
    final delay = now.difference(at);
    if (!delay.isNegative && delay.inMinutes < 10) {
      result.add(makeNotice(
          state, e.key, '${e.key}:${dateKey(now)}:${s.hour}:${s.minute}'));
    }
  }
  for (final letter in state.growth.letters) {
    if (!letter.read && !letter.deliverAt.isAfter(now)) {
      result.add(makeNotice(state, 'letter:${letter.id}',
          'letter:${letter.id}:${letter.deliverAt.toIso8601String()}'));
    }
  }
  for (final e in state.growth.snoozes.entries) {
    if (!e.value.isAfter(now) && noticeEligible(state, e.key, at: now)) {
      result.add(makeNotice(
          state, e.key, 'snooze:${e.key}:${e.value.toIso8601String()}'));
    }
  }
  return result;
}
