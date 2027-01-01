import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../profile/state/me_view_model.dart';
import '../../profile/ui/situation_fields.dart';
import '../data/goal.dart';
import 'goal_form.dart';
import 'saves_rows.dart';

/// Asks what the size of the emergency fund depends on. Without [goal] it also
/// starts one.
Future<void> showEmergencyForm(BuildContext context, [Goal? goal]) =>
    showArtaSheet<void>(context, (_) => _EmergencyForm(goal));

class _EmergencyForm extends ConsumerStatefulWidget {
  const _EmergencyForm(this.goal);

  final Goal? goal;

  @override
  ConsumerState<_EmergencyForm> createState() => _EmergencyFormState();
}

class _EmergencyFormState extends ConsumerState<_EmergencyForm> with SavesRows {
  late final Goal? _before = widget.goal;
  late final _me = ref.read(meProvider);
  late final _situation = SituationDraft(_me);
  late String _basis = _me?.emergencyBasis ?? 'expense';

  /// 0 follows the family.
  late int _multiplier = _me?.emergencyMultiplier ?? 0;
  late DateTime? _deadline = _before?.deadline;
  late GoalStatus _status = _before?.status ?? GoalStatus.active;

  @override
  void dispose() {
    _situation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final asked = await ref
        .read(profileFormProvider.notifier)
        .save(
          emergency: {
            ..._situation.fields,
            'emergency_basis': _basis,
            'emergency_multiplier': _multiplier,
          },
        );
    if (!asked || !mounted) return;
    final fields = deadlineField(_deadline, _before);
    await save(
      (actions) => _before == null
          ? actions.add(RowType.goal, {
              'name': GoalKind.emergency.label,
              'kind': GoalKind.emergency.name,
              ...fields,
            })
          : actions.change(RowType.goal, _before.row, {
              ...fields,
              'status': _status.name,
            }),
      'Dana darurat tersimpan.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    final state = ref.watch(profileFormProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Semantics(
          header: true,
          child: Text(
            _before == null ? 'Siapkan dana darurat' : 'Ubah dana darurat',
            style: text.headlineSmall,
          ),
        ),
        Text(
          'Besarnya bergantung pada biaya hidup, siapa yang Anda tanggung, '
          'dan pekerjaan Anda. Enam isian pertama boleh dikosongkan. Yang '
          'dibaca AI hanya Biaya hidup sebulan dan Penghasilan ke depan.',
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
          textAlign: prose(context),
        ),
        SituationFields(_situation),
        Choices(
          label: 'Dihitung dari rata-rata per periode',
          options: const [
            ('expense', 'Kebutuhan', null),
            ('income', 'Pendapatan', null),
          ],
          selected: _basis,
          onSelect: (v) => setState(() => _basis = v),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Choices(
              label: 'Berapa kali',
              options: [
                for (var n = 3; n <= 6; n++) (n, '$n kali', null),
                (0, 'Ikuti keadaan Anda', null),
              ],
              selected: _multiplier,
              onSelect: (v) => setState(() => _multiplier = v),
            ),
            Text(
              'Mengikuti keadaan Anda berarti 3 kali. Menjadi 4 kali bila '
              'menikah, menanggung orang lain, atau karyawan kontrak, dan 6 '
              'kali bila punya anak, pekerja lepas, atau punya usaha.',
              style: quiet,
            ),
          ],
        ),
        DeadlineRow(
          _deadline,
          onChanged: (day) => setState(() => _deadline = day),
        ),
        if (_before != null)
          StatusChoices(
            _status,
            onSelect: (status) => setState(() => _status = status),
          ),
        if (state.error case final error?)
          ErrorLine(
            error.fields.isEmpty
                ? error.message
                : error.fields.values.join(' '),
          ),
        Pressable(
          child: FilledButton(
            onPressed: busy || state.busy ? null : _save,
            child: Text(state.busy ? 'Menyimpan…' : 'Simpan'),
          ),
        ),
        Text('Butuh koneksi.', textAlign: TextAlign.center, style: quiet),
      ],
    );
  }
}
