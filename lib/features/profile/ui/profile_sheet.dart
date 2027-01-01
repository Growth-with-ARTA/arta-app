import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/inputs.dart';
import '../../../shared/surfaces.dart';
import '../../auth/ui/auth_widgets.dart';
import '../../transactions/data/transaction.dart';
import '../../transactions/state/transactions_view_model.dart';
import '../data/profile_repository.dart';
import '../state/me_view_model.dart';
import 'person_fields.dart';

class ProfileSheet extends ConsumerStatefulWidget {
  const ProfileSheet(this.me, {super.key});

  final Me me;

  @override
  ConsumerState<ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends ConsumerState<ProfileSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.me.displayName);
  late final _person = PersonDraft(widget.me);
  late int _day = widget.me.periodStartDay;

  @override
  void dispose() {
    _name.dispose();
    _person.place.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final movesSalary =
        _day != widget.me.periodStartDay &&
        (ref.read(transactionsProvider).value ?? const <Transaction>[]).any(
          (t) => !t.deleted && t.countsOn != null,
        );
    final saved = await ref
        .read(profileFormProvider.notifier)
        .save(name: _name.text, periodStartDay: _day, person: _person.fields);
    if (!saved || !mounted) return;
    Navigator.of(context).pop();
    showMessage(
      messenger,
      movesSalary
          ? 'Awal periode tersimpan. Periksa lagi gaji yang Anda tandai untuk '
                'bulan lain.'
          : 'Profil tersimpan.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileFormProvider);
    // Keeps them at hand for [_save].
    ref.watch(transactionsProvider);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Profil dan periode',
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
          TextFormField(
            controller: _name,
            enabled: !state.busy,
            decoration: InputDecoration(
              labelText: 'Nama',
              errorText: state.error?.fields['display_name'],
            ),
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            validator: (value) =>
                value!.trim().isEmpty ? 'Isi nama Anda.' : null,
          ),
          PersonFields(_person, errors: state.error?.fields ?? const {}),
          PeriodDayField(
            selected: _day,
            onSelect: (day) => setState(() => _day = day),
          ),
          if (state.error != null) AuthError(state.error),
          AuthSubmit(label: 'Simpan', busy: state.busy, onPressed: _save),
        ],
      ),
    );
  }
}
