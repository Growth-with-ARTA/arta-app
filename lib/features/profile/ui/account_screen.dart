import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config.dart';
import '../../../core/format.dart';
import '../../../core/row_type.dart';
import '../../../core/session/auth_repository.dart';
import '../../../core/session/session_view_model.dart';
import '../../../core/sync/sync_view_model.dart';
import '../../../shared/credits.dart';
import '../../../shared/display.dart';
import '../../../shared/mark.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../admin/state/registrations_view_model.dart';
import '../../plan/state/reminders.dart';
import '../../plan/ui/reminder_switch.dart';
import '../../readiness/ui/readiness_screen.dart';
import '../state/me_view_model.dart';
import '../state/update_download.dart';
import 'my_data_sheets.dart';
import 'profile_sheet.dart';
import 'situation_fields.dart';
import 'support_sheet.dart';
import 'update_sheet.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final me = ref.watch(meProvider);
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final name = me?.displayName ?? user?.displayName ?? '';
    final email = me?.email ?? user?.email;
    final about = [
      if (me?.age case final age?) '$age tahun',
      if (me?.birthPlace case final place?) 'lahir di $place',
    ].join(', ');
    return ArtaPage(
      title: 'Akun',
      backTo: MediaQuery.sizeOf(context).width < wideWidth ? '/' : null,
      status: const SyncStatus(),
      children: [
        PanelColumns(
          two: const [0, 0, 1],
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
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
                            if (about.isNotEmpty)
                              Text(
                                about,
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
                          onTap: () => showArtaSheet<void>(
                            context,
                            (_) => ProfileSheet(me),
                          ),
                        ),
                      if (me != null)
                        PanelRow(
                          leading: const IconTile(Icons.work_rounded),
                          title: 'Keluarga dan pekerjaan',
                          subtitle: 'Termasuk penghasilan ke depan',
                          onTap: () => showArtaSheet<void>(
                            context,
                            (_) => SituationSheet(me),
                          ),
                        ),
                      const ReadinessEntry(),
                      PanelRow(
                        leading: const IconTile(Icons.category_rounded),
                        title: 'Kategori',
                        onTap: () => context.go('/akun/kategori'),
                      ),
                    ],
                  ),
                ),
                if (ref.watch(remindersProvider) != null)
                  const ReminderSwitch(
                    FactName.dailyReminder,
                    title: 'Ingatkan mencatat setiap malam',
                    explanation:
                        'Notifikasi pukul 20.15 di HP ini, untuk transaksi '
                        'yang belum dicatat.',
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
              ],
            ),
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  PanelRow(
                    leading: const IconTile(Icons.devices_rounded),
                    title: 'Perangkat',
                    subtitle: 'Tempat akun ini sedang masuk',
                    onTap: () => context.go('/akun/perangkat'),
                  ),
                  PanelRow(
                    leading: const IconTile(Icons.download_rounded),
                    title: 'Unduh data',
                    onTap: () => showArtaSheet<void>(
                      context,
                      (_) => const ExportSheet(),
                    ),
                  ),
                  if (me != null)
                    PanelRow(
                      leading: const IconTile(Icons.auto_awesome_rounded),
                      title: 'Privasi dan AI',
                      subtitle: me.aiEnabled
                          ? 'AI disetujui'
                          : 'AI belum disetujui',
                      onTap: () => context.go('/akun/ai'),
                    ),
                  PanelRow(
                    leading: const IconTile(Icons.shield_rounded),
                    title: 'Kebijakan privasi',
                    onTap: () => context.push('/privasi'),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: [
                Panel(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      PanelRow(
                        leading: const IconTile(Icons.menu_book_rounded),
                        title: 'Cara memakai ARTA',
                        onTap: () => context.go('/kenalan'),
                      ),
                      PanelRow(
                        leading: const IconTile(Icons.system_update_rounded),
                        title: 'Cek pembaruan',
                        subtitle: switch (ref.watch(updateDownloadProvider)) {
                          UpdateDownload(
                            stage: DownloadStage.running,
                            :final percent,
                          ) =>
                            'Mengunduh $percent%',
                          UpdateDownload(
                            stage: DownloadStage.paused,
                            :final percent,
                          ) =>
                            'Unduhan dijeda di $percent%',
                          UpdateDownload(stage: DownloadStage.ready) =>
                            'Pembaruan siap dipasang',
                          _ => 'Versi ${AppConfig.version}',
                        },
                        onTap: () => showArtaSheet<void>(
                          context,
                          (_) => const UpdateSheet(),
                        ),
                      ),
                      PanelRow(
                        leading: const IconTile(Icons.local_cafe_rounded),
                        title: 'Traktir kopi',
                        subtitle: 'Dukung pembuat ARTA lewat Saweria',
                        onTap: () => openSupport(context),
                      ),
                      PanelRow(
                        leading: const IconTile(Icons.info_rounded),
                        title: 'Tentang dan kredit',
                        onTap: () =>
                            showArtaSheet<void>(context, (_) => const _About()),
                      ),
                    ],
                  ),
                ),
                Panel(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      PanelRow(
                        leading: const IconTile(Icons.logout_rounded),
                        title: 'Keluar',
                        subtitle: 'Hanya dari perangkat ini',
                        opensPage: false,
                        onTap: () => showArtaSheet<void>(
                          context,
                          (_) => const _SignOut(),
                        ),
                      ),
                      // The server keeps the account that approves the others.
                      if (me != null && !me.isAdmin)
                        PanelRow(
                          leading: IconTile(
                            Icons.delete_forever_rounded,
                            color: artaColors.error,
                          ),
                          title: 'Hapus akun',
                          subtitle: 'Beserta seluruh datanya',
                          opensPage: false,
                          onTap: () => showArtaSheet<void>(
                            context,
                            (_) => const DeleteAccountSheet(),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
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
            fontWeight: FontWeight.w600,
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
          textAlign: prose(context),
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
          'ARTA membaca catatan Anda untuk membantu Anda melihat polanya. ARTA '
          'bukan nasihat keuangan atau investasi.\n\n'
          '$ladderCredit\n\n'
          'Huruf Figtree karya Erik Kennedy dan para pembuat Figtree, '
          'lisensi SIL Open Font License 1.1.\n'
          'github.com/erikdkennedy/figtree',
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
          textAlign: prose(context),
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
