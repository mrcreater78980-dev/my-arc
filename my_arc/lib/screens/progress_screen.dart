import 'package:flutter/material.dart';

import '../models/data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/components.dart';
import 'navigation.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final monthly = state.period == ReportPeriod.month;
    final now = state.now;
    final length = monthly ? 30 : 7;

    // Энэ үе ба өмнөх ижил урттай үеийн өдрүүд (хуучнаас шинэ рүү).
    final days = lastDays(now, length);
    final previousDays = lastDays(now, length, offset: length);
    final dayKeys = [for (final day in days) dateKey(day)];
    final previousKeys = [for (final day in previousDays) dateKey(day)];

    int average(List<String> keys) => keys.isEmpty
        ? 0
        : (keys.fold<int>(0, (sum, key) => sum + state.historyFor(key)) /
                keys.length)
            .round();

    final done = state.tasksCompletedOn(dayKeys.toSet());
    final activeDays = dayKeys.where((key) => state.historyFor(key) > 0).length;
    final averagePercent = average(dayKeys);
    final change = averagePercent - average(previousKeys);

    // 7 хоног: өдөр бүр. Сар: 5 хоногоор 6 бүлэг.
    final List<int> chartValues;
    final List<String> chartLabels;
    if (monthly) {
      chartValues = [
        for (var i = 0; i < 6; i++) average(dayKeys.sublist(i * 5, i * 5 + 5))
      ];
      chartLabels = [
        for (var i = 0; i < 6; i++)
          '${days[i * 5 + 4].month}/${days[i * 5 + 4].day}'
      ];
    } else {
      chartValues = [for (final key in dayKeys) state.historyFor(key)];
      chartLabels = [for (final day in days) weekdayShort[day.weekday - 1]];
    }

    final topSkills = ([...state.skills]
          ..sort((a, b) => b.progress.compareTo(a.progress)))
        .take(4)
        .toList();
    final topHabits = ([...state.habits]
          ..sort((a, b) => b.streak.compareTo(a.streak)))
        .take(3)
        .toList();

    final chartCard = GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                  child: _PanelTitle(monthly
                      ? 'Сүүлийн 30 хоногийн ахиц'
                      : 'Сүүлийн 7 хоногийн ахиц')),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F6EC),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('$averagePercent%',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.positive)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AreaChart(monthly: monthly, values: chartValues, labels: chartLabels),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: change >= 0
                      ? const Color(0xFFE2F6EC)
                      : const Color(0xFFEEF1F7),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  change >= 0
                      ? Icons.north_east_rounded
                      : Icons.south_east_rounded,
                  size: 13,
                  color: change >= 0 ? AppColors.positive : AppColors.secondary,
                ),
              ),
              const SizedBox(width: 8),
              Text(monthly ? 'Өмнөх 30 хоногоос ' : 'Өмнөх 7 хоногоос ',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.secondary)),
              Text('${change >= 0 ? '+' : '−'}${change.abs()}%',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: change >= 0
                          ? AppColors.positive
                          : AppColors.secondary)),
            ],
          ),
        ],
      ),
    );

    final donutCard = GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Expanded(child: _PanelTitle('Чиглэл тус бүрийн ахиц')),
              IconBadge(
                  icon: Icons.track_changes_rounded,
                  color: 'neutral',
                  size: 15,
                  box: 30),
            ],
          ),
          const SizedBox(height: 18),
          SkillBarChart(
              skills: topSkills,
              onSelect: (skill) => openSkill(context, skill)),
        ],
      ),
    );

    const rankColors = ['orange', 'blue', 'violet'];
    final bestHabits = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(title: 'Хамгийн сайн дадал'),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Column(
            children: [
              if (topHabits.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Дадал нэмээд тэмдэглэж эхлэхэд энд харагдана.',
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.secondary)),
                ),
              for (var i = 0; i < topHabits.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      IconBadge(
                          icon: Icons.menu_book_rounded,
                          color: rankColors[i],
                          size: 16,
                          box: 34),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(topHabits[i].title,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                      Streak(days: topHabits[i].streak, pill: true),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 10,
          spacing: 12,
          children: [
            FilterTabs<ReportPeriod>(
              items: const [
                (ReportPeriod.week, '7 хоног'),
                (ReportPeriod.month, 'Сар')
              ],
              selected: state.period,
              onSelect: state.setPeriod,
            ),
            Text(rangeLabel(days.first, days.last),
                style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted)),
          ],
        ),
        const SizedBox(height: 16),
        ThreeStats(children: [
          StatCard(
              icon: Icons.check_rounded,
              color: 'blue',
              label: 'Хийсэн ажил',
              value: '$done'),
          StatCard(
              icon: Icons.track_changes_rounded,
              color: 'teal',
              label: 'Идэвхтэй өдөр',
              value: '$activeDays',
              unit: '/$length'),
          StatCard(
              icon: Icons.local_fire_department_outlined,
              color: 'violet',
              label: 'Дараалсан өдөр',
              value: '${state.activeStreak}'),
        ]),
        const SizedBox(height: 20),
        LayoutBuilder(builder: (context, c) {
          if (c.maxWidth >= 900) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: chartCard),
                const SizedBox(width: 20),
                Expanded(
                  flex: 2,
                  child: Column(children: [
                    donutCard,
                    const SizedBox(height: 20),
                    bestHabits
                  ]),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              chartCard,
              const SizedBox(height: 20),
              donutCard,
              const SizedBox(height: 24),
              bestHabits
            ],
          );
        }),
      ],
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: -.4));
}
