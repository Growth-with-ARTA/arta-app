import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/adaptive_shell.dart';
import '../../../app/mark.dart';
import '../../../app/motion.dart';
import '../../../app/surfaces.dart';
import '../../../app/sync_widgets.dart';
import '../../../app/theme.dart';
import '../../../core/format.dart';
import '../../../core/sync/sync_view_model.dart';
import '../state/me_view_model.dart';
import '../../admin/state/registrations_view_model.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/state/session_view_model.dart';
import 'profile_sheet.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final me = ref.watch(meProvider);
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final name = me?.displayName ?? user?.displayName ?? '';
    final email = me?.email ?? user?.email;
    return ArtaPage(
      title: 'Akun',
      backTo: MediaQuery.sizeOf(context).width < wideWidth ? '/' : null,
      status: const SyncStatus(),
      children: [
        Panel(
          child: Row(
            spacing: 16,
            children: [
              Avatar(name, size: 56),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      name.isEmpty ? 'Akun Anda' : name,
                      style: text.headlineSmall,
                    ),
                    Text(
                      email ?? 'Belum tersambung ke server',
                      style: text.bodySmall?.copyWith(
                        color: artaColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              if (me != null)
                PanelRow(
                  leading: const IconTile(Icons.event_repeat_rounded),
                  title: 'Profil dan periode',
                  subtitle:
                      'Periode ini ${formatRange(me.periodStart, me.periodEnd)}',
                  onTap: () =>
                      showArtaSheet<void>(context, (_) => ProfileSheet(me)),
                ),
              PanelRow(
                leading: const IconTile(Icons.category_rounded),
                title: 'Kategori',
                onTap: () => context.go('/akun/kategori'),
              ),
            ],
          ),
        ),
        if (me?.isAdmin ?? false)
          Panel(
            padding: EdgeInsets.zero,
            child: PanelRow(
              leading: const IconTile(Icons.how_to_reg_rounded),
              title: 'Setujui pengguna baru',
              trailing: const _QueueBadge(),
              onTap: () => context.go('/akun/pengguna-baru'),
            ),
          ),
        Panel(
          padding: EdgeInsets.zero,
          child: PanelRow(
            leading: const IconTile(Icons.info_rounded),
            title: 'Tentang & kredit',
            onTap: () => showArtaSheet<void>(context, (_) => const _About()),
          ),
        ),
        Panel(
          padding: EdgeInsets.zero,
          child: PanelRow(
            leading: const IconTile(Icons.logout_rounded),
            title: 'Keluar',
            subtitle: 'Hanya dari perangkat ini',
            opensPage: false,
            onTap: () => showArtaSheet<void>(context, (_) => const _SignOut()),
          ),
        ),
      ],
    );
  }
}

/// How many people are waiting; nothing while that is zero or unknown.
class _QueueBadge extends ConsumerWidget {
  const _QueueBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref
        .watch(registrationsProvider)
        .value?[AccountStatus.pending]
        ?.length;
    if (waiting == null || waiting == 0) return const SizedBox.shrink();
    return Semantics(
      label: '$waiting menunggu',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: ShapeDecoration(
          color: artaColors.secondary,
          shape: const StadiumBorder(),
        ),
        child: Text(
          '$waiting',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: artaColors.onSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Signing out empties this device, so it says what would be lost.
class _SignOut extends ConsumerWidget {
  const _SignOut();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final unsent = ref.watch(unsentProvider).value ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Text('Keluar dari ARTA?', style: text.displaySmall),
        Text(
          unsent == 0
              ? 'Data di perangkat ini dihapus. Semuanya tetap ada di akun '
                    'Anda dan muncul lagi saat masuk.'
              : '$unsent perubahan belum sampai ke server dan akan hilang bila '
                    'Anda keluar sekarang.',
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Pressable(
          child: FilledButton(
            style: unsent == 0 ? null : dangerButton,
            onPressed: () {
              Navigator.of(context).pop();
              unawaited(ref.read(syncProvider.notifier).signOut());
            },
            child: Text(unsent == 0 ? 'Ya, keluar' : 'Keluar dan buang'),
          ),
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

class _About extends StatelessWidget {
  const _About();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        const Align(alignment: Alignment.centerLeft, child: ArtaMark(size: 56)),
        Text('ARTA', style: text.displaySmall),
        Text(
          'Huruf Figtree karya Erik Kennedy dan para pembuat Figtree, '
          'lisensi SIL Open Font License 1.1.\n'
          'github.com/erikdkennedy/figtree',
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Pressable(
          child: FilledButton(
            style: quietButton,
            onPressed: () =>
                showLicensePage(context: context, applicationName: 'ARTA'),
            child: const Text('Lihat semua lisensi'),
          ),
        ),
      ],
    );
  }
}
