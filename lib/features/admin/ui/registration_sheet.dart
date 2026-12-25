import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../core/session/auth_repository.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../data/registration_repository.dart';
import '../state/registrations_view_model.dart';

/// One account and what the admin can do with it. Taking access away from an
/// active account asks once more first.
class RegistrationSheet extends ConsumerStatefulWidget {
  const RegistrationSheet(this.registration, {super.key});

  final Registration registration;

  @override
  ConsumerState<RegistrationSheet> createState() => _RegistrationSheetState();
}

class _RegistrationSheetState extends ConsumerState<RegistrationSheet> {
  bool _confirming = false;
  bool _busy = false;
  String? _error;

  Registration get _person => widget.registration;

  Future<void> _decide(
    Future<void> Function(Registration) decision,
    String done,
  ) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await decision(_person);
      if (mounted) Navigator.of(context).pop();
      showMessage(messenger, done);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the provider alive while a decision is on its way.
    ref.listen(registrationsProvider, (_, _) {});
    final text = Theme.of(context).textTheme;
    final viewModel = ref.read(registrationsProvider.notifier);
    final name = _person.displayName;
    void approve() =>
        _decide(viewModel.approve, '$name bisa masuk. Emailnya kami kirim.');
    void reject(String done) => _decide(viewModel.reject, done);

    return AnimatedSize(
      duration: motion(context, 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          Text(
            _confirming ? 'Cabut akses $name?' : name,
            style: text.displaySmall,
          ),
          Text(
            _confirming
                ? 'Semua perangkatnya langsung dikeluarkan. Datanya tetap '
                      'tersimpan, dan aksesnya bisa diberikan lagi.'
                : _person.email,
            style: text.bodyMedium?.copyWith(
              color: artaColors.onSurfaceVariant,
            ),
            textAlign: prose(context),
          ),
          if (!_confirming)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  switch (_person.status) {
                    AccountStatus.pending => InfoChip(
                      icon: Icons.hourglass_top_rounded,
                      label: 'Menunggu',
                      color: artaColors.secondary,
                    ),
                    AccountStatus.active => InfoChip(
                      icon: Icons.check_circle_rounded,
                      label: 'Disetujui',
                      color: artaColors.tertiary,
                    ),
                    AccountStatus.rejected => InfoChip(
                      icon: Icons.block_rounded,
                      label: 'Ditolak',
                      color: artaColors.error,
                    ),
                  },
                  InfoChip(
                    icon: Icons.event_rounded,
                    label: 'Daftar ${formatDate(_person.createdAt)}',
                  ),
                ],
              ),
            ),
          if (_error case final error?)
            Semantics(
              liveRegion: true,
              child: Text(error, style: TextStyle(color: artaColors.error)),
            ),
          const SizedBox(height: 4),
          ...switch (_person.status) {
            AccountStatus.pending => [
              _button('Setujui', approve),
              _button(
                'Tolak',
                () => reject('Pendaftaran $name ditolak.'),
                quietButton,
              ),
            ],
            AccountStatus.rejected => [_button('Beri akses', approve)],
            AccountStatus.active when _confirming => [
              _button(
                'Ya, cabut akses',
                () => reject('Akses $name dicabut.'),
                dangerButton,
              ),
              _button(
                'Batal',
                () => setState(() => _confirming = false),
                quietButton,
              ),
            ],
            AccountStatus.active => [
              _button(
                'Cabut akses',
                () => setState(() => _confirming = true),
                quietButton,
              ),
            ],
          },
        ],
      ),
    );
  }

  Widget _button(String label, VoidCallback onPressed, [ButtonStyle? style]) =>
      Pressable(
        child: FilledButton(
          style: style,
          onPressed: _busy ? null : onPressed,
          child: Text(label),
        ),
      );
}
