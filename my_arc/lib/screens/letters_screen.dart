import 'dart:async';
import 'package:flutter/material.dart';
import '../models/growth.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/components.dart';
import '../widgets/growth_editors.dart';
import '../widgets/layout.dart';
import 'navigation.dart';

void openLetters(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => const LettersScreen()));

class LettersScreen extends StatefulWidget {
  const LettersScreen({super.key});
  @override
  State<LettersScreen> createState() => _LettersScreenState();
}

class _LettersScreenState extends State<LettersScreen> {
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _edit({FutureLetter? letter}) async {
    final state = AppScope.of(context);
    final values = await editFields(context, 'Ирээдүйн өөртөө зурвас',
        [('Өөртөө юу хэлмээр байна?', letter?.text ?? '')]);
    if (values == null || !mounted) return;
    final now = state.now;
    final initial = letter?.deliverAt.isAfter(now) == true
        ? letter!.deliverAt
        : now.add(const Duration(days: 7));
    final day = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: DateTime(now.year + 10));
    if (day == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(initial));
    if (time == null || !mounted) return;
    final due = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (!due.isAfter(state.now)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ирээдүйн өдөр, цаг сонгоорой.')));
      return;
    }
    state.saveLetter(values[0], due, letterId: letter?.id);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final letters = [...state.growth.letters]
      ..sort((a, b) => a.deliverAt.compareTo(b.deliverAt));
    return DetailScaffold(children: [
      const BackHeader(title: 'Ирээдүйн өөртөө 💌'),
      const Text('Өнөөдрийн чи ирээдүйн өөртөө юу хэлмээр байна?',
          style: TextStyle(fontSize: 16, color: AppColors.secondary)),
      const SizedBox(height: 16),
      FilledButton.icon(
          onPressed: () => _edit(),
          icon: const Icon(Icons.mail_outline),
          label: const Text('Өөртөө зурвас бичих')),
      const SizedBox(height: 12),
      const Text(
          'Товлосон үед нь нээж уншина. Мэдэгдэл дээр хувийн агуулгыг харуулахгүй. Вебийн сануулга хуудас нээлттэй үед ажиллана.',
          style: TextStyle(fontSize: 12, color: AppColors.muted)),
      const SizedBox(height: 24),
      if (letters.isEmpty)
        const GlassCard(
            child: Text(
                'Шуудангийн хайрцаг чинь хоосон байна.\nИрээдүйн өөртөө дулаан үг үлдээе 🫶',
                style: TextStyle(height: 1.6))),
      for (final letter in letters)
        Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: GlassCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Row(children: [
                    Icon(
                        letter.deliverAt.isAfter(state.now)
                            ? Icons.lock_outline
                            : Icons.mark_email_unread_outlined,
                        color: AppColors.blue),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(shortDay(letter.deliverAt),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700))),
                    PopupMenuButton<String>(
                        tooltip: 'Зурвасын үйлдэл',
                        itemBuilder: (_) => [
                              if (letter.deliverAt.isAfter(state.now))
                                const PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Засах / цагаа солих')),
                              const PopupMenuItem(
                                  value: 'delete', child: Text('Устгах')),
                            ],
                        onSelected: (value) async {
                          if (value == 'edit') {
                            await _edit(letter: letter);
                          } else if (await confirmRemoval(
                                  context, 'Энэ зурвасыг устгах уу?') &&
                              mounted) {
                            state.removeLetter(letter.id);
                          }
                        }),
                  ]),
                  const SizedBox(height: 10),
                  if (letter.deliverAt.isAfter(state.now))
                    const Text('Одоохондоо дугтуйнд байгаа шүү 👀',
                        style: TextStyle(color: AppColors.secondary))
                  else if (!letter.read)
                    FilledButton.tonal(
                        onPressed: () => state.readLetter(letter.id),
                        child: const Text('Өөрөөсөө ирсэн зурвасыг нээх 💌'))
                  else
                    SelectableText(letter.text,
                        style: const TextStyle(fontSize: 15, height: 1.6)),
                ]))),
    ]);
  }
}
