import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../data/auth_repository.dart';
import 'session_view_model.dart';

/// Each form has its own state, so two screens never share an error while one
/// slides over the other.
enum AuthForm { login, register, verify, resend, forgot, reset }

class AuthFormState {
  const AuthFormState({this.busy = false, this.done = false, this.error});

  final bool busy;
  final bool done;
  final ApiException? error;
}

final authFormProvider = NotifierProvider.autoDispose
    .family<AuthFormViewModel, AuthFormState, AuthForm>(AuthFormViewModel.new);

class AuthFormViewModel extends Notifier<AuthFormState> {
  AuthFormViewModel(this.form);

  final AuthForm form;

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  AuthFormState build() => const AuthFormState();

  /// The user is typing again, so the last answer no longer applies.
  void edited() {
    if (state.error != null || state.done) state = const AuthFormState();
  }

  Future<bool> login(String email, String password) => _run(
    () => ref.read(sessionProvider.notifier).login(email.trim(), password),
  );

  Future<bool> register(String name, String email, String password) => _run(
    () => _repository.register(
      name: name.trim(),
      email: email.trim(),
      password: password,
    ),
  );

  Future<bool> resendVerification(String email) =>
      _run(() => _repository.resendVerification(email.trim()));

  Future<bool> forgotPassword(String email) =>
      _run(() => _repository.forgotPassword(email.trim()));

  /// Null when it failed; the reason is in the state.
  Future<AccountStatus?> verifyEmail(String token, String password) async {
    AccountStatus? status;
    await _run(
      () async => status = await _repository.verifyEmail(token, password),
    );
    return status;
  }

  /// Null when it failed; the reason is in the state.
  Future<AccountStatus?> resetPassword(String token, String password) async {
    AccountStatus? status;
    await _run(() async {
      status = await _repository.resetPassword(token, password);
      // The reset ended every session of that account, perhaps this one.
      await ref.read(sessionProvider.notifier).checkAfterReset();
    });
    return status;
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (state.busy) return false;
    state = const AuthFormState(busy: true);
    AuthFormState result;
    try {
      await action();
      result = const AuthFormState(done: true);
    } on ApiException catch (error) {
      result = AuthFormState(error: error);
    } catch (_) {
      result = const AuthFormState(
        error: ApiException('unknown', 'Terjadi kesalahan. Coba lagi.'),
      );
    }
    if (ref.mounted) state = result;
    return result.done;
  }
}
