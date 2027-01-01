import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/row_type.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../auth/ui/auth_widgets.dart';
import '../state/me_view_model.dart';

class AiPrivacyScreen extends StatelessWidget {
  const AiPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) => ArtaPage(
    title: 'Privasi dan AI',
    backTo: '/akun',
    children: [
      // Also without consent: it stays the user's to read and delete.
      Panel(
        padding: EdgeInsets.zero,
        child: PanelRow(
          leading: const IconTile(Icons.bookmark_rounded),
          title: 'Yang ARTA tahu tentang Anda',
          subtitle: 'Lihat, ubah, atau hapus yang diingat Tanya ARTA',
          onTap: () => context.go('/akun/ingatan'),
        ),
      ),
      const AiConsent(),
    ],
  );
}

/// What goes to the language model, and the choice to allow or withdraw it.
class AiConsent extends ConsumerWidget {
  const AiConsent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WhenReady(
    // The profile comes with the first rows.
    type: RowType.account,
    builder: (_) => switch (ref.watch(meProvider)?.aiEnabled) {
      null => const SizedBox.shrink(),
      final enabled => _Choice(
        enabled,
        web: ref.watch(meProvider.select((me) => me!.webSearchEnabled)),
      ),
    },
  );
}

class _Choice extends ConsumerWidget {
  const _Choice(this.enabled, {required this.web});

  final bool enabled;
  final bool web;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final state = ref.watch(profileFormProvider);

    Future<void> choose() async {
      final messenger = ScaffoldMessenger.of(context);
      final saved = await ref
          .read(profileFormProvider.notifier)
          .setAi(enabled: !enabled);
      if (!saved || !messenger.mounted) return;
      showMessage(
        messenger,
        enabled ? 'Persetujuan AI dicabut.' : 'Pemakaian AI disetujui.',
      );
    }

    Future<void> search(bool on) async {
      final messenger = ScaffoldMessenger.of(context);
      final saved = await ref
          .read(profileFormProvider.notifier)
          .setAi(enabled: true, web: on);
      if (!saved || !messenger.mounted) return;
      showMessage(
        messenger,
        on ? 'Pencarian internet dinyalakan.' : 'Pencarian internet dimatikan.',
      );
    }

    return PanelColumns(
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Semantics(
                header: true,
                child: Text(
                  enabled ? 'Anda sudah menyetujui AI' : 'AI belum disetujui',
                  style: text.headlineSmall,
                ),
              ),
              Text(
                enabled
                    ? 'Setelah dicabut, ARTA tidak mengirim apa pun lagi dan '
                          'menghapus indeks pencariannya. Percakapan dan '
                          'insight Anda tetap ada. Yang sudah terkirim '
                          'tidak bisa ditarik kembali.'
                    : 'Tanya ARTA dan insight memakai model bahasa '
                          'milik pihak lain. Sebelum Anda setuju, tidak ada data yang '
                          'dikirim ke sana.',
                style: text.bodyMedium?.copyWith(
                  color: artaColors.onSurfaceVariant,
                ),
                textAlign: prose(context),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [
            const PanelGroup(
              'Bila Anda setuju',
              children: [
                PanelRow(
                  leading: IconTile(Icons.upload_rounded),
                  title: 'Yang dikirim',
                  subtitle:
                      'Pertanyaan dan percakapan Anda, nama dompet dan kategori, '
                      'angka yang dihitung ARTA '
                      'seperti saldo dan total per kategori, tujuan Anda beserta '
                      'isian "Untuk apa" dan "Yang dipakai sekarang", isian '
                      '"Biaya hidup sebulan" dan "Penghasilan ke depan", yang Anda '
                      'simpan di "Yang ARTA tahu tentang Anda", serta semua catatan '
                      'transaksi, nama merchant, dan ringkasan periode. Catatan '
                      'dan ringkasan itu juga dikirim sebelum Anda bertanya, untuk '
                      'dibuatkan indeks pencarian. Setelah satu minggu, periode, '
                      'atau tahun berakhir, angka dan nama kategorinya juga dikirim '
                      'tanpa menunggu Anda, untuk ditulis menjadi insight.',
                ),
                PanelRow(
                  leading: IconTile(Icons.lock_rounded),
                  title: 'Yang tidak dikirim',
                  subtitle:
                      'Email, password, kunci masuk, isi Jeda beli, status '
                      'keluarga, tanggungan, dan pekerjaan. Jangan menulis '
                      'password di catatan, tujuan, pertanyaan, atau hal yang '
                      'diingat.',
                ),
                PanelRow(
                  leading: IconTile(Icons.dns_rounded),
                  title: 'Siapa yang menerima',
                  subtitle:
                      'OpenRouter dan penyedia model yang dipilihnya, bisa di luar '
                      'Indonesia. ARTA meminta hanya penyedia yang tidak menyimpan '
                      'isinya dan tidak memakainya untuk melatih model.',
                ),
                PanelRow(
                  leading: IconTile(Icons.info_rounded),
                  title: 'Batas jawabannya',
                  subtitle:
                      'AI bisa keliru, dan jawabannya bukan nasihat keuangan atau '
                      'investasi.',
                ),
              ],
            ),
            if (enabled)
              Panel(
                child: SwitchLine(
                  title: 'Cari di internet',
                  explanation:
                      'Tanya ARTA bisa mencari harga dan pembanding barang. '
                      'Yang dikirim ke mesin pencari hanya kata kunci, seperti '
                      'nama barangnya, tanpa catatan atau saldo Anda. Mesin '
                      'pencari bisa menyimpan kata kunci itu.',
                  value: web,
                  onChanged: state.busy ? (_) {} : search,
                ),
              ),
            if (state.error != null) AuthError(state.error),
            AuthSubmit(
              label: enabled ? 'Cabut persetujuan' : 'Setujui pemakaian AI',
              busy: state.busy,
              style: enabled ? quietButton : null,
              onPressed: choose,
            ),
            TextButton(
              onPressed: () => context.push('/privasi'),
              child: const Text('Baca kebijakan privasi'),
            ),
          ],
        ),
      ],
    );
  }
}
