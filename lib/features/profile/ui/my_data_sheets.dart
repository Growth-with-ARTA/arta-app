import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/submit_state.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../auth/ui/auth_widgets.dart';
import '../state/my_data_view_model.dart';

class ExportSheet extends ConsumerWidget {
  const ExportSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = myDataProvider(MyData.export);
    final state = ref.watch(provider);
    return _Sheet(
      title: 'Unduh data Anda',
      intro:
          'Satu file JSON berisi profil, dompet, kategori, transaksi, '
          'anggaran, tujuan, dan pencocokan saldo, termasuk yang sudah diarsipkan atau dihapus. '
          'File ini tidak dikunci, jadi simpan di tempat yang hanya bisa '
          'Anda buka.',
      children: [
        if (state.error != null) AuthError(state.error),
        AuthSubmit(
          label: 'Unduh',
          busy: state.busy,
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final saved = await ref.read(provider.notifier).export();
            if (!saved || !context.mounted) return;
            Navigator.of(context).pop();
            showMessage(messenger, 'Data Anda sudah diunduh.');
          },
        ),
      ],
    );
  }
}

class DeleteAccountSheet extends ConsumerStatefulWidget {
  const DeleteAccountSheet({super.key});

  @override
  ConsumerState<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends ConsumerState<DeleteAccountSheet> {
  static final _provider = myDataProvider(MyData.delete);

  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (!_form.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final deleted = await ref.read(_provider.notifier).delete(_password.text);
    if (!deleted) return;
    if (mounted) Navigator.of(context).pop();
    showMessage(messenger, 'Akun dan data Anda sudah dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final SubmitState state = ref.watch(_provider);
    return _Sheet(
      title: 'Hapus akun?',
      intro:
          'Semua dompet, transaksi, anggaran, dan tujuan Anda dihapus '
          'permanen dari server dan perangkat ini. Unduh data Anda dulu bila masih '
          'dibutuhkan.\n\n'
          'Perangkat lain yang pernah Anda pakai masih menyimpan salinannya. '
          'Keluar dari ARTA di sana sebelum menghapus akun.',
      children: [
        Form(
          key: _form,
          child: PasswordField(
            controller: _password,
            state: state,
            onChanged: ref.read(_provider.notifier).edited,
            onSubmitted: _delete,
          ),
        ),
        if (state.error != null) AuthError(state.error),
        AuthSubmit(
          label: 'Hapus permanen',
          busy: state.busy,
          style: dangerButton,
          onPressed: _delete,
        ),
        Pressable(
          child: FilledButton(
            style: quietButton,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
        ),
      ],
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({
    required this.title,
    required this.intro,
    required this.children,
  });

  final String title;
  final String intro;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Semantics(header: true, child: Text(title, style: text.displaySmall)),
        Text(
          intro,
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
          textAlign: prose(context),
        ),
        const SizedBox(height: 4),
        ...children,
      ],
    );
  }
}
