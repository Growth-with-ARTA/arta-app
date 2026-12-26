import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../accounts/data/account.dart';
import '../../accounts/state/accounts_view_model.dart';
import '../../accounts/ui/account_form.dart';
import '../../accounts/ui/account_groups.dart';
import '../../auth/ui/auth_widgets.dart';
import '../../profile/state/me_view_model.dart';
import '../../profile/ui/person_fields.dart';
import '../state/onboarding_view_model.dart';

/// The first steps of a new account: a welcome, who they are, the
/// period, the wallets.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _steps = 4;

  int _step = 1;
  int? _day;

  /// From the second step on, when the profile is known.
  PersonDraft? _person;

  @override
  void dispose() {
    _person?.place.dispose();
    super.dispose();
  }

  void _leave() {
    ref.read(onboardingPostponedProvider.notifier).postpone();
    context.go('/');
  }

  Future<void> _savePeriod(int day) async {
    final saved =
        day == ref.read(meProvider)?.periodStartDay ||
        await ref.read(profileFormProvider.notifier).save(periodStartDay: day);
    if (saved && mounted) setState(() => _step = 4);
  }

  Future<void> _savePerson() async {
    final fields = _person!.fields;
    final before = PersonDraft(ref.read(meProvider));
    final unchanged = mapEquals(fields, before.fields);
    before.place.dispose();
    final saved =
        unchanged ||
        await ref.read(profileFormProvider.notifier).save(person: fields);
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
            'langkah berikutnya. Tiga hal dulu: tentang Anda, tanggal periode, '
            'dan dompet Anda.',
        <Widget>[
          Pressable(
            child: FilledButton(
              onPressed: () => setState(() {
                _person ??= PersonDraft(ref.read(meProvider));
                _step = 2;
              }),
              child: const Text('Mulai'),
            ),
          ),
        ],
      ),
      2 => (
        'Tentang Anda',
        'Supaya ARTA bisa menyapa Anda. Semuanya boleh dikosongkan dan bisa '
            'diubah nanti di Akun.',
        <Widget>[
          PersonFields(_person!, errors: profile.error?.fields ?? const {}),
          if (profile.error != null) AuthError(profile.error),
          AuthSubmit(
            label: 'Lanjut',
            busy: profile.busy,
            onPressed: _savePerson,
          ),
        ],
      ),
      3 => (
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
      children: [if (_step > 1) StepProgress(_step, _steps), ...children],
    );
  }
}

class StepProgress extends StatelessWidget {
  const StepProgress(this.step, this.steps, {super.key});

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
