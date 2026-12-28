import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../data/goal.dart';
import 'saves_rows.dart';

/// Adds a goal, or changes [goal]. The emergency fund has a form of its own.
Future<void> showGoalForm(BuildContext context, [Goal? goal]) =>
    showArtaSheet<void>(context, (_) => _GoalForm(goal));

/// The deadline as the API wants it: empty takes one away.
Map<String, Object?> deadlineField(DateTime? day, Goal? before) => {
  if (day != null)
    'deadline': apiDate(day)
  else if (before?.deadline != null)
    'deadline': '',
};

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm(this.goal);

  final Goal? goal;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm> with SavesRows {
  final _form = GlobalKey<FormState>();
  late final Goal? _before = widget.goal;
  late final _name = TextEditingController(text: _before?.name);
  late final _target = TextEditingController(
    text: MoneyField.textOf(_before?.targetAmount ?? 0),
  );
  late final _purpose = TextEditingController(text: _before?.purpose);
  late final _current = TextEditingController(text: _before?.current);
  late GoalKind _kind = _before?.kind ?? GoalKind.general;
  late GoalPriority _priority = _before?.priority ?? GoalPriority.important;
  late GoalStatus _status = _before?.status ?? GoalStatus.active;
  late DateTime? _deadline = _before?.deadline;

  @override
  void dispose() {
    for (final controller in [_name, _target, _purpose, _current]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final name = _name.text.trim();
    final purpose = _purpose.text.trim();
    final current = _current.text.trim();
    final fields = <String, Object?>{
      'name': name,
      'target_amount': MoneyField.amountOf(_target),
      'priority': _priority.api,
      // Left out when unchanged: an older API refuses fields it does not know.
      if (purpose != (_before?.purpose ?? '')) 'purpose': purpose,
      if (current != (_before?.current ?? '')) 'current': current,
      ...deadlineField(_deadline, _before),
    };
    save(
      (actions) => _before == null
          ? actions.add(RowType.goal, {...fields, 'kind': _kind.name})
          : actions.change(RowType.goal, _before.row, {
              ...fields,
              'status': _status.name,
            }),
      '$name tersimpan.',
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Semantics(
          header: true,
          child: Text(
            _before == null ? 'Tambah tujuan' : 'Ubah ${_before.name}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        TextFormField(
          controller: _name,
          decoration: const InputDecoration(
            labelText: 'Nama',
            hintText: 'Misalnya Laptop kerja',
          ),
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          inputFormatters: [LengthLimitingTextInputFormatter(40)],
          validator: (value) =>
              value!.trim().isEmpty ? 'Isi nama tujuannya.' : null,
        ),
        MoneyField(
          controller: _target,
          label: 'Target',
          validator: (_) =>
              MoneyField.amountOf(_target) == 0 ? 'Isi targetnya.' : null,
        ),
        TextFormField(
          controller: _purpose,
          decoration: const InputDecoration(
            labelText: 'Untuk apa, opsional',
            hintText: 'Misalnya belajar untuk sertifikasi',
          ),
          textCapitalization: TextCapitalization.sentences,
          minLines: 1,
          maxLines: 3,
          inputFormatters: [LengthLimitingTextInputFormatter(200)],
        ),
        TextFormField(
          controller: _current,
          decoration: const InputDecoration(
            labelText: 'Yang dipakai sekarang, opsional',
            hintText: 'Misalnya laptop 2017, sering mati',
            helperText:
                'Tulis juga kondisinya, atau "belum punya". Bila Anda '
                'menyetujui AI, kedua isian ini dibaca Tanya ARTA supaya '
                'sarannya sesuai keadaan Anda.',
            helperMaxLines: 6,
          ),
          textCapitalization: TextCapitalization.sentences,
          minLines: 1,
          maxLines: 3,
          inputFormatters: [LengthLimitingTextInputFormatter(200)],
        ),
        if (_before == null)
          Choices(
            label: 'Jenis',
            options: [
              for (final kind in [GoalKind.general, GoalKind.education])
                (kind, kind.label, kind.icon),
            ],
            selected: _kind,
            onSelect: (kind) => setState(() => _kind = kind),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Choices(
              label: 'Prioritas',
              options: [
                for (final p in GoalPriority.values) (p, p.label, null),
              ],
              selected: _priority,
              onSelect: (p) => setState(() => _priority = p),
            ),
            Text(
              _priority.explanation,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: artaColors.onSurfaceVariant),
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
        Pressable(
          child: FilledButton(
            onPressed: busy ? null : _save,
            child: const Text('Simpan'),
          ),
        ),
      ],
    ),
  );
}

class StatusChoices extends StatelessWidget {
  const StatusChoices(this.selected, {super.key, required this.onSelect});

  final GoalStatus selected;
  final ValueChanged<GoalStatus> onSelect;

  @override
  Widget build(BuildContext context) => Choices(
    label: 'Status',
    options: [for (final s in GoalStatus.values) (s, s.label, s.icon)],
    selected: selected,
    onSelect: onSelect,
  );
}

/// The day a goal should be there. It can be left out, and taken away again.
class DeadlineRow extends StatelessWidget {
  const DeadlineRow(this.day, {super.key, required this.onChanged});

  final DateTime? day;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) => DayRow(
    day,
    label: 'Tenggat, opsional',
    empty: 'Tanpa tenggat',
    first: DateUtils.dateOnly(DateTime.now()),
    last: DateTime(2100),
    onChanged: onChanged,
  );
}
