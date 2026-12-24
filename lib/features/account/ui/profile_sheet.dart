import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/fields.dart';
import '../../../app/surfaces.dart';
import '../../auth/ui/auth_widgets.dart';
import '../data/account_repository.dart';
import '../state/me_view_model.dart';

class ProfileSheet extends ConsumerStatefulWidget {
  const ProfileSheet(this.me, {super.key});

  final Me me;

  @override
  ConsumerState<ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends ConsumerState<ProfileSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.me.displayName);
  late int _day = widget.me.periodStartDay;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final saved = await ref
        .read(profileFormProvider.notifier)
        .save(name: _name.text, periodStartDay: _day);
    if (!saved || !mounted) return;
    Navigator.of(context).pop();
    showMessage(messenger, 'Profil tersimpan.');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileFormProvider);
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
