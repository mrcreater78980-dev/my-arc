import 'package:flutter/material.dart';
import '../models/growth.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../services/browser_notice.dart';

Future<List<String>?> editFields(
        BuildContext context, String title, List<(String, String)> fields,
        {int? linkIndex, Set<int> requiredFields = const {0}}) =>
    showDialog<List<String>>(
        context: context,
        builder: (_) =>
            _FieldsDialog(title, fields, linkIndex, requiredFields));

class _FieldsDialog extends StatefulWidget {
  const _FieldsDialog(
      this.title, this.fields, this.linkIndex, this.requiredFields);
  final String title;
  final List<(String, String)> fields;
  final int? linkIndex;
  final Set<int> requiredFields;
  @override
  State<_FieldsDialog> createState() => _FieldsDialogState();
}

class _FieldsDialogState extends State<_FieldsDialog> {
  final form = GlobalKey<FormState>();
  late final controllers = [
    for (final f in widget.fields) TextEditingController(text: f.$2)
  ];
  @override
  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
                child: Form(
                    key: form,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < widget.fields.length; i++)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: TextFormField(
                              controller: controllers[i],
                              autofocus: i == 0,
                              minLines: 1,
                              maxLines: i == widget.linkIndex ? 2 : 5,
                              maxLength: i == widget.linkIndex ? 2000 : 5000,
                              decoration: InputDecoration(
                                  labelText: widget.fields[i].$1,
                                  alignLabelWithHint: true),
                              validator: (v) {
                                if (widget.requiredFields.contains(i) &&
                                    (v ?? '').trim().isEmpty) {
                                  return 'Энд бичээрэй';
                                }
                                if (i == widget.linkIndex &&
                                    !validResourceLink(v ?? '')) {
                                  return 'http:// эсвэл https:// холбоос оруулна уу';
                                }
                                return null;
                              },
                            )),
                    ])))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Болих')),
          FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(
                      context, controllers.map((c) => c.text.trim()).toList());
                }
              },
              child: const Text('Хадгалах'))
        ],
      );
}

Future<bool> confirmRemoval(BuildContext context, String text) async =>
    await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Устгах уу?'),
              content: Text(text),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Болих')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Устгах')),
              ],
            )) ??
    false;

class ScheduleTile extends StatelessWidget {
  const ScheduleTile({super.key, required this.target, required this.title});
  final String target, title;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final schedule = state.growth.scheduleFor(target);
    final time = TimeOfDay(hour: schedule.hour, minute: schedule.minute);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(
          schedule.enabled
              ? Icons.notifications_active_outlined
              : Icons.notifications_none_rounded,
          color: AppColors.blue),
      title: Text(title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      subtitle: Text(
          schedule.enabled
              ? target.startsWith('task:')
                  ? time.format(context)
                  : '${time.format(context)} · ${schedule.days.length} өдөр'
              : 'Унтраалттай',
          style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => showDialog<void>(
          context: context,
          builder: (_) =>
              _ScheduleDialog(target: target, title: title, state: state)),
    );
  }
}

// ReminderService-ийг UI давхаргад зөвхөн permission хүсэхэд ашиглана.
class _ScheduleDialog extends StatefulWidget {
  const _ScheduleDialog(
      {required this.target, required this.title, required this.state});
  final String target, title;
  final AppState state;
  @override
  State<_ScheduleDialog> createState() => _ScheduleDialogState();
}

class _ScheduleDialogState extends State<_ScheduleDialog> {
  bool get isTask => widget.target.startsWith('task:');
  late bool enabled = widget.state.growth.scheduleFor(widget.target).enabled;
  late TimeOfDay time = TimeOfDay(
      hour: widget.state.growth.scheduleFor(widget.target).hour,
      minute: widget.state.growth.scheduleFor(widget.target).minute);
  late Set<int> days =
      widget.state.growth.scheduleFor(widget.target).days.toSet();
  bool busy = false;
  String? error;
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Сануулга асаах'),
                      value: enabled,
                      onChanged:
                          busy ? null : (v) => setState(() => enabled = v)),
                  OutlinedButton.icon(
                      icon: const Icon(Icons.schedule),
                      label: Text(time.format(context)),
                      onPressed: busy
                          ? null
                          : () async {
                              final t = await showTimePicker(
                                  context: context, initialTime: time);
                              if (t != null && mounted) {
                                setState(() => time = t);
                              }
                            }),
                  const SizedBox(height: 12),
                  if (!isTask)
                    Wrap(spacing: 5, children: [
                      for (var d = 1; d <= 7; d++)
                        FilterChip(
                            label: Text(const [
                              'Да',
                              'Мя',
                              'Лх',
                              'Пү',
                              'Ба',
                              'Бя',
                              'Ня'
                            ][d - 1]),
                            selected: days.contains(d),
                            onSelected: busy
                                ? null
                                : (v) => setState(() {
                                      v ? days.add(d) : days.remove(d);
                                    }))
                    ]),
                  const SizedBox(height: 12),
                  if (isTask)
                    const Text(
                        'Тухайн өдрийн дуусаагүй ажлыг сонгосон цагт сануулна.',
                        style: TextStyle(fontSize: 12)),
                  const Text(
                      'Орон нутгийн цагаар. Энэ хуудас нээлттэй үед сануулна. Утас унтсан эсвэл хуудас хаалттай үед хожимдож болно.',
                      style: TextStyle(fontSize: 12)),
                  if (error != null)
                    Text(error!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                ]))),
        actions: [
          TextButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Болих')),
          FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!isTask && enabled && days.isEmpty) {
                        setState(() => error = 'Дор хаяж нэг өдөр сонгоорой');
                        return;
                      }
                      setState(() => busy = true);
                      if (enabled) await BrowserNotice.request();
                      if (!context.mounted) return;
                      widget.state.setSchedule(
                          widget.target,
                          ReminderSchedule(
                              enabled: enabled,
                              hour: time.hour,
                              minute: time.minute,
                              days: isTask
                                  ? [1, 2, 3, 4, 5, 6, 7]
                                  : (days.toList()..sort())));
                      Navigator.pop(context);
                    },
              child: Text(busy ? 'Түр хүлээнэ үү…' : 'Хадгалах'))
        ],
      );
}
