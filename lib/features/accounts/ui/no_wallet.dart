import 'package:flutter/material.dart';

import '../../../shared/motion.dart';
import 'account_form.dart';

/// In place of a form that needs a wallet while there is none.
class NoWallet extends StatelessWidget {
  const NoWallet({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      Semantics(
        header: true,
        child: Text(
          'Tambah dompet dulu',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      const Text(
        'Setiap catatan masuk atau keluar dari sebuah dompet, misalnya '
        'rekening atau uang tunai.',
      ),
      Pressable(
        child: FilledButton(
          onPressed: () => showAccountForm(context),
          child: const Text('Tambah dompet'),
        ),
      ),
    ],
  );
}
