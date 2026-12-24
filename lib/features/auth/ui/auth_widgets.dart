import 'package:flutter/material.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/submit_state.dart';
import '../../../shared/mark.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';

/// The page around every sign-in screen: one card with one task.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    this.intro,
    required this.children,
    this.footer = const [],
  });

  final String title;
  final String? intro;
  final List<Widget> children;

  /// Links to other screens, below the card.
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(pagePadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Entrance(child: Center(child: ArtaMark(size: 64))),
                  const SizedBox(height: 24),
                  Entrance(
                    order: 1,
                    child: Panel(
                      radius: 32,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: theme.textTheme.displaySmall,
                            ),
                          ),
                          if (intro case final intro?) ...[
                            const SizedBox(height: 8),
                            Text(
                              intro,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: artaColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 16,
                            children: children,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Entrance(
                    order: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: footer,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon and text together, so the meaning never hangs on colour alone.
class AuthNotice extends StatelessWidget {
  const AuthNotice(this.text, {super.key, this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = isError ? colors.error : colors.onSurfaceVariant;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_rounded : Icons.info_rounded,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: isError ? TextStyle(color: colors.error) : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// The message of a failed form, unless a field already shows it.
class AuthError extends StatelessWidget {
  const AuthError(this.error, {super.key});

  final ApiException? error;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    return error == null || error.fields.isNotEmpty
        ? const SizedBox.shrink()
        : AuthNotice(error.message, isError: true);
  }
}

class AuthSubmit extends StatelessWidget {
  const AuthSubmit({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
    this.style,
  });

  final String label;
  final bool busy;
  final ButtonStyle? style;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    child: FilledButton(
      style: style,
      onPressed: busy ? null : onPressed,
      child: busy
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                semanticsLabel: '$label, sedang diproses',
              ),
            )
          : Text(label),
    ),
  );
}

// Server messages go into the decoration, not forceErrorText: that would make
// the form invalid and block the next attempt.

class NameField extends StatelessWidget {
  const NameField({
    super.key,
    required this.controller,
    required this.state,
    required this.onChanged,
  });

  final TextEditingController controller;
  final SubmitState state;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    enabled: !state.busy,
    decoration: InputDecoration(
      labelText: 'Nama',
      errorText: state.error?.fields['display_name'],
    ),
    textCapitalization: TextCapitalization.words,
    textInputAction: TextInputAction.next,
    autofillHints: const [AutofillHints.name],
    onChanged: (_) => onChanged(),
    validator: (value) => value!.trim().isEmpty ? 'Isi nama Anda.' : null,
  );
}

class EmailField extends StatelessWidget {
  const EmailField({
    super.key,
    required this.controller,
    required this.state,
    required this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final SubmitState state;
  final VoidCallback onChanged;

  /// Set when this is the last field of the form.
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    enabled: !state.busy,
    decoration: InputDecoration(
      labelText: 'Email',
      errorText: state.error?.fields['email'],
    ),
    keyboardType: TextInputType.emailAddress,
    autocorrect: false,
    textInputAction: onSubmitted == null
        ? TextInputAction.next
        : TextInputAction.done,
    autofillHints: const [AutofillHints.username, AutofillHints.email],
    onChanged: (_) => onChanged(),
    onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
    validator: (value) => value!.trim().isEmpty ? 'Isi email Anda.' : null,
  );
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.state,
    required this.onChanged,
    required this.onSubmitted,
    this.isNew = false,
  });

  final TextEditingController controller;
  final SubmitState state;
  final VoidCallback onChanged;
  final VoidCallback onSubmitted;

  /// A password being chosen, so its length is checked while typing it in.
  final bool isNew;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  static const _minLength = 10;

  bool _visible = false;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    enabled: !widget.state.busy,
    decoration: InputDecoration(
      labelText: 'Password',
      errorText: widget.state.error?.fields['password'],
      helper: widget.isNew
          ? ListenableBuilder(
              listenable: widget.controller,
              builder: (_, _) => _LengthHint(
                met: widget.controller.text.runes.length >= _minLength,
              ),
            )
          : null,
      suffixIcon: Padding(
        padding: const EdgeInsets.only(right: 4),
        child: IconButton(
          tooltip: _visible ? 'Sembunyikan password' : 'Tampilkan password',
          icon: Icon(
            _visible ? Icons.visibility_off_rounded : Icons.visibility_rounded,
            size: 20,
            color: artaColors.onSurfaceVariant,
          ),
          onPressed: () => setState(() => _visible = !_visible),
        ),
      ),
    ),
    obscureText: !_visible,
    enableSuggestions: false,
    autocorrect: false,
    textInputAction: TextInputAction.done,
    autofillHints: [
      widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
    ],
    onChanged: (_) => widget.onChanged(),
    onFieldSubmitted: (_) => widget.onSubmitted(),
    validator: (value) => value!.isEmpty
        ? 'Isi password Anda.'
        : widget.isNew && value.runes.length < _minLength
        ? 'Password minimal $_minLength karakter.'
        : null,
  );
}

/// Turns into a tick as soon as the password is long enough.
class _LengthHint extends StatelessWidget {
  const _LengthHint({required this.met});

  final bool met;

  @override
  Widget build(BuildContext context) {
    final color = met ? artaColors.tertiary : artaColors.onSurfaceVariant;
    return Row(
      spacing: 6,
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.circle_outlined,
          size: 14,
          color: color,
        ),
        Flexible(
          child: Text(
            met
                ? 'Panjangnya sudah cukup'
                : 'Minimal ${_PasswordFieldState._minLength} karakter',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
