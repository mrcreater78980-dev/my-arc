// screens.tsx доторх AreaChart, DonutChart → CustomPainter
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/data.dart';
import '../models/learning.dart';
import '../theme.dart';

class AreaChart extends StatelessWidget {
  const AreaChart({
    super.key,
    required this.values,
    this.monthly = false,
    this.color = AppColors.blue,
    this.labels,
  });

  final List<int> values;
  final bool monthly;
  final Color color;

  /// Доорх тэнхлэгийн шошго. Өгөөгүй бол долоо хоногийн өдрүүд.
  final List<String>? labels;

  static const _weekLabels = ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'];
  static const _monthLabels = ['1', '5', '10', '15', '20', '25', '30'];

  @override
  Widget build(BuildContext context) {
    final shown = labels ?? (monthly ? _monthLabels : _weekLabels);
    final desc = [
      for (var i = 0; i < values.length && i < shown.length; i++)
        '${shown[i]} ${values[i]}%'
    ].join(', ');
    return Semantics(
      label: '${monthly ? 'Сарын' : 'Долоо хоногийн'} ахиц: $desc',
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 300 / 126,
            child: CustomPaint(painter: _AreaPainter(values, color)),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final l in shown)
                Text(l,
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AreaPainter extends CustomPainter {
  _AreaPainter(this.values, this.color);
  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // 300×126 viewBox-оор тооцоод бодит хэмжээ рүү масштаблана.
    canvas.save();
    canvas.scale(size.width / 300, size.height / 126);

    final grid = Paint()
      ..color = const Color(0xFFD5DEF2)
      ..strokeWidth = 1;
    for (final y in [20.0, 52.0, 84.0, 117.0]) {
      for (double x = 8; x < 292; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 3, 292), y), grid);
      }
    }

    final g = chartGeometry(values);
    if (g.points.isEmpty) {
      canvas.restore();
      return;
    }
    final line = Path()..moveTo(g.points.first.dx, g.points.first.dy);
    for (final s in g.segments) {
      line.cubicTo(s.c1.dx, s.c1.dy, s.c2.dx, s.c2.dy, s.end.dx, s.end.dy);
    }
    final area = Path.from(line)
      ..lineTo(g.points.last.dx, g.baseline)
      ..lineTo(g.points.first.dx, g.baseline)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .19), color.withValues(alpha: .015)],
        ).createShader(const Rect.fromLTWH(0, 0, 300, 126)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );
    final end = g.points.last;
    canvas.drawCircle(end, 6, Paint()..color = Colors.white);
    canvas.drawCircle(end, 4.5, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AreaPainter old) =>
      old.values != values || old.color != color;
}

const donutColors = [
  AppColors.blue,
  AppColors.teal,
  AppColors.violet,
  AppColors.orange
];

/// Чиглэл тус бүрийн ахицыг (0–100%) баганаар харуулна.
class SkillBarChart extends StatelessWidget {
  const SkillBarChart(
      {super.key, required this.skills, this.onSelect, this.height = 140});

  final List<Skill> skills;
  final ValueChanged<Skill>? onSelect;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (skills.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text('Чиглэл нэмээд суралцаж эхлэхэд ахиц энд харагдана.',
            style: TextStyle(color: AppColors.secondary)),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < skills.length; i++)
          Expanded(
            child: Semantics(
              button: onSelect != null,
              label:
                  '${skills[i].title}, ${skills[i].progress.clamp(0, 100)} хувь',
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onSelect == null ? null : () => onSelect!(skills[i]),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    children: [
                      Text('${skills[i].progress.clamp(0, 100)}%',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Container(
                        height: height,
                        width: 30,
                        alignment: Alignment.bottomCenter,
                        decoration: BoxDecoration(
                          color: donutColors[i % donutColors.length]
                              .withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Container(
                          key: ValueKey('skill-bar-${skills[i].id}'),
                          height:
                              height * skills[i].progress.clamp(0, 100) / 100,
                          decoration: BoxDecoration(
                            color: donutColors[i % donutColors.length],
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(skills[i].title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
