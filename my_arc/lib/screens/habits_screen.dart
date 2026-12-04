import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../widgets/components.dart';
import '../widgets/growth_editors.dart';
import '../theme.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key, required this.onAdd});
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GlassCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Өнөөдрийн жижиг халамж 🌱',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Text('${state.habitDone} / ${state.habits.length} дадал',
            style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.teal)),
        const SizedBox(height: 12),
        ProgressBar(
            value: state.habits.isEmpty
                ? 0
                : state.habitDone * 100 / state.habits.length,
            color: 'teal'),
        const SizedBox(height: 10),
        const Text('Өнжсөн ч эргээд үргэлжлүүлж болно. Өөрийн хэмнэлээр 😌',
            style: TextStyle(color: AppColors.secondary)),
      ])),
      const SizedBox(height: 24),
      SectionHeading(
          title: 'Миний дадлууд',
          count: '${state.habits.length} дадал',
          link: 'Дадал нэмэх',
          onTap: onAdd),
      if (state.habits.isEmpty)
        GlassCard(
            child: Column(children: [
          const Text('Өөрийнхөө төлөө хийх нэг жижиг зүйлээ нэмье 🫶',
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Эхний дадлаа нэмэх')),
        ])),
      for (final habit in state.habits)
        Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  ListRow(
                      title: habit.title,
                      checked: habit.done,
                      onChanged: () => state.toggleHabit(habit.id),
                      trailing: Streak(days: habit.streak)),
                  ScheduleTile(
                      target: 'habit:${habit.id}',
                      title: 'Сануулах цаг, өдрүүд'),
                ]))),
      const BottomNote(text: 'Өөрийнхөө талд өдөр бүр 🫶'),
    ]);
  }
}
