import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../overview/state/overview_view_model.dart';
import '../data/wish.dart';
import 'saves_rows.dart';

/// Writes down something to wait with, or changes [wish].
Future<void> showWishForm(BuildContext context, [Wish? wish]) =>
    showArtaSheet<void>(context, (_) => _WishForm(wish));

/// Lets [wish] wait from today on.
Future<void> showWaitForm(BuildContext context, Wish wish) =>
    showArtaSheet<void>(context, (_) => _WaitForm(wish));

const _short = 7;
const _long = 30;

String _dayIn(int days) {
  final now = DateTime.now();
  return apiDate(DateTime(now.year, now.month, now.day + days));
}

class _WaitChoices extends StatelessWidget {
  const _WaitChoices(this.days, {required this.onSelect});

  final int days;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      const ExcludeSemantics(child: GroupLabel('Lama menunggu')),
      Segments(
        label: 'Lama menunggu',
        options: const [
          (_short, '7 hari', null),
          (14, '14 hari', null),
          (_long, '30 hari', null),
        ],
        selected: days,
        onSelect: onSelect,
      ),
    ],
  );
}

class _WishForm extends ConsumerStatefulWidget {
  const _WishForm(this.wish);

  final Wish? wish;

  @override
  ConsumerState<_WishForm> createState() => _WishFormState();
}

class _WishFormState extends ConsumerState<_WishForm> with SavesRows {
  final _form = GlobalKey<FormState>();
  late final Wish? _before = widget.wish;
  late final _name = TextEditingController(text: _before?.name);
  late final _price = TextEditingController(
    text: MoneyField.textOf(_before?.price ?? 0),
  );
  late final _current = TextEditingController(text: _before?.current);
  late final _repair = TextEditingController(
    text: MoneyField.textOf(_before?.repairCost ?? 0),
  );
  late final _reason = TextEditingController(text: _before?.reason);

  /// Null until the user chose; the price decides so long.
  int? _days;

  @override
  void dispose() {
    for (final controller in [_name, _price, _current, _repair, _reason]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save(int days) {
    if (!_form.currentState!.validate()) return;
    final name = _name.text.trim();
    final repair = MoneyField.amountOf(_repair);
    final fields = <String, Object?>{
      'name': name,
      'price': MoneyField.amountOf(_price),
      'current': _current.text.trim(),
      // 0 takes it away again.
      if (repair > 0 || (_before?.repairCost ?? 0) > 0) 'repair_cost': repair,
      'reason': _reason.text.trim(),
    };
    save(
      (actions) => _before == null
          ? actions.add(RowType.wish, {...fields, 'wait_until': _dayIn(days)})
          : actions.change(RowType.wish, _before.row, fields),
      _before == null
          ? '$name ditunda. ARTA bertanya lagi $days hari lagi.'
          : '$name tersimpan.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final longFrom = ref.watch(
      overviewProvider.select((o) => o?.wishes?.longWaitFrom),
    );
    final isLarge = longFrom != null && MoneyField.amountOf(_price) >= longFrom;
    final days = _days ?? (isLarge ? _long : _short);
    final quiet = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: artaColors.onSurfaceVariant);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          Semantics(
            header: true,
            child: Text(
              _before == null ? 'Tunda keinginan' : 'Ubah ${_before.name}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Yang diinginkan',
              hintText: 'Misalnya Sepeda lipat baru',
            ),
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            inputFormatters: [LengthLimitingTextInputFormatter(40)],
            validator: (value) =>
                value!.trim().isEmpty ? 'Isi yang Anda inginkan.' : null,
          ),
          MoneyField(
            controller: _price,
            label: 'Harga penuh',
            helper: 'Harga tunainya, bukan cicilan per bulan.',
            validator: (_) =>
                MoneyField.amountOf(_price) == 0 ? 'Isi harganya.' : null,
            onChanged: (_) => setState(() {}),
          ),
          TextFormField(
            controller: _current,
            decoration: const InputDecoration(
              labelText: 'Yang dipakai sekarang, opsional',
              hintText: 'Misalnya Sepeda lama, rem aus',
            ),
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            inputFormatters: [LengthLimitingTextInputFormatter(80)],
          ),
          MoneyField(controller: _repair, label: 'Biaya memperbaiki, opsional'),
          TextFormField(
            controller: _reason,
            decoration: const InputDecoration(labelText: 'Alasan, opsional'),
            textCapitalization: TextCapitalization.sentences,
            minLines: 1,
            maxLines: 4,
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
          ),
          if (_before == null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                _WaitChoices(
                  days,
                  onSelect: (days) => setState(() => _days = days),
                ),
                Text(
                  isLarge
                      ? 'Harganya 10% atau lebih dari rata-rata pendapatan '
                            'Anda, jadi disarankan 30 hari. Bebas diubah.'
                      : 'Setelah itu ARTA bertanya apakah Anda masih ingin '
                            'membelinya.',
                  style: quiet,
                ),
              ],
            ),
          Pressable(
            child: FilledButton(
              onPressed: busy ? null : () => _save(days),
              child: const Text('Simpan'),
            ),
          ),
        ],
      ),
    );
  }
}

class _WaitForm extends ConsumerStatefulWidget {
  const _WaitForm(this.wish);

  final Wish wish;

  @override
  ConsumerState<_WaitForm> createState() => _WaitFormState();
}

class _WaitFormState extends ConsumerState<_WaitForm> with SavesRows {
  int _days = _short;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 18,
    children: [
      Semantics(
        header: true,
        child: Text(
          'Tunggu lagi',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      _WaitChoices(_days, onSelect: (days) => setState(() => _days = days)),
      Pressable(
        child: FilledButton(
          onPressed: busy
              ? null
              : () => save(
                  (actions) => actions.change(RowType.wish, widget.wish.row, {
                    'status': WishStatus.waiting.name,
                    'wait_until': _dayIn(_days),
                  }),
                  'ARTA bertanya lagi $_days hari lagi.',
                ),
          child: const Text('Simpan'),
        ),
      ),
    ],
  );
}
