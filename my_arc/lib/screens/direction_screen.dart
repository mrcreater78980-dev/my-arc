import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/growth.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/components.dart';
import '../widgets/growth_editors.dart';
import '../widgets/layout.dart';
import 'navigation.dart';

class DirectionScreen extends StatelessWidget {
  const DirectionScreen({super.key, required this.skillId});
  final int skillId;
  Future<void> _note(BuildContext context,
      {RoadmapStep? step, LearningNote? note}) async {
    final state = AppScope.of(context);
    final values = await editFields(
        context,
        note == null ? 'Өнөөдөр юу сурсан бэ?' : 'Тэмдэглэл засах',
        [
          ('Өөрийн үгээр бичээрэй', note?.text ?? ''),
          ('Хэрэгтэй холбоос (заавал биш)', note?.link ?? ''),
        ],
        linkIndex: 1);
    if (values != null && context.mounted) {
      state.saveNote(skillId, values[0], values[1],
          stepId: step?.id, noteId: note?.id);
    }
  }

  Future<void> _step(BuildContext context, {RoadmapStep? step}) async {
    final state = AppScope.of(context);
    final values = await editFields(
        context,
        step == null ? 'Roadmap-д алхам нэмэх' : 'Алхам засах',
        [('Алхмын нэр', step?.title ?? '')]);
    if (values != null && context.mounted) {
      state.saveStep(skillId, values[0], stepId: step?.id);
    }
  }

