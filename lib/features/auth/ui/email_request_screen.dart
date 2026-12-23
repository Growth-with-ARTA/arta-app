import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/auth_form_view_model.dart';
import 'auth_widgets.dart';

/// After registering: where the verification link went, and a way to get a
/// new one. Opened from the sign-in screen as well, for unverified accounts.
class CheckEmailScreen extends StatelessWidget {
  const CheckEmailScreen({super.key, this.email});

  final String? email;

  @override
  Widget build(BuildContext context) => _EmailRequestPage(
    form: AuthForm.resend,
    title: 'Periksa email Anda',
    intro: email == null
        ? 'Buka tautan verifikasi yang kami kirim. Belum ada? Minta tautan '
              'baru di sini.'
        : 'Kami mengirim email ke $email. Buka tautan di dalamnya, lalu isi '
              'password Anda. Belum ada? Cek folder spam atau minta lagi.',
    email: email,
    submitLabel: 'Kirim ulang tautan',
    sentMessage:
        'Kalau akun dengan alamat ini belum terverifikasi, tautan baru '
        'sedang dikirim.',
  );
}

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) => const _EmailRequestPage(
    form: AuthForm.forgot,
    title: 'Lupa password',
    intro: 'Kami kirim tautan untuk membuat password baru.',
    submitLabel: 'Kirim tautan',
    sentMessage:
        'Kalau alamat ini terdaftar, tautannya sedang dikirim. Tautan berlaku '
        '1 jam.',
  );
}

class _EmailRequestPage extends ConsumerStatefulWidget {
  const _EmailRequestPage({
    required this.form,
    required this.title,
    required this.intro,
    required this.submitLabel,
    required this.sentMessage,
    this.email,
  });

  final AuthForm form;
  final String title;
  final String intro;
  final String submitLabel;
  final String sentMessage;
  final String? email;

  @override
  ConsumerState<_EmailRequestPage> createState() => _EmailRequestPageState();
}

class _EmailRequestPageState extends ConsumerState<_EmailRequestPage> {
  late final _provider = authFormProvider(widget.form);
  late final _email = TextEditingController(text: widget.email);
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final viewModel = ref.read(_provider.notifier);
    widget.form == AuthForm.resend
        ? viewModel.resendVerification(_email.text)
        : viewModel.forgotPassword(_email.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    return AuthPage(
      title: widget.title,
      intro: widget.intro,
      footer: [
        TextButton(
          onPressed: () => context.go('/masuk'),
          child: const Text('Kembali ke halaman masuk'),
        ),
      ],
      children: [
        Form(
          key: _form,
          child: EmailField(
            controller: _email,
            state: state,
            onChanged: ref.read(_provider.notifier).edited,
            onSubmitted: _submit,
          ),
        ),
        if (state.done) AuthNotice(widget.sentMessage),
        if (state.error != null) AuthError(state.error),
        AuthSubmit(
          label: widget.submitLabel,
          busy: state.busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
