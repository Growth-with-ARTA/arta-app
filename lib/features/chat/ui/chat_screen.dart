import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/coming_soon.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../profile/state/me_view_model.dart';
import '../../profile/ui/ai_consent.dart';

/// Questions about one's own money. Filled in F5.1.
class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agreed = ref.watch(meProvider.select((me) => me?.aiEnabled ?? false));
    return ArtaPage(
      // Starts at the top again: this page is much shorter than the question.
      key: ValueKey(agreed),
      title: 'Tanya ARTA',
      children: [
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
        if (!agreed)
          const AiConsent()
        else
          EmptyPanel(
            icon: Icons.forum_rounded,
            text:
                'Anda sudah menyetujui AI. Percakapannya belum ada di versi ini, '
                'jadi belum ada data yang dikirim.',
            action: Pressable(
              child: FilledButton(
                style: quietButton,
                onPressed: () => context.go('/akun/ai'),
                child: const Text('Buka Privasi dan AI'),
              ),
            ),
          ),
      ],
    );
  }
}
