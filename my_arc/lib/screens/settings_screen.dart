import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import '../state/session.dart';
import '../theme.dart';
import '../widgets/components.dart';
import '../widgets/layout.dart';
import '../widgets/reminder_settings.dart';
import 'navigation.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editProfile(BuildContext context, AppState state) async {
    final controller = TextEditingController(text: state.profileName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Нэрээ засах'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 32,
          decoration: const InputDecoration(labelText: 'Таны нэр'),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Болих')),
          FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Хадгалах')),
        ],
      ),
    );
    controller.dispose();
    if (name != null) state.setProfileName(name);
  }

  Future<void> _export(BuildContext context, AppState state) async {
    await Clipboard.setData(ClipboardData(text: state.exportJson()));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Өгөгдлийг JSON хэлбэрээр хууллаа.')),
    );
  }

  void _showHelp(BuildContext context, bool cloud) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('MY ARC-ийн тухай'),
        content: Text(
          'Өдөр тутмын ажил, дадал, суралцах ахицаа хөтлөөрэй. '
          '${cloud ? 'Өөрчлөлтүүд таны бүртгэлд хадгалагдаж, аль ч төхөөрөмжөөс нэвтрэхэд гарч ирнэ. ' : 'Өөрчлөлтүүд энэ браузер дээр, таны бүртгэлд хадгалагдана. '}'
          'Өгөгдөл хуулах хэсгээс нөөцөө JSON хэлбэрээр авч болно.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Ойлголоо'))
        ],
      ),
    );
  }

  Future<void> _importLegacy(
      BuildContext context, SessionController session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Хуучин өгөгдөл оруулах'),
        content: const Text(
          'Нэвтрэлт нэмэгдэхээс өмнө энэ төхөөрөмж дээр хадгалсан ажил, дадал, ахицыг '
          'одоогийн бүртгэл рүү шилжүүлэх үү? Бүртгэлийн одоогийн өгөгдөл солигдоно.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Болих')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Оруулах')),
        ],
      ),
    );
    if (confirmed != true) return;
    final imported = await session.importLegacyData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(imported
              ? 'Хуучин өгөгдлийг бүртгэлдээ орууллаа.'
              : 'Оруулах өгөгдөл олдсонгүй.')),
    );
  }

  Future<void> _signOut(BuildContext context, SessionController session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Гарах уу?'),
        content: const Text('Дахин нэвтрэхэд таны өгөгдөл хэвээрээ байна.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Болих')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Гарах')),
        ],
      ),
    );
    if (confirmed == true) await session.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final session = SessionScope.of(context);
    final cloud = session.auth.isCloud;
    final email = session.user?.email ?? '';
    final rows = [
      _SettingRow('profile', 'Профайл', Icons.person_outline_rounded, 'blue',
          value: state.profileName),
      _SettingRow(
        'account',
        'Бүртгэл',
        Icons.alternate_email_rounded,
        'teal',
        subtitle: session.isExample
            ? 'Жишээ өгөгдөл · зөвхөн энэ браузерт'
            : cloud
                ? '$email · үүлэнд хадгална'
                : '$email · энэ браузер дээр',
        tappable: false,
      ),
      if (session.legacyAvailable)
        const _SettingRow(
            'import', 'Хуучин өгөгдөл оруулах', Icons.history_rounded, 'orange',
            subtitle: 'Нэвтрэлтээс өмнө энэ төхөөрөмжид хадгалсан'),
      const _SettingRow(
          'export', 'Өгөгдөл хуулах', Icons.download_rounded, 'teal'),
      const _SettingRow(
          'help', 'Тусламж', Icons.help_outline_rounded, 'violet'),
      if (!session.isExample)
        const _SettingRow('logout', 'Гарах', Icons.logout_rounded, 'neutral'),
    ];

    return DetailScaffold(
      children: [
        const BackHeader(title: 'Тохиргоо'),
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Overline('ТАНЫ ОРОН ЗАЙ, ТАНЫ ХЭМНЭЛ'),
        ),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  const Divider(
                      height: 1, indent: 66, color: Color(0xFFE8EDF8)),
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  leading: IconBadge(
                      icon: rows[i].icon, color: rows[i].color, size: 18),
                  title: Text(rows[i].title,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                  subtitle: rows[i].subtitle == null
                      ? null
                      : Text(rows[i].subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11.5, color: AppColors.muted)),
                  trailing: rows[i].tappable
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (rows[i].value != null)
                              Text(rows[i].value!,
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.muted)),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right_rounded,
                                size: 18, color: AppColors.faint),
                          ],
                        )
                      : null,
                  onTap: !rows[i].tappable
                      ? null
                      : () {
                          switch (rows[i].id) {
                            case 'profile':
                              _editProfile(context, state);
                            case 'import':
                              _importLegacy(context, session);
                            case 'export':
                              _export(context, state);
                            case 'help':
                              _showHelp(context, cloud);
                            case 'logout':
                              _signOut(context, session);
                          }
                        },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        ReminderSettings(service: session.reminders),
        const SizedBox(height: 28),
        const Column(
          children: [
            Icon(Icons.verified_user_outlined,
                size: 18, color: AppColors.faint),
            SizedBox(height: 8),
            Text(
              'Өөрийн өсөлтийн орон зайгаа\nөөрийнхөөрөө бүтээгээрэй.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondary,
                  height: 1.5),
            ),
            SizedBox(height: 18),
            Text('Өдөр бүр, нэг алхам урагш.',
                style: TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
        ),
      ],
    );
  }
}

class _SettingRow {
  final String id;
  final String title;
  final IconData icon;
  final String color;
  final String? value;
  final String? subtitle;
  final bool tappable;
  const _SettingRow(this.id, this.title, this.icon, this.color,
      {this.value, this.subtitle, this.tappable = true});
}
