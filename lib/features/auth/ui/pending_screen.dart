import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'auth_widgets.dart';

class PendingScreen extends StatelessWidget {
  const PendingScreen({super.key});

  @override
  Widget build(BuildContext context) => AuthPage(
    title: 'Menunggu persetujuan',
    footer: [
      TextButton(
        onPressed: () => context.go('/masuk'),
        child: const Text('Kembali ke halaman masuk'),
      ),
    ],
    children: const [
      AuthNotice(
        'Email Anda sudah terverifikasi. Akun Anda akan diperiksa, dan '
        'kabarnya kami kirim lewat email.',
      ),
    ],
  );
}
