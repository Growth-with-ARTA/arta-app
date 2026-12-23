import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../app/adaptive_shell.dart';
import '../../../app/motion.dart';
import '../../../app/surfaces.dart';
import '../../../app/theme.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../auth/data/auth_repository.dart';
import '../data/registration_repository.dart';
import '../state/registrations_view_model.dart';
import 'registration_sheet.dart';

typedef _Tab = ({IconData icon, String label, String empty});

const _tabs = <AccountStatus, _Tab>{
  AccountStatus.pending: (
    icon: Icons.hourglass_top_rounded,
    label: 'Menunggu',
    empty:
        'Tidak ada yang menunggu. Pendaftar baru muncul di sini setelah '
        'emailnya terverifikasi.',
  ),
  AccountStatus.active: (
    icon: Icons.check_circle_rounded,
    label: 'Aktif',
    empty: 'Belum ada akun yang disetujui.',
  ),
  AccountStatus.rejected: (
    icon: Icons.block_rounded,
    label: 'Ditolak',
    empty: 'Tidak ada akun yang ditolak atau dicabut aksesnya.',
  ),
};

class RegistrationsScreen extends ConsumerStatefulWidget {
  const RegistrationsScreen({super.key});

  @override
  ConsumerState<RegistrationsScreen> createState() =>
      _RegistrationsScreenState();
}

class _RegistrationsScreenState extends ConsumerState<RegistrationsScreen> {
  AccountStatus _shown = AccountStatus.pending;

  @override
  Widget build(BuildContext context) {
    final registrations = ref.watch(registrationsProvider);
    return ArtaPage(
      title: 'Pendaftaran',
      backTo: '/pengaturan',
      onRefresh: () => ref.refresh(registrationsProvider.future),
      children: [
        if (registrations.error case final error? when !registrations.isLoading)
          ErrorPanel(
            message: error is ApiException
                ? error.message
                : 'Terjadi kesalahan. Coba lagi.',
            onRetry: () => ref.invalidate(registrationsProvider),
          )
        else ...[
          _Counts(
            counts: registrations.value?.map((k, v) => MapEntry(k, v.length)),
            shown: _shown,
            onShow: (status) => setState(() => _shown = status),
          ),
          switch (registrations.value?[_shown]) {
            null => const _Loading(),
            [] => _Empty(_tabs[_shown]!.empty),
            final items => _People(items),
          },
        ],
      ],
    );
  }
}

/// The three counts double as the filter.
class _Counts extends StatelessWidget {
  const _Counts({
    required this.counts,
    required this.shown,
    required this.onShow,
  });

  final Map<AccountStatus, int>? counts;
  final AccountStatus shown;
  final ValueChanged<AccountStatus> onShow;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      for (final MapEntry(key: status, value: tab) in _tabs.entries)
        _CountTile(
          tab: tab,
          count: counts?[status],
          selected: status == shown,
          onTap: () => onShow(status),
        ),
    ];
    // Large text needs the full width for each label.
    if (MediaQuery.textScalerOf(context).scale(10) > 14) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: tiles,
      );
    }
    return Row(
      spacing: gap,
      children: [for (final tile in tiles) Expanded(child: tile)],
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({
    required this.tab,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final _Tab tab;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = selected ? artaColors.onSurface : artaColors.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: count == null ? tab.label : '${tab.label}, $count akun',
      excludeSemantics: true,
      onTap: onTap,
      child: Panel(
        onTap: onTap,
        radius: 22,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        color: selected ? artaColors.surfaceContainerHighest : null,
        child: Column(
          spacing: 6,
          children: [
            Icon(tab.icon, size: 18, color: quiet),
            if (count case final count?)
              RollingCount(count, style: text.headlineSmall)
            else
              Text('–', style: text.headlineSmall),
            Text(tab.label, style: text.labelMedium?.copyWith(color: quiet)),
          ],
        ),
      ),
    );
  }
}

class _People extends StatelessWidget {
  const _People(this.items);

  final List<Registration> items;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: motion(context, 280),
    curve: Curves.easeOutCubic,
    alignment: Alignment.topCenter,
    child: Panel(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (final item in items)
            PanelRow(
              key: ValueKey(item.id),
              leading: Avatar(item.displayName),
              title: item.displayName,
              subtitle: '${item.email}\nDaftar ${formatDate(item.createdAt)}',
              onTap: () =>
                  showArtaSheet<void>(context, (_) => RegistrationSheet(item)),
            ),
        ],
      ),
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
    child: Column(
      spacing: 14,
      children: [
        const IconTile(Icons.inbox_rounded),
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(color: artaColors.onSurfaceVariant),
        ),
      ],
    ),
  );
}

/// The shape of the list while it loads, so nothing jumps afterwards.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat pendaftar',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: MediaQuery.disableAnimationsOf(context)
          ? SolidColorEffect(color: artaColors.surfaceContainerHigh)
          : ShimmerEffect(
              baseColor: artaColors.surfaceContainerHigh,
              highlightColor: artaColors.surfaceContainerHighest,
            ),
      child: Panel(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            for (var i = 0; i < 3; i++)
              const PanelRow(
                leading: Avatar('A'),
                title: 'Nama pendaftar',
                subtitle: 'alamat@example.com\nDaftar 24 Des 2026',
              ),
          ],
        ),
      ),
    ),
  );
}