  Widget _noteCard(BuildContext context, LearningNote note) {
    final state = AppScope.of(context);
    return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text(shortDay(note.createdAt),
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.muted))),
                    PopupMenuButton<String>(
                        tooltip: 'Тэмдэглэлийн үйлдэл',
                        onSelected: (action) async {
                          if (action == 'edit') {
                            await _note(context, note: note);
                          } else if (await confirmRemoval(
                                  context, 'Энэ тэмдэглэлийг устгах уу?') &&
                              context.mounted) {
                            state.removeNote(note.id);
                          }
                        },
                        itemBuilder: (_) => const [
                              PopupMenuItem(
                                  value: 'edit', child: Text('Засах')),
                              PopupMenuItem(
                                  value: 'delete', child: Text('Устгах'))
                            ])
                  ]),
                  SelectableText(note.text,
                      style: const TextStyle(fontSize: 14, height: 1.5)),
                  if (note.link.isNotEmpty)
                    Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: TextButton.icon(
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: Text(note.link,
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                            onPressed: () async {
                              if (!validResourceLink(note.link)) return;
                              final launched = await launchUrl(
                                  Uri.parse(note.link),
                                  mode: LaunchMode.externalApplication);
                              if (!launched && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content:
                                            Text('Холбоосыг нээж чадсангүй.')));
                              }
                            })),
                ])));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context),
        skill = AppScope.of(context).skillById(skillId);
    final steps = state.roadmapFor(skillId);
    final done = steps.where((s) => s.done).length;
    final notes = state.notesFor(skillId);
    final reason = state.growth.reasons[skillId] ?? '';
    return DetailScaffold(children: [
      BackHeader(title: skill.title),
      GlassCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
              child: Text('$done / ${steps.length} алхам дууссан',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700))),
          Text('${skill.progress}%',
              style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.blue))
        ]),
        const SizedBox(height: 12),
        ProgressBar(value: skill.progress),
        const SizedBox(height: 12),
        const Text('Өөрийн хэмнэлээр, нэг жижиг алхмаар 🌱',
            style: TextStyle(color: AppColors.secondary)),
        const SizedBox(height: 8),
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading:
                const Icon(Icons.favorite_outline, color: AppColors.violet),
            title: const Text('Би яагаад эхэлсэн бэ?',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            subtitle: Text(
                reason.isEmpty ? 'Өөрийн шалтгаанаа энд үлдээгээрэй.' : reason),
            trailing: const Icon(Icons.edit_outlined, size: 18),
            onTap: () async {
              final values = await editFields(context, 'Чиний эхэлсэн шалтгаан',
                  [('Яагаад энэ чиглэлийг сонгосон бэ?', reason)],
                  requiredFields: const {});
              if (values != null && context.mounted) {
                state.setReason(skillId, values[0]);
              }
            }),
        ScheduleTile(
            target: 'skill:$skillId', title: 'Суралцах цагаа сануулах'),
      ])),
      const SizedBox(height: 24),
      SectionHeading(
          title: 'Миний roadmap',
          count: '${steps.length} алхам',
          link: 'Алхам нэмэх',
          onTap: () => _step(context)),
      if (steps.isEmpty)
        GlassCard(
            child: Column(children: [
          const Icon(Icons.route_outlined, size: 40, color: AppColors.blue),
          const SizedBox(height: 12),
          const Text('Замналаа өөрөө зохиоё',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text(
              'Хаанаас эхлэх вэ? Жижиг алхмуудаа бичээд, хийснээ тэмдэглээрэй.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondary)),
          const SizedBox(height: 16),
          FilledButton.icon(
              onPressed: () => _step(context),
              icon: const Icon(Icons.add),
              label: const Text('Эхний алхмаа нэмэх')),
        ])),
      if (steps.isNotEmpty)
        GlassCard(
            padding: const EdgeInsets.all(8),
            child: ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: steps.length,
              onReorderItem: (a, b) =>
                  state.reorderSteps(skillId, a, b > a ? b + 1 : b),
              itemBuilder: (context, i) {
                final step = steps[i],
                    stepNotes = state.notesFor(skillId, stepId: steps[i].id);
                return Material(
                    key: ValueKey('roadmap-${step.id}'),
                    color: Colors.transparent,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                ReorderableDragStartListener(
                                    index: i,
                                    child: const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: Icon(Icons.drag_indicator,
                                            color: AppColors.faint))),
                                Checkbox(
                                    value: step.done,
                                    onChanged: (_) =>
                                        state.toggleStep(skillId, step.id)),
                                Expanded(
                                    child: Text(step.title,
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            decoration: step.done
                                                ? TextDecoration.lineThrough
                                                : null,
                                            color: step.done
                                                ? AppColors.secondary
                                                : AppColors.navy))),
                                PopupMenuButton<String>(
                                    tooltip: 'Алхмын үйлдэл',
                                    onSelected: (action) async {
                                      if (action == 'edit') {
                                        await _step(context, step: step);
                                      } else if (action == 'note') {
                                        await _note(context, step: step);
                                      } else if (await confirmRemoval(context,
                                              '“${step.title}” алхмыг устгах уу? Тэмдэглэлүүд хадгалагдана.') &&
                                          context.mounted) {
                                        state.removeStep(skillId, step.id);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                          PopupMenuItem(
                                              value: 'note',
                                              child:
                                                  Text('Сурсан зүйлээ бичих')),
                                          PopupMenuItem(
                                              value: 'edit',
                                              child: Text('Алхам засах')),
                                          PopupMenuItem(
                                              value: 'delete',
                                              child: Text('Алхам устгах'))
                                        ]),
                              ]),
                          Padding(
                              padding: const EdgeInsets.fromLTRB(54, 0, 12, 12),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (final n in stepNotes.take(2))
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 6),
                                          child: Text(
                                              '${shortDay(n.createdAt)}\n${n.text}',
                                              maxLines: 4,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.secondary))),
                                    TextButton.icon(
                                        onPressed: () =>
                                            _note(context, step: step),
                                        icon: const Icon(Icons.edit_note,
                                            size: 17),
                                        label: const Text('Сурсан зүйлээ бичих',
                                            style: TextStyle(fontSize: 12))),
                                  ])),
                          if (i < steps.length - 1) const Divider(height: 1),
                        ]));
              },
            )),
      const SizedBox(height: 24),
      SectionHeading(
          title: 'Суралцах тэмдэглэл',
          count: '${notes.length} тэмдэглэл',
          link: 'Бичих',
          onTap: () => _note(context)),
      if (notes.isEmpty)
        const GlassCard(
            child: Text(
                '“Өнөөдөр ийм зүйл сурлаа…”\nӨөрийн үгээр бичээд энд хадгалаарай.',
                style: TextStyle(color: AppColors.secondary, height: 1.6))),
      for (final note in notes) _noteCard(context, note),
      const BottomNote(text: 'Хийсэн жижиг алхам бүр чинь үнэ цэнтэй 🫶'),
    ]);
  }
}
