import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/growth.dart';
import '../services/browser_notice.dart';
import '../services/reminder_service.dart';
import '../state/app_state.dart';
import '../state/session.dart';
import 'components.dart';
import 'growth_editors.dart';

class ReminderSettings extends StatefulWidget {
  const ReminderSettings({super.key, this.service});
  final ReminderService? service;
  @override
  State<ReminderSettings> createState() => _ReminderSettingsState();
}

class _ReminderSettingsState extends State<ReminderSettings> {
  bool busy = false;
  String? status;
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return GlassCard(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Чиний хэмнэл, чиний өнгө аяс',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      DropdownButtonFormField<MessageTone>(
          initialValue: state.growth.tone,
          decoration: const InputDecoration(labelText: 'Мэдэгдлийн өнгө аяс'),
          items: const [
            DropdownMenuItem(
                value: MessageTone.fun, child: Text('Хөгжилтэй 😎')),
            DropdownMenuItem(
                value: MessageTone.energetic, child: Text('Эрчтэй 🔥')),
            DropdownMenuItem(
                value: MessageTone.gentle, child: Text('Тайван, дулаан 🌱')),
            DropdownMenuItem(
                value: MessageTone.brief, child: Text('Богино, шууд ✨')),
          ],
          onChanged: (v) {
            if (v != null) state.setTone(v);
          }),
      const SizedBox(height: 12),
      SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Жижиг баяр хүргэлт 🎉'),
          subtitle: const Text('Ажил, дадал, алхам дуусахад богино animation'),
          value: state.growth.animations,
          onChanged: state.setAnimations),
      const Divider(),
      const Text('Мэдэгдэл',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      const SizedBox(height: 8),
      const Text(
          'Вебийн сануулга энэ хуудас нээлттэй үед ажиллана. Браузер хаалттай эсвэл утас унтсан үед яг цагтаа хүрэх баталгаа байхгүй. Системийн мэдэгдэл нь браузерын дэмжлэг, зөвшөөрлөөс хамаарна.',
          style: TextStyle(fontSize: 12, height: 1.5)),
      const ScheduleTile(target: 'morning', title: 'Өглөөний дулаан үг ☀️'),
      const ScheduleTile(target: 'evening', title: 'Оройн амрах сануулга 🌙'),
      const Text(
          'Дадал, чиглэл бүрийн цаг болон өдрийг тухайн хэсэг дотроос нь тохируулна.',
          style: TextStyle(fontSize: 12)),
      const SizedBox(height: 12),
      OutlinedButton.icon(
          icon: const Icon(Icons.notifications_active_outlined),
          label: Text(busy ? 'Түр хүлээнэ үү…' : 'Туршилтын мэдэгдэл'),
          onPressed: busy
              ? null
              : () async {
                  final user = SessionScope.read(context).user;
                  setState(() => busy = true);
                  final permission = await BrowserNotice.request();
                  final shown = permission &&
                      await BrowserNotice.show(
                          'MY ARC · Чиний жижиг алхам 😎',
                          'Мэдэгдэл ажиллаж байна. Өнөөдөр өөрийнхөө талд нэг юм хийчихье!',
                          jsonEncode({'user': user?.id ?? '', 'key': 'test'}));
                  if (!context.mounted) return;
                  setState(() {
                    busy = false;
                    status = shown
                        ? 'Системийн мэдэгдлийг илгээлээ.'
                        : 'Энэ браузерт системийн мэдэгдэл боломжгүй эсвэл зөвшөөрөл өгөөгүй байна. Хуудас нээлттэй үед дотор нь сануулна.';
                  });
                  if (!shown) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text(
                            'MY ARC 😎 Өнөөдөр өөрийнхөө төлөө нэг жижиг алхам!')));
                  }
                }),
      if (status != null)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(status!, style: const TextStyle(fontSize: 12))),
    ]));
  }
}
