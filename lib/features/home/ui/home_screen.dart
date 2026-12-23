import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/glass.dart';
import '../../../app/motion.dart';
import '../../../core/api/api_exception.dart';
import '../../auth/state/session_view_model.dart';
import '../state/server_status_view_model.dart';

/// Placeholder until the overview of F2.3: it shows whether the API answers.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final status = ref.watch(serverStatusProvider);
    final user = ref.watch(sessionProvider.select((s) => s.user));

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Entrance(
          child: Semantics(
            header: true,
            child: Text(
              'Beranda',
              style: theme.textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Entrance(
          order: 1,
          child: GlassCard(
            child: AnimatedSwitcher(
              duration: motion(context, 320),
              switchInCurve: Curves.easeOutBack,
              child: KeyedSubtree(
                key: ValueKey((status.isLoading, status.hasError)),
                child: status.when(
                  skipLoadingOnRefresh: false,
                  loading: () => const Row(
                    children: [
                      SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                      SizedBox(width: 16),
                      Expanded(child: Text('Memeriksa server ARTA…')),
                    ],
                  ),
                  error: (error, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StatusLine(
                        icon: Icons.error_outline_rounded,
                        color: theme.colorScheme.error,
                        text: error is ApiException
                            ? error.message
                            : 'Terjadi kesalahan. Coba lagi.',
                      ),
                      const SizedBox(height: 16),
                      Pressable(
                        child: FilledButton(
                          onPressed: () =>
                              ref.read(serverStatusProvider.notifier).retry(),
                          child: const Text('Coba lagi'),
                        ),
                      ),
                    ],
                  ),
                  data: (_) => _StatusLine(
                    icon: Icons.check_circle_outline_rounded,
                    color: theme.colorScheme.primary,
                    text: 'Server ARTA tersambung.',
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Entrance(
          order: 2,
          child: Pressable(
            child: GlassCard(
              onTap: () => showGlassSheet(context, (_) => const _About()),
              child: _StatusLine(
                icon: Icons.auto_awesome_rounded,
                color: theme.colorScheme.tertiary,
                text: 'Tentang & kredit',
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Moves to Pengaturan in F1.3.
        Entrance(
          order: 3,
          child: Pressable(
            child: GlassCard(
              onTap: ref.read(sessionProvider.notifier).logout,
              child: _StatusLine(
                icon: Icons.logout_rounded,
                color: theme.colorScheme.secondary,
                text: user == null ? 'Keluar' : 'Keluar dari ${user.email}',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _About extends StatelessWidget {
  const _About();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Entrance(
          order: 1,
          child: Text(
            'ARTA',
            style: theme.textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -1.5,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Entrance(
          order: 2,
          child: Text(
            'Huruf Figtree karya Erik Kennedy dan para pembuat Figtree, '
            'lisensi SIL Open Font License 1.1.\n'
            'github.com/erikdkennedy/figtree',
          ),
        ),
        const SizedBox(height: 24),
        Entrance(
          order: 3,
          child: Pressable(
            child: FilledButton(
              onPressed: () =>
                  showLicensePage(context: context, applicationName: 'ARTA'),
              child: const Text('Lihat semua lisensi'),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: color),
        ),
      ),
      const SizedBox(width: 16),
      Expanded(child: Text(text)),
    ],
  );
}
