// Нэвтрэх, бүртгүүлэх, нууц үг сэргээх, өгөгдөл ачаалах дэлгэцүүд.
import 'package:flutter/material.dart';
import 'package:url_launcher/link.dart';

import '../services/auth_service.dart';
import '../state/session.dart';
import '../theme.dart';
import '../widgets/components.dart';
import '../widgets/layout.dart';

final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? _validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Имэйлээ оруулна уу';
  if (!_emailPattern.hasMatch(email)) return 'Имэйл хаяг буруу байна';
  return null;
}

String? _validateNewPassword(String? value) {
  if ((value ?? '').length < 6) return 'Дор хаяж 6 тэмдэгт оруулна уу';
  return null;
}

enum _AuthMode { signIn, signUp }

// ---------------------------------------------------------------- Нэвтрэх / Бүртгүүлэх

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.onOpenExample});
  final VoidCallback? onOpenExample;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  _AuthMode _mode = _AuthMode.signIn;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode mode) {
    if (_busy || mode == _mode) return;
    setState(() {
      _mode = mode;
      _error = null;
      _notice = null;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final session = SessionScope.read(context);
    final email = _email.text.trim();
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      if (_mode == _AuthMode.signIn) {
        await session.signIn(email, _password.text);
      } else {
        final signedIn =
            await session.signUp(_name.text.trim(), email, _password.text);
        if (!signedIn && mounted) {
          _password.clear();
          _confirm.clear();
          setState(() {
            _mode = _AuthMode.signIn;
            _notice = '$email хаяг руу баталгаажуулах холбоос илгээлээ. '
                'Имэйлээ нээж холбоосыг дарсны дараа энд нэвтэрнэ үү.';
          });
        }
      }
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final session = SessionScope.read(context);
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _ResetDialog(initialEmail: _email.text.trim()),
    );
    if (email == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await session.auth.sendPasswordReset(email);
      if (mounted) {
        setState(() =>
            _notice = '$email хаяг руу нууц үг шинэчлэх холбоос илгээлээ.');
      }
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final signUp = _mode == _AuthMode.signUp;
    final cloud = session.auth.isCloud;

    return _AuthFrame(
      footer: Column(
        children: [
          const Text(
            'Шинэ бүртгэл хоосон эхэлнэ. Ажил, дадал, чиглэлээ өөрөө нэмээрэй.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 12, color: AppColors.secondary, height: 1.45),
          ),
          if (widget.onOpenExample != null)
            TextButton.icon(
              onPressed: widget.onOpenExample,
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('Бүтээгчийн хуудсыг жишээ болгон үзэх'),
            )
          else
            Link(
              uri: Uri.base.resolve(const String.fromEnvironment(
                'EXAMPLE_URL',
                defaultValue: 'example/',
              )),
              target: LinkTarget.self,
              builder: (context, followLink) => TextButton.icon(
                onPressed: followLink,
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Бүтээгчийн хуудсыг жишээ болгон үзэх'),
              ),
            ),
          if (!cloud) const _LocalModeNote(),
        ],
      ),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ModeSwitch(mode: _mode, onChanged: _switchMode),
              const SizedBox(height: 22),
              Text(
                signUp ? 'Шинэ бүртгэл үүсгэх' : 'Тавтай морил!',
                style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.6),
              ),
              const SizedBox(height: 4),
              Text(
                signUp
                    ? 'Өөрийн өсөлтийн орон зайг эхлүүлээрэй.'
                    : 'Бүртгэлээрээ нэвтэрч ахицаа үргэлжлүүлээрэй.',
                style:
                    const TextStyle(fontSize: 12.5, color: AppColors.secondary),
              ),
              const SizedBox(height: 20),
              if (signUp) ...[
                _Field(
                  controller: _name,
                  label: 'Нэр',
                  hint: 'Таны нэр',
                  icon: Icons.person_outline_rounded,
                  enabled: !_busy,
                  autofillHints: const [AutofillHints.name],
                  textCapitalization: TextCapitalization.words,
                  validator: (value) {
                    final name = value?.trim() ?? '';
                    if (name.isEmpty) return 'Нэрээ оруулна уу';
                    if (name.length > 32) return '32 тэмдэгтээс ихгүй байна';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
              ],
              _Field(
                controller: _email,
                label: 'Имэйл',
                hint: 'name@example.com',
                icon: Icons.alternate_email_rounded,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: _validateEmail,
              ),
              const SizedBox(height: 14),
              _Field(
                controller: _password,
                label: 'Нууц үг',
                hint: signUp ? 'Дор хаяж 6 тэмдэгт' : 'Нууц үгээ оруулна уу',
                icon: Icons.lock_outline_rounded,
                enabled: !_busy,
                obscure: _hidePassword,
                autofillHints: [
                  signUp ? AutofillHints.newPassword : AutofillHints.password
                ],
                textInputAction:
                    signUp ? TextInputAction.next : TextInputAction.done,
                onSubmitted: signUp ? null : (_) => _submit(),
                suffix: IconButton(
                  tooltip:
                      _hidePassword ? 'Нууц үгийг харуулах' : 'Нууц үгийг нуух',
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                    color: AppColors.muted,
                  ),
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                ),
                validator: signUp
                    ? _validateNewPassword
                    : (value) => (value == null || value.isEmpty)
                        ? 'Нууц үгээ оруулна уу'
                        : null,
              ),
              if (signUp) ...[
                const SizedBox(height: 14),
                _Field(
                  controller: _confirm,
                  label: 'Нууц үг давтах',
                  hint: 'Нууц үгээ дахин бичнэ үү',
                  icon: Icons.lock_outline_rounded,
                  enabled: !_busy,
                  obscure: _hidePassword,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: (value) => value == _password.text
                      ? null
                      : 'Нууц үг таарахгүй байна',
                ),
              ],
              if (!signUp && cloud)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _busy ? null : _forgotPassword,
                    child: const Text('Нууц үгээ мартсан уу?'),
                  ),
                ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                _Message(text: _error!, isError: true),
              ],
              if (_notice != null) ...[
                const SizedBox(height: 12),
                _Message(text: _notice!),
              ],
              const SizedBox(height: 18),
              PrimaryButton(
                label: _busy
                    ? 'Түр хүлээнэ үү…'
                    : (signUp ? 'Бүртгүүлэх' : 'Нэвтрэх'),
                icon: signUp
                    ? Icons.person_add_alt_1_rounded
                    : Icons.login_rounded,
                onPressed: _busy ? null : _submit,
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    signUp ? 'Бүртгэлтэй юу?' : 'Бүртгэл байхгүй юу?',
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.secondary),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _switchMode(
                            signUp ? _AuthMode.signIn : _AuthMode.signUp),
                    child: Text(signUp ? 'Нэвтрэх' : 'Бүртгүүлэх'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResetDialog extends StatefulWidget {
  const _ResetDialog({required this.initialEmail});
  final String initialEmail;

  @override
  State<_ResetDialog> createState() => _ResetDialogState();
}

class _ResetDialogState extends State<_ResetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Нууц үг сэргээх'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Бүртгэлтэй имэйлээ оруулбал нууц үг шинэчлэх холбоос илгээнэ.',
              style: TextStyle(
                  fontSize: 13, color: AppColors.secondary, height: 1.45),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Имэйл'),
              validator: _validateEmail,
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Болих')),
        FilledButton(onPressed: _submit, child: const Text('Илгээх')),
      ],
    );
  }
}

