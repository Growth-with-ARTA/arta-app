import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../auth/ui/auth_widgets.dart';
import '../data/profile_repository.dart';
import '../state/me_view_model.dart';
import 'living_cost.dart';

enum _Children {
  none('Belum berencana'),
  planned('Berencana'),
  yes('Sudah ada');

  const _Children(this.label);

  final String label;
}

/// What a month costs, who depends on the user and where their income comes
/// from, while it is being filled in.
class SituationDraft {
  SituationDraft(Me? me)
    : _marital = me?.maritalStatus,
      _children = switch ((me?.hasChildren, me?.plansChildren)) {
        (true, _) => _Children.yes,
        (_, true) => _Children.planned,
        (null, null) => null,
        _ => _Children.none,
      },
      _supports = me?.supportsOthers,
      _employment = me?.employment,
      _costBefore = me?.livingCost ?? 0,
      _incomeBefore = me?.incomeNote ?? '';

  String? _marital;
  _Children? _children;
  bool? _supports;
  Employment? _employment;
  final int _costBefore;
  late final _cost = TextEditingController(
    text: MoneyField.textOf(_costBefore),
  );
  final String _incomeBefore;
  late final _income = TextEditingController(text: _incomeBefore);

  void dispose() {
    _cost.dispose();
    _income.dispose();
  }

  /// As the API takes it: what is not answered stays away, and an empty
  /// employment clears.
  Map<String, Object?> get fields => {
    'marital_status': ?_marital,
    if (_children case final children?) ...{
      'has_children': children == _Children.yes,
      'plans_children': children == _Children.planned,
    },
    'supports_others': ?_supports,
    'employment': _employment?.name ?? '',
    // An older API does not know these two.
    if (MoneyField.amountOf(_cost) != _costBefore)
      'living_cost': MoneyField.amountOf(_cost),
    if (_income.text.trim() != _incomeBefore)
      'income_note': _income.text.trim(),
  };
}

/// None of these has to be filled in.
class SituationFields extends StatefulWidget {
  const SituationFields(this.draft, {super.key});

  final SituationDraft draft;

  @override
  State<SituationFields> createState() => _SituationFieldsState();
}

class _SituationFieldsState extends State<SituationFields> {
  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        LivingCostField(draft._cost),
        Choices(
          label: 'Status',
          options: const [
            ('single', 'Lajang', null),
            ('married', 'Menikah', null),
          ],
          selected: draft._marital,
          onSelect: (v) => setState(() => draft._marital = v),
        ),
        Choices(
          label: 'Anak',
          options: [for (final c in _Children.values) (c, c.label, null)],
          selected: draft._children,
          onSelect: (v) => setState(() => draft._children = v),
        ),
        Choices(
          label: 'Menanggung orang lain, misalnya orang tua atau adik',
          options: const [(true, 'Ya', null), (false, 'Tidak', null)],
          selected: draft._supports,
          onSelect: (v) => setState(() => draft._supports = v),
        ),
        Choices(
          label: 'Pekerjaan',
          options: [for (final e in Employment.values) (e, e.label, null)],
          selected: draft._employment,
          // A second tap takes it back.
          onSelect: (v) => setState(
            () => draft._employment = v == draft._employment ? null : v,
          ),
        ),
        TextFormField(
          controller: draft._income,
          decoration: const InputDecoration(
            labelText: 'Penghasilan ke depan, opsional',
            hintText: 'Misalnya kontrak sampai Juni',
            helperText:
                'Tulis yang mungkin berubah, seperti kontrak habis atau pindah '
                'kerja. Bila Anda menyetujui AI, isian ini dibaca Tanya ARTA '
                'supaya rencananya tidak menganggap penghasilan Anda tetap.',
            helperMaxLines: 6,
          ),
          textCapitalization: TextCapitalization.sentences,
          minLines: 1,
          maxLines: 4,
          inputFormatters: [LengthLimitingTextInputFormatter(300)],
        ),
      ],
    );
  }
}

class SituationSheet extends ConsumerStatefulWidget {
  const SituationSheet(this.me, {super.key});

  final Me me;

  @override
  ConsumerState<SituationSheet> createState() => _SituationSheetState();
}

class _SituationSheetState extends ConsumerState<SituationSheet> {
  late final _draft = SituationDraft(widget.me);

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await ref
        .read(profileFormProvider.notifier)
        .save(emergency: _draft.fields);
    if (!saved || !mounted) return;
    Navigator.of(context).pop();
    showMessage(messenger, 'Keluarga dan pekerjaan tersimpan.');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final state = ref.watch(profileFormProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Semantics(
          header: true,
          child: Text('Keluarga dan pekerjaan', style: text.displaySmall),
        ),
        Text(
          'ARTA memakainya untuk menyarankan dana darurat dan rencana alokasi. '
          'Semuanya boleh dikosongkan. Yang dibaca AI hanya Biaya hidup sebulan '
          'dan Penghasilan ke depan.',
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
          textAlign: prose(context),
        ),
        SituationFields(_draft),
        if (state.error case final error?)
          ErrorLine(
            error.fields.isEmpty
                ? error.message
                : error.fields.values.join(' '),
          ),
        AuthSubmit(label: 'Simpan', busy: state.busy, onPressed: _save),
      ],
    );
  }
}
