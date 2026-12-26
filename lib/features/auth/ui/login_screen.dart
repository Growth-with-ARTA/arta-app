import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/session_view_model.dart';
import '../../../shared/theme.dart';
import '../state/auth_form_view_model.dart';
import 'auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  static final _provider = authFormProvider(AuthForm.login);

  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final email = _email.text.trim();
    // On success the router leaves this screen by itself.
    if (await ref.read(_provider.notifier).login(email, _password.text)) {
      TextInput.finishAutofillContext();
      return;
    }
    if (!mounted) return;
    switch (ref.read(_provider).error?.code) {
      case 'email_unverified':
        context.go('/verifikasi', extra: email);
      case 'account_pending':
        context.go('/menunggu');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final notice = ref.watch(sessionProvider.select((s) => s.notice));
    final edited = ref.read(_provider.notifier).edited;
    return AuthPage(
      title: 'Masuk',
      footer: [
        TextButton(
          onPressed: () => context.go('/daftar'),
          child: const Text('Belum punya akun? Daftar'),
        ),
        TextButton(
          onPressed: () => context.go('/kenalan'),
          style: TextButton.styleFrom(
            foregroundColor: artaColors.onSurfaceVariant,
          ),
          child: const Text('Kenalan dengan ARTA'),
        ),
      ],
      children: [
        if (notice != null && state.error == null) AuthNotice(notice),
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                EmailField(controller: _email, state: state, onChanged: edited),
                PasswordField(
                  controller: _password,
                  state: state,
                  onChanged: edited,
                  onSubmitted: _submit,
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => context.go('/lupa-password'),
            style: TextButton.styleFrom(
              foregroundColor: artaColors.onSurfaceVariant,
            ),
            child: const Text('Lupa password?'),
          ),
        ),
        if (state.error != null) AuthError(state.error),
        AuthSubmit(label: 'Masuk', busy: state.busy, onPressed: _submit),
      ],
    );
  }
}
