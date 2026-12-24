import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/coming_soon.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';

/// Questions about one's own money. Filled in F5.
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) => ArtaPage(
    title: 'Tanya ARTA',
    children: [
      EmptyPanel(
        icon: Icons.forum_rounded,
        text:
            'Di sini Anda akan bisa bertanya tentang keuangan sendiri. '
            'Sebelum Anda menyetujuinya, tidak ada data yang dikirim ke '
            'layanan AI.',
        action: Pressable(
          child: FilledButton(
            style: quietButton,
            onPressed: () => context.go('/'),
            child: const Text('Lihat ringkasan di Beranda'),
          ),
        ),
      ),
      const ComingSoon([
        (
          Icons.question_answer_rounded,
          'Percakapan',
          'Misalnya "Ke mana uang saya paling banyak pergi bulan ini?"',
        ),
        (
          Icons.history_rounded,
          'Riwayat',
          'Pertanyaan sebelumnya, bisa dihapus kapan saja',
        ),
      ]),
    ],
  );
}
