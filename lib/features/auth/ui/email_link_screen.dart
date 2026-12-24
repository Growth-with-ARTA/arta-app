import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/auth_repository.dart';
import '../../../shared/surfaces.dart';
import '../state/auth_form_view_model.dart';
import 'auth_widgets.dart';

/// Opened from the verification mail. The password shows that the reader of
/// the mail is the one who registered.
class VerifyEmailScreen extends StatelessWidget {
  const VerifyEmailScreen({super.key, required this.token});

  final String token;

  @override
  Widget build(BuildContext context) => _EmailLinkPage(
    form: AuthForm.verify,
    token: token,
    title: 'Verifikasi email',
    intro: 'Isi password yang Anda buat saat mendaftar.',
    submitLabel: 'Verifikasi',
    doneMessage: 'Email terverifikasi. Silakan masuk.',
    newLinkPath: '/verifikasi',
  );
}

/// Opened from the reset mail.
class ResetPasswordScreen extends StatelessWidget {
  const ResetPasswordScreen({super.key, required this.token});

  final String token;

  @override
  Widget build(BuildContext context) => _EmailLinkPage(
    form: AuthForm.reset,
    token: token,
    title: 'Password baru',
    intro: 'Setelah diganti, semua perangkat yang masih masuk dikeluarkan.',
    submitLabel: 'Simpan password',
    doneMessage: 'Password sudah diganti. Silakan masuk.',
    newLinkPath: '/lupa-password',
  );
}

class _EmailLinkPage extends ConsumerStatefulWidget {
  const _EmailLinkPage({
    required this.form,
    required this.token,
    required this.title,
    required this.intro,
    required this.submitLabel,
    required this.doneMessage,
    required this.newLinkPath,
  });

  final AuthForm form;
  final String token;
  final String title;
  final String intro;
  final String submitLabel;
  final String doneMessage;
  final String newLinkPath;

  @override
  ConsumerState<_EmailLinkPage> createState() => _EmailLinkPageState();
}

class _EmailLinkPageState extends ConsumerState<_EmailLinkPage> {
  late final _provider = authFormProvider(widget.form);
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();

  bool get _isReset => widget.form == AuthForm.reset;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final viewModel = ref.read(_provider.notifier);
    final status = await (_isReset
        ? viewModel.resetPassword(widget.token, _password.text)
        : viewModel.verifyEmail(widget.token, _password.text));
    if (status == null || !mounted) return;
    TextInput.finishAutofillContext();
    if (status == AccountStatus.pending) return context.go('/menunggu');
    showMessage(ScaffoldMessenger.of(context), widget.doneMessage);
    context.go('/masuk');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    return AuthPage(
      title: widget.title,
      intro: widget.intro,
      footer: [
        if (state.error?.code == 'invalid_token')
          TextButton(
            onPressed: () => context.go(widget.newLinkPath),
            child: const Text('Minta tautan baru'),
          )
        else if (!_isReset)
          TextButton(
            onPressed: () => context.go('/lupa-password'),
            child: const Text('Lupa password?'),
          ),
        TextButton(
          onPressed: () => context.go('/masuk'),
          child: const Text('Kembali ke halaman masuk'),
        ),
      ],
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: PasswordField(
              controller: _password,
              state: state,
              isNew: _isReset,
              onChanged: ref.read(_provider.notifier).edited,
              onSubmitted: _submit,
            ),
          ),
        ),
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
