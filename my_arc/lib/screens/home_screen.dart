import 'package:flutter/material.dart';

import '../models/data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/components.dart';
import '../widgets/growth_home.dart';
import 'navigation.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onNavigate});
  final ValueChanged<AppPage> onNavigate;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final tasks = state.tasks;
    final habits = state.habits;
    final skills = state.skills;
    final todayTasks = filterTasks(tasks, TaskFilter.today);
    final waiting = todayTasks.where((t) => !t.done).length;
    final featuredTasks = [
      ...todayTasks.where((t) => !t.done),
      ...todayTasks.where((t) => t.done)
    ].take(3);
    final featuredHabits = habits.take(3);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _OverviewCard(),
        const SizedBox(height: 28),
        const GrowthHome(),
        ResponsivePair(
          first: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeading(
                title: 'Өнөөдрийн ажил',
                link: 'Бүгдийг харах',
                onTap: () => onNavigate(AppPage.tasks),
              ),
              GlassCard(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                child: Column(
                  children: [
                    if (todayTasks.isEmpty)
                      _EmptyHint(
                        text: 'Өнөөдөр ажил алга. Эхний ажлаа нэмээрэй.',
                        onTap: () => onNavigate(AppPage.tasks),
                      ),
                    for (final task in featuredTasks)
                      ListRow(
                        title: task.title,
                        checked: task.done,
                        onChanged: () => state.toggleTask(task.id),
                        trailing:
                            task.time == null ? null : TimeLabel(task.time),
                      ),
                    _Footnote(
                      dot: const Color(0xFF7A9FF8),
                      text: waiting == 0 && todayTasks.isNotEmpty
                          ? 'Өнөөдрийн ажлууд дууслаа!'
                          : '$waiting ажил таныг хүлээж байна',
                      icon: Icons.arrow_forward_rounded,
                    ),
                  ],
                ),
              ),
            ],
          ),
          second: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeading(
                title: 'Өнөөдрийн дадал',
                link: 'Бүгдийг харах',
                onTap: () => onNavigate(AppPage.habits),
              ),
              GlassCard(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                child: Column(
                  children: [
                    if (habits.isEmpty)
                      _EmptyHint(
                        text: 'Дадал алга. Өдөр бүр хийх зүйлээ нэмээрэй.',
                        onTap: () => onNavigate(AppPage.habits),
                      ),
                    for (final habit in featuredHabits)
                      ListRow(
                        title: habit.title,
                        checked: habit.done,
                        onChanged: () => state.toggleHabit(habit.id),
                        trailing: Streak(days: habit.streak),
                      ),
                    const _Footnote(
                      dot: Color(0xFF61CFBE),
                      text: 'Өдөр бүрийн жижиг ялалт',
                      icon: Icons.local_florist_outlined,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        SectionHeading(
          title: 'Миний чиглэлүүд',
          count: '${skills.length} чиглэл',
          link: 'Чиглэл нэмэх',
          onTap: () => onNavigate(AppPage.skills),
        ),
        if (skills.isEmpty)
          GlassCard(
            child: _EmptyHint(
              text:
                  'Таны орон зай хоосон байна. Өөрийн хүссэн чиглэлээ нэмээрэй.',
              onTap: () => onNavigate(AppPage.skills),
            ),
          ),
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 1000 ? 5 : (c.maxWidth >= 640 ? 3 : 2);
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: skills.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 196,
            ),
            itemBuilder: (context, i) {
              final skill = skills[i];
              return SkillCard(
                  skill: skill, onTap: () => openSkill(context, skill));
            },
          );
        }),
        const BottomNote(
            text: 'Өнөөдрийн хичээл зүтгэл, маргаашийн шинэ боломж.'),
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.add_circle_outline_rounded,
                size: 20, color: AppColors.blue),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Footnote extends StatelessWidget {
  const _Footnote({required this.dot, required this.text, required this.icon});
  final Color dot;
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.only(top: 12),
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFE8EDF8)))),
      child: Row(
        children: [
          SmallDot(color: dot),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondary)),
          ),
          Icon(icon, size: 14, color: AppColors.faint),
        ],
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final progress = state.progress;
    final streak = state.activeStreak;

    final daily = Row(
      children: [
        ProgressRing(value: progress.percent, size: 90, stroke: 7),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Өнөөдрийн ахиц',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('${progress.total}-оос ${progress.done} нь хийгдсэн',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.secondary)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Flexible(
                    child: Text(_dailyMessage(progress),
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.positive)),
                  ),
                  if (progress.done > 0)
                    const Icon(Icons.north_east_rounded,
                        size: 13, color: AppColors.positive),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          daily,
          const SizedBox(height: 18),
          Streak(days: streak, pill: true, label: 'өдөр дараалан'),
        ],
      ),
    );
  }
}

String _dailyMessage(DailyProgress progress) {
  if (progress.total == 0) return 'Ажил, дадлаа нэмээд эхэлцгээе';
  if (progress.done == 0) return 'Эхний алхмаа хийцгээе';
  if (progress.done == progress.total) return 'Өнөөдрийнхөө бүгдийг хийлээ!';
  if (progress.percent >= 50) return 'Сайн явж байна!';
  return 'Үргэлжлүүлээрэй!';
}
