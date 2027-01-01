import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/inputs.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../auth/ui/auth_widgets.dart';
import '../state/me_view_model.dart';

/// What a month costs without what comes back by itself.
class LivingCostField extends StatelessWidget {
  const LivingCostField(this.controller, {super.key, this.validator});

  final TextEditingController controller;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) => MoneyField(
    controller: controller,
    label: 'Biaya hidup sebulan',
    helper:
        'Untuk makan, transportasi, dan belanja harian. Jangan masukkan '
        'tagihan, langganan, sedekah, dan cicilan, karena ARTA menghitungnya '
        'terpisah.',
    validator: validator,
  );
}

Future<void> showLivingCost(BuildContext context) => showArtaSheet<void>(
  context,
  (_) => Builder(
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Berapa biaya hidup Anda sebulan?',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        LivingCostForm(
          label: 'Simpan',
          onSaved: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  ),
);

/// Asks for it on its own, where a number waits for it.
class LivingCostForm extends ConsumerStatefulWidget {
  const LivingCostForm({super.key, required this.label, this.onSaved});

  final String label;
  final VoidCallback? onSaved;

  @override
  ConsumerState<LivingCostForm> createState() => _LivingCostFormState();
}

class _LivingCostFormState extends ConsumerState<LivingCostForm> {
  final _form = GlobalKey<FormState>();
  late final int _before = ref.read(meProvider)?.livingCost ?? 0;
  late final _amount = TextEditingController(text: MoneyField.textOf(_before));

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final saved = await ref
        .read(profileFormProvider.notifier)
        .save(emergency: {'living_cost': MoneyField.amountOf(_amount)});
    if (!saved) return;
    showMessage(messenger, 'Biaya hidup tersimpan.');
    if (mounted) widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileFormProvider);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          LivingCostField(
            _amount,
            // Emptying it takes an earlier answer back.
            validator: (_) => _before == 0 && MoneyField.amountOf(_amount) == 0
                ? 'Isi perkiraannya.'
                : null,
          ),
          if (state.error case final error?)
            ErrorLine(switch (error.code) {
              'network' || 'timeout' =>
                'Biaya hidup butuh koneksi untuk disimpan. Isian Anda tetap ada '
                    'di sini.',
              _ => error.fields['living_cost'] ?? error.message,
            }),
          AuthSubmit(label: widget.label, busy: state.busy, onPressed: _save),
          Text(
            'Bila Anda menyetujui AI, angka ini dibaca Tanya ARTA.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: artaColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
