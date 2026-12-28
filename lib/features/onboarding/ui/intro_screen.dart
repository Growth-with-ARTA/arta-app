import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/session_view_model.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../auth/ui/auth_widgets.dart';
import '../state/intro_view_model.dart';
import 'onboarding_screen.dart';

/// What ARTA is for and how to use it: once before signing in, and again from
/// Akun whenever someone wants to read it.
class IntroScreen extends ConsumerStatefulWidget {
  const IntroScreen({super.key});

  @override
  ConsumerState<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends ConsumerState<IntroScreen> {
  /// Title, text, an example with made-up numbers, and where it is in ARTA.
  static const _pages = <(String, String, Widget, String?)>[
    (
      'Ke mana uang Anda pergi?',
      'ARTA mengumpulkan catatan Anda, lalu menunjukkan ke mana uangnya pergi '
          'dan langkah berikutnya.',
      _Example([
        FactRow('Kebutuhan', 'Rp2.500.000 · 50%'),
        ShareBar(50),
        FactRow('Keinginan', 'Rp1.500.000 · 30%'),
        ShareBar(30),
        FactRow('Tabungan', 'Rp1.000.000 · 20%'),
        ShareBar(20),
      ]),
      'Ada di Beranda',
    ),
    (
      'Mulai dari dompet',
      'Tambahkan rekening, e-wallet, uang tunai, dan utang beserta saldonya '
          'hari ini. Sesekali cocokkan dengan saldo asli, supaya uang yang '
          'lupa dicatat ketahuan.',
      _Example([
        FactRow('Bank', 'Rp3.200.000'),
        FactRow('E-wallet', 'Rp150.000'),
        FactRow('Tunai', 'Rp85.000'),
      ]),
      'Ada di Dompet',
    ),
    (
      'Catat dalam tiga langkah',
      'Isi nominal, pilih kategori, lalu simpan. Tetap bisa tanpa internet; '
          'catatannya terkirim saat Anda tersambung lagi.',
      _Example([
        FactRow('Nominal', 'Rp25.000'),
        FactRow('Kategori', 'Makan dan Minum'),
        FactRow('Dari', 'E-wallet'),
      ]),
      'Ada di Transaksi, tombol Catat',
    ),
    (
      'Temukan yang kecil tetapi sering',
      'Pengeluaran kecil mudah terlupa. ARTA menjumlahkannya dan membandingkan '
          'setiap kategori dengan periode sebelumnya.',
      _Example([
        FactRow('Kopi, 14 kali', 'Rp310.000'),
        FactRow('Parkir, 9 kali', 'Rp27.000'),
      ]),
      'Ada di Beranda, Lihat rinciannya',
    ),
    (
      'Rencanakan yang berikutnya',
      'Atur tagihan berulang, anggaran, dan tujuan di Rencana. Di Wawasan, 7 '
          'Tangga menunjukkan apa yang sebaiknya didahulukan.',
      _Example([
        FactRow('Dana darurat', 'Rp4.500.000 dari Rp9.000.000'),
        ShareBar(50),
      ]),
      'Ada di Rencana dan Wawasan',
    ),
    (
      'Datanya tetap milik Anda',
      'ARTA hanya mencatat. Uang Anda tidak pernah dipindahkan, dan ARTA tidak '
          'terhubung ke bank. ARTA bukan nasihat keuangan atau investasi.',
      _Example([
        IconLine(Icons.auto_awesome_rounded, 'AI hanya aktif bila Anda setuju'),
        IconLine(Icons.download_rounded, 'Semua data bisa diunduh'),
        IconLine(Icons.delete_rounded, 'Akun bisa dihapus kapan saja'),
      ]),
      null,
    ),
  ];

  int _page = 0;

  /// Where a swipe began.
  double _from = 0;

  void _turn(int by) {
    final page = _page + by;
    if (page >= 0 && page < _pages.length) setState(() => _page = page);
  }

  void _leave(String path) {
    ref.read(introSeenProvider.notifier).markSeen();
    context.go(path);
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(
      sessionProvider.select((s) => s.status == SessionStatus.signedIn),
    );
    final (title, intro, example, place) = _pages[_page];
    final last = _page == _pages.length - 1;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      // By distance: the speed of a very short swipe can have the wrong sign.
      onHorizontalDragDown: (drag) => _from = drag.globalPosition.dx,
      onHorizontalDragEnd: (drag) {
        final moved = drag.globalPosition.dx - _from;
        if (moved.abs() > 48) _turn(moved < 0 ? 1 : -1);
      },
      child: AuthPage(
        key: ValueKey(_page),
        title: title,
        intro: intro,
        footer: [
          if (_page > 0)
            TextButton(
              onPressed: () => _turn(-1),
              child: const Text('Kembali'),
            ),
          if (signedIn)
            TextButton(
              onPressed: () => _leave('/akun'),
              child: const Text('Tutup'),
            )
          else if (!last)
            TextButton(
              onPressed: () => _leave('/masuk'),
              child: const Text('Lewati'),
            ),
        ],
        children: [
          StepProgress(_page + 1, _pages.length),
          example,
          if (place != null) IconLine(Icons.place_rounded, place),
          if (!last)
            Pressable(
              child: FilledButton(
                onPressed: () => _turn(1),
                child: const Text('Lanjut'),
              ),
            )
          else if (signedIn)
            Pressable(
              child: FilledButton(
                onPressed: () => _leave('/akun/maxxing'),
                child: const Text('Lengkapi data saya'),
              ),
            )
          else ...[
            Pressable(
              child: FilledButton(
                onPressed: () => _leave('/daftar'),
                child: const Text('Buat akun'),
              ),
            ),
            Pressable(
              child: FilledButton(
                style: quietButton,
                onPressed: () => _leave('/masuk'),
                child: const Text('Saya sudah punya akun'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Made up, and it says so.
class _Example extends StatelessWidget {
  const _Example(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Panel(
    radius: 20,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        if (children.first is FactRow) const GroupLabel('Contoh'),
        ...children,
      ],
    ),
  );
}
