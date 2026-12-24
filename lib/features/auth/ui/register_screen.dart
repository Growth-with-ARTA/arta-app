import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/auth_form_view_model.dart';
import 'auth_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  static final _provider = authFormProvider(AuthForm.register);

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final email = _email.text.trim();
    final sent = await ref
        .read(_provider.notifier)
        .register(_name.text, email, _password.text);
    if (!sent || !mounted) return;
    TextInput.finishAutofillContext();
    context.go('/verifikasi', extra: email);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final edited = ref.read(_provider.notifier).edited;
    return AuthPage(
      title: 'Daftar',
      intro:
          'Akun baru diperiksa dulu sebelum bisa dipakai. Kabarnya dikirim '
          'lewat email.',
      footer: [
        TextButton(
          onPressed: () => context.go('/masuk'),
          child: const Text('Sudah punya akun? Masuk'),
        ),
        TextButton(
          onPressed: () => context.push('/privasi'),
          child: const Text('Kebijakan privasi'),
        ),
      ],
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                NameField(controller: _name, state: state, onChanged: edited),
                EmailField(controller: _email, state: state, onChanged: edited),
                PasswordField(
                  controller: _password,
                  state: state,
                  isNew: true,
                  onChanged: edited,
                  onSubmitted: _submit,
                ),
              ],
            ),
          ),
        ),
        if (state.error != null) AuthError(state.error),
        AuthSubmit(label: 'Daftar', busy: state.busy, onPressed: _submit),
      ],
    );
  }
}
