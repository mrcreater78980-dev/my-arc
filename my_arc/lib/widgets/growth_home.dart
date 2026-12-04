import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../screens/navigation.dart';
import '../screens/letters_screen.dart';
import 'components.dart';

class GrowthHome extends StatelessWidget {
  const GrowthHome({super.key});
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final next = [
      for (final skill in state.skills)
        if (state.roadmapFor(skill.id).any((s) => !s.done))
          (skill, state.roadmapFor(skill.id).firstWhere((s) => !s.done))
    ];
    final unread = state.growth.letters
        .where((l) => !l.read && !l.deliverAt.isAfter(state.now))
        .length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GlassCard(
          child: Row(children: [
        const Icon(Icons.favorite_rounded, color: AppColors.violet),
        const SizedBox(width: 12),
        Expanded(
            child: Text(state.weeklyWin,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, height: 1.5)))
      ])),
      const SizedBox(height: 12),
      GlassCard(
          padding: const EdgeInsets.all(8),
          onTap: () => openLetters(context),
          child: ListTile(
              leading: const Text('💌', style: TextStyle(fontSize: 26)),
              title: const Text('Ирээдүйн өөртөө',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(unread > 0
                  ? '$unread зурвас ирчихжээ. Нээгээд үзэх үү?'
                  : 'Өөртөө дулаан үг үлдээгээрэй.'),
              trailing: const Icon(Icons.chevron_right))),
      if (next.isNotEmpty) ...[
        const SizedBox(height: 24),
        const SectionHeading(title: 'Миний дараагийн жижиг алхам'),
        GlassCard(
            padding: const EdgeInsets.all(8),
            child: Column(children: [
              for (final entry in next.take(3))
                ListTile(
                  leading:
                      const Icon(Icons.route_outlined, color: AppColors.blue),
                  title: Text(entry.$2.title),
                  subtitle: Text(entry.$1.title),
                  onTap: () => openSkill(context, entry.$1),
                  trailing: const Icon(Icons.chevron_right),
                )
            ])),
      ],
      const SizedBox(height: 24),
    ]);
  }
}