// ---------------------------------------------------------------- Шинэ нууц үг

/// Имэйлээр ирсэн сэргээх холбоосоор орж ирэхэд харагдана.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_formKey.currentState?.validate() ?? false)) return;
    final session = SessionScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Амжилттай бол апп өөрөө үндсэн дэлгэц рүү шилжинэ.
      await session.updatePassword(_password.text);
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    return _AuthFrame(
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Шинэ нууц үг',
                style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.6),
              ),
              const SizedBox(height: 4),
              Text(
                session.user == null
                    ? 'Шинэ нууц үгээ оруулна уу.'
                    : '${session.user!.email} бүртгэлийн шинэ нууц үг.',
                style:
                    const TextStyle(fontSize: 12.5, color: AppColors.secondary),
              ),
              const SizedBox(height: 20),
              _Field(
                controller: _password,
                label: 'Шинэ нууц үг',
                hint: 'Дор хаяж 6 тэмдэгт',
                icon: Icons.lock_outline_rounded,
                enabled: !_busy,
                obscure: _hidePassword,
                autofillHints: const [AutofillHints.newPassword],
                validator: _validateNewPassword,
                suffix: IconButton(
                  tooltip:
                      _hidePassword ? 'Нууц үгийг харуулах' : 'Нууц үгийг нуух',
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                    color: AppColors.muted,
                  ),
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                ),
              ),
              const SizedBox(height: 14),
              _Field(
                controller: _confirm,
                label: 'Нууц үг давтах',
                icon: Icons.lock_outline_rounded,
                enabled: !_busy,
                obscure: _hidePassword,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: (value) =>
                    value == _password.text ? null : 'Нууц үг таарахгүй байна',
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                _Message(text: _error!, isError: true),
              ],
              const SizedBox(height: 18),
              PrimaryButton(
                label: _busy ? 'Түр хүлээнэ үү…' : 'Нууц үг хадгалах',
                icon: Icons.check_rounded,
                onPressed: _busy ? null : _submit,
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: _busy ? null : session.cancelRecovery,
                child: const Text('Болих'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Өгөгдөл ачаалах

/// Нэвтэрсэн ч өгөгдөл хараахан ирээгүй эсвэл ачаалж чадаагүй үед.
class SessionLoadScreen extends StatelessWidget {
  const SessionLoadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final error = session.loadError;
    if (error == null) {
      return const _AuthFrame(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Өгөгдлийг ачаалж байна…',
                  style: TextStyle(fontSize: 13, color: AppColors.secondary)),
            ],
          ),
        ),
      );
    }
    return _AuthFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
              child: IconBadge(
                  icon: Icons.cloud_off_rounded,
                  color: 'orange',
                  size: 26,
                  box: 52)),
          const SizedBox(height: 14),
          const Text(
            'Өгөгдөл ачаалж чадсангүй',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -.4),
          ),
          const SizedBox(height: 6),
          Text(
            error,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 12.5, color: AppColors.secondary, height: 1.45),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
              label: 'Дахин оролдох',
              icon: Icons.refresh_rounded,
              onPressed: session.retryLoad),
          const SizedBox(height: 6),
          TextButton(onPressed: session.signOut, child: const Text('Гарах')),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Хэсгүүд

