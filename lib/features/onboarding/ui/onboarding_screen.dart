import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/fields.dart';
import '../../../app/motion.dart';
import '../../../app/surfaces.dart';
import '../../../app/theme.dart';
import '../../account/state/me_view_model.dart';
import '../../accounts/data/account.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../accounts/ui/account_form.dart';
import '../../accounts/ui/account_groups.dart';
import '../../auth/ui/auth_widgets.dart';
import '../state/onboarding_view_model.dart';

/// The first steps of a new account: a welcome, the period, the wallets.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _steps = 3;

  int _step = 1;
  int? _day;

  void _leave() {
    ref.read(onboardingPostponedProvider.notifier).postpone();
    context.go('/');
  }

  Future<void> _savePeriod(int day) async {
    final saved =
        day == ref.read(meProvider)?.periodStartDay ||
        await ref.read(profileFormProvider.notifier).save(periodStartDay: day);
    if (saved && mounted) setState(() => _step = 3);
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final profile = ref.watch(profileFormProvider);
    final day = _day ?? ref.watch(meProvider)?.periodStartDay ?? 1;
    final (title, intro, children) = switch (_step) {
      1 => (
        'Selamat datang',
        'ARTA membantu Anda melihat uang yang dimiliki, ke mana perginya, dan '
            'langkah berikutnya. Dua hal dulu: tanggal periode dan dompet Anda.',
        <Widget>[
          Pressable(
            child: FilledButton(
              onPressed: () => setState(() => _step = 2),
              child: const Text('Mulai'),
            ),
          ),
        ],
      ),
      2 => (
        'Kapan Anda gajian?',
        'Ringkasan ARTA dihitung per periode, mulai dari tanggal ini.',
        <Widget>[
          PeriodDayField(
            selected: day,
            onSelect: (day) => setState(() => _day = day),
          ),
          if (profile.error != null) AuthError(profile.error),
          AuthSubmit(
            label: 'Lanjut',
            busy: profile.busy,
            onPressed: () => _savePeriod(day),
          ),
        ],
      ),
      _ => (
        'Dompet Anda',
        'Catat tempat uang Anda berada dan saldonya saat ini. Utang juga bisa '
            'dicatat, dan tampil terpisah.',
        <Widget>[
          if (accounts.isEmpty)
            Pressable(
              child: FilledButton(
                onPressed: () => showAccountForm(context),
                child: const Text('Tambah dompet'),
              ),
            )
          else ...[
            AccountGroups(
              accounts: accounts,
              onOpen: (account) => showAccountForm(context, account),
            ),
            Pressable(
              child: FilledButton(
                style: quietButton,
                onPressed: () => showAccountForm(context),
                child: const Text('Tambah lagi'),
              ),
            ),
            Pressable(
              child: FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('Selesai'),
              ),
            ),
          ],
        ],
      ),
    };
    return AuthPage(
      key: ValueKey(_step),
      title: title,
      intro: intro,
      footer: [
        if (_step > 1)
          TextButton(
            onPressed: () => setState(() => _step--),
            child: const Text('Kembali'),
          ),
        if (accounts.isEmpty)
          TextButton(onPressed: _leave, child: const Text('Nanti saja')),
      ],
      children: [if (_step > 1) _Progress(_step, _steps), ...children],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress(this.step, this.steps);

  final int step;
  final int steps;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Langkah $step dari $steps',
    child: Row(
      spacing: 6,
      children: [
        for (var i = 1; i <= steps; i++)
          Expanded(
            child: Container(
              height: 4,
              decoration: ShapeDecoration(
                color: i <= step ? artaColors.primary : chipFill,
                shape: const StadiumBorder(),
              ),
            ),
          ),
      ],
    ),
  );
}
