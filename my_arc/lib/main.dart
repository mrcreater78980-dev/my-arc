import 'package:flutter/material.dart';
import 'package:url_launcher/link.dart';

import 'app_shell.dart';
import 'screens/auth_screen.dart';
import 'services/create_auth_service.dart';
import 'services/demo_auth_service.dart';
import 'services/reminder_service.dart';
import 'state/app_state.dart';
import 'state/session.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final auth = await createAuthService();
    final session = SessionController(auth, reminders: ReminderService());
    await session.restore();
    runApp(MyArcApp(session: session));
  } on Object catch (error) {
    runApp(StartupErrorApp(message: '$error'));
  }
}

class MyArcApp extends StatelessWidget {
  const MyArcApp(
      {super.key,
      required this.session,
      this.isExample = false,
      this.onExitExample});
  final SessionController session;
  final bool isExample;
  final VoidCallback? onExitExample;

  static final ThemeData _theme = buildTheme();

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: session,
      child: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final state = session.appState;
          // Хэрэглэгч солигдоход (нэвтрэх/гарах) навигаци шинээр эхэлнэ.
          final app = MaterialApp(
            key: ValueKey<String>('user:${session.user?.id ?? ''}'),
            title: 'MY ARC',
            debugShowCheckedModeBanner: false,
            theme: _theme,
            builder: isExample
                ? (context, child) => Column(children: [
                      SafeArea(
                          bottom: false,
                          child: Material(
                              color: const Color(0xFFE9EEFF),
                              child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  child: Row(children: [
                                    const Expanded(
                                        child: Text(
                                            'Жишээ · Энэ браузерт хадгална',
                                            style: TextStyle(fontSize: 12))),
                                    if (onExitExample != null)
                                      TextButton(
                                        onPressed: onExitExample,
                                        child: const Text('← Жишээнээс гарах'),
                                      )
                                    else
                                      Link(
                                          uri: const String.fromEnvironment(
                                                      'APP_HOME_URL')
                                                  .isNotEmpty
                                              ? Uri.parse(
                                                  const String.fromEnvironment(
                                                      'APP_HOME_URL'))
                                              : Uri.base.resolve('../'),
                                          target: LinkTarget.self,
                                          builder: (context, follow) =>
                                              TextButton(
                                                  onPressed: follow,
                                                  child: const Text(
                                                      '← Жишээнээс гарах'))),
                                  ])))),
                      Expanded(child: child ?? const SizedBox.shrink()),
                    ])
                : null,
            home: const _RootGate(),
          );
          // AppScope нь MaterialApp-ийн дээр байгаа тул push хийсэн дэлгэцүүд ч төлөвөө харна.
          return state == null ? app : AppScope(state: state, child: app);
        },
      ),
    );
  }
}

/// Нэвтрээгүй бол нэвтрэх дэлгэц, нэвтэрсэн бол тухайн хэрэглэгчийн апп.
class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    if (session.recovering) return const NewPasswordScreen();
    if (session.user == null) {
      return AuthScreen(onOpenExample: () {
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => const _ExamplePreview(),
        ));
      });
    }
    if (session.appState == null) return const SessionLoadScreen();
    return const AppShell();
  }
}

/// Үндсэн entry point-оос ч тусдаа build шаардахгүй жишээг нээнэ.
class _ExamplePreview extends StatefulWidget {
  const _ExamplePreview();

  @override
  State<_ExamplePreview> createState() => _ExamplePreviewState();
}

class _ExamplePreviewState extends State<_ExamplePreview> {
  late final SessionController _session;
  late final Future<void> _ready;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _session = SessionController(DemoAuthService());
    _ready = _session.restore();
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    await _session.saveNow();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: _ready,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              appBar: AppBar(title: const Text('Жишээ')),
              body: const Center(
                  child: Text('Жишээг ачаалж чадсангүй. Дахин оролдоорой.')),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          return MyArcApp(
              session: _session, isExample: true, onExitExample: _close);
        },
      );
}

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 40, color: Color(0xFFC9363B)),
                const SizedBox(height: 12),
                const Text('Апп эхлүүлэхэд алдаа гарлаа',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                const Text(
                    'lib/config.dart доторх Supabase тохиргоог шалгана уу.',
                    textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