class _AuthFrame extends StatelessWidget {
  const _AuthFrame({required this.child, this.footer});

  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Brand(),
                    const SizedBox(height: 26),
                    GlassCard(
                        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                        child: child),
                    if (footer != null) ...[
                      const SizedBox(height: 16),
                      footer!
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        BrandMark(),
        SizedBox(height: 14),
        Text.rich(
          TextSpan(
            text: 'MY ARC',
            children: [
              TextSpan(text: '.', style: TextStyle(color: AppColors.blue))
            ],
          ),
          style: TextStyle(
              fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -1),
        ),
        SizedBox(height: 4),
        Text('Өдөр бүр, нэг алхам урагш.',
            style: TextStyle(fontSize: 12.5, color: AppColors.secondary)),
      ],
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final _AuthMode mode;
  final ValueChanged<_AuthMode> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(_AuthMode value, String label) {
      final selected = value == mode;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            onTap: () => onChanged(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.blue : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.secondary,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF3FC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          tab(_AuthMode.signIn, 'Нэвтрэх'),
          tab(_AuthMode.signUp, 'Бүртгүүлэх'),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.icon,
    this.hint,
    this.validator,
    this.obscure = false,
    this.suffix,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary)),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          enabled: enabled,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          textCapitalization: textCapitalization,
          autocorrect: false,
          enableSuggestions: !obscure,
          validator: validator,
          onFieldSubmitted: onSubmitted,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 19, color: AppColors.muted),
            suffixIcon: suffix,
            filled: true,
            fillColor: const Color(0xFFF3F6FD),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
                borderRadius: radius, borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AppColors.blue, width: 1.4),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: Color(0xFFE5484D)),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide:
                  const BorderSide(color: Color(0xFFE5484D), width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? const Color(0xFFC9363B) : const Color(0xFF168A57);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isError ? const Color(0xFFFDECEC) : const Color(0xFFE2F6EC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.mark_email_read_outlined,
                size: 17,
                color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                    height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocalModeNote extends StatelessWidget {
  const _LocalModeNote();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 15, color: AppColors.muted),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Бүртгэл, өгөгдөл одоогоор зөвхөн энэ браузер дээр хадгалагдана.',
            style:
                TextStyle(fontSize: 11.5, color: AppColors.muted, height: 1.45),
          ),
        ),
      ],
    );
  }
}
