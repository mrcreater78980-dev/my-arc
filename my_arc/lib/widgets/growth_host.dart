import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/browser_notice.dart';
import '../services/growth_notices.dart';
import '../state/session.dart';
import '../state/app_state.dart';
import '../theme.dart';

class GrowthHost extends StatefulWidget {
  const GrowthHost({super.key, required this.child});
  final Widget child;
  @override
  State<GrowthHost> createState() => _GrowthHostState();
}

class _GrowthHostState extends State<GrowthHost>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200));
  Timer? timer;
  AppState? state;
  SessionController? session;
  int revision = 0;
  bool busy = false;
  int? clockMinute;
  final Set<String> inFlight = {};
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = AppScope.of(context);
    if (!identical(current, state)) {
      state = current;
      revision = current.celebrationRevision;
    }
    session = SessionScope.read(context);
    if (!current.growth.animations || MediaQuery.disableAnimationsOf(context)) {
      controller.stop();
    }
    if (current.celebrationRevision != revision) {
      revision = current.celebrationRevision;
      if (current.growth.animations &&
          !MediaQuery.disableAnimationsOf(context)) {
        controller.forward(from: 0);
      }
    }
    timer ??= Timer.periodic(const Duration(seconds: 15), (_) => poll());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) poll();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    controller.dispose();
    super.dispose();
  }

  Future<void> poll() async {
    if (busy || !mounted || state == null || session?.user == null) return;
    busy = true;
    final current = state!, active = session!, user = active.user!.id;
    try {
      current.refreshDay();
      final minute = current.now.millisecondsSinceEpoch ~/ 60000;
      if (clockMinute != minute) {
        clockMinute = minute;
        current.refreshClock();
      }
      final events = jsonDecode(await BrowserNotice.takeActions(user)) as List;
      for (final raw in events) {
        if (!mounted ||
            active.user?.id != user ||
            !identical(active.appState, current)) {
          return;
        }
        final e = Map<String, dynamic>.from(raw as Map);
        final key = e['key'] as String? ?? '';
        if (e['action'] == 'done' && key.startsWith('habit:')) {
          final id = int.tryParse(key.split(':').last);
          final at = DateTime.fromMillisecondsSinceEpoch(e['at'] as int);
          if (id != null) current.applyHabitCompletion(id, at);
        } else if (e['action'] == 'done' && key.startsWith('task:')) {
          final id = int.tryParse(key.split(':').last);
          if (id != null) {
            current.applyTaskCompletion(
                id, DateTime.fromMillisecondsSinceEpoch(e['at'] as int));
          }
        } else if (e['action'] == 'snooze' && noticeEligible(current, key)) {
          current.snooze(
              key,
              DateTime.fromMillisecondsSinceEpoch(e['at'] as int)
                  .add(const Duration(minutes: 10)));
        } else if (e['action'] == 'open') {
          current.requestNavigation(key);
        }
        if (await active.saveNow()) {
          await BrowserNotice.acknowledge(e['receipt'] as String);
        }
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      for (final notice in dueNotices(current, current.now)) {
        final key = 'myarc.sent.$user.${notice.receipt}';
        if (prefs.containsKey(key) || !inFlight.add(key)) continue;
        if (!mounted || active.user?.id != user) return;
        final payload = jsonEncode({'user': user, 'key': notice.key});
        final shown =
            await BrowserNotice.show(notice.title, notice.body, payload);
        if (!mounted || active.user?.id != user) return;
        if (!shown || ModalRoute.of(context)?.isCurrent == true) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            duration: const Duration(seconds: 18),
            content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(notice.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(notice.body),
                  Wrap(spacing: 6, children: [
                    if (notice.key.startsWith('habit:') ||
                        notice.key.startsWith('task:'))
                      TextButton(
                          onPressed: () {
                            final id = int.parse(notice.key.split(':').last);
                            if (notice.key.startsWith('task:')) {
                              current.applyTaskCompletion(id, current.now);
                            } else {
                              current.applyHabitCompletion(id, current.now);
                            }
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          },
                          child: const Text('✓ Хийлээ',
                              style: TextStyle(color: Colors.white))),
                    TextButton(
                        onPressed: () {
                          current.requestNavigation(notice.key);
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        },
                        child: const Text('Нээх',
                            style: TextStyle(color: Colors.white))),
                    TextButton(
                        onPressed: () {
                          current.snooze(notice.key,
                              current.now.add(const Duration(minutes: 10)));
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        },
                        child: const Text('10 минутын дараа',
                            style: TextStyle(color: Colors.white))),
                  ]),
                ]),
          ));
        }
        await prefs.setString(key, current.now.toIso8601String());
        if (notice.receipt.startsWith('snooze:')) {
          current.clearSnooze(notice.key);
        }
        inFlight.remove(key);
      }
      // Өмнөх сануулгын локал тэмдэглэгээг 35 хоногоос хойш цэвэрлэнэ.
      for (final k
          in prefs.getKeys().where((k) => k.startsWith('myarc.sent.$user.'))) {
        final at = DateTime.tryParse(prefs.getString(k) ?? '');
        if (at != null && current.now.difference(at).inDays > 35) {
          await prefs.remove(k);
        }
      }
    } on Object catch (e) {
      debugPrint('Web reminders: $e');
    } finally {
      busy = false;
      inFlight.clear();
    }
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        widget.child,
        AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              if (!controller.isAnimating) return const SizedBox.shrink();
              return Positioned.fill(
                  child: IgnorePointer(
                      child: Stack(children: [
                Positioned.fill(
                    child: CustomPaint(painter: _Confetti(controller.value))),
                Positioned(
                    top: MediaQuery.paddingOf(context).top + 70,
                    left: 24,
                    right: 24,
                    child: Material(
                        elevation: 5,
                        borderRadius: BorderRadius.circular(20),
                        color: AppColors.blue,
                        child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Text(state?.celebrationMessage ?? '',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700))))),
              ])));
            }),
      ]);
}

class _Confetti extends CustomPainter {
  _Confetti(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    const colors = [
      AppColors.blue,
      AppColors.teal,
      AppColors.violet,
      AppColors.orange
    ];
    for (var i = 0; i < 45; i++) {
      final random = math.Random(i);
      final x =
          size.width / 2 + (random.nextDouble() - .5) * size.width * t * 1.6;
      final y = 80 + random.nextDouble() * 80 + t * size.height * .5;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(i + t * 5);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(0, 0, 6, 10), const Radius.circular(2)),
          Paint()..color = colors[i % 4].withValues(alpha: 1 - t));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => old.t != t;
}
