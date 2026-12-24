import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/adaptive_shell.dart';
import '../../../app/surfaces.dart';
import '../../../app/theme.dart';
import '../../../core/api/api_exception.dart';
import '../../account/state/me_view_model.dart';
import '../../auth/state/session_view_model.dart';

/// The start of the overview of F2.3. Until there are wallets it shows the
/// account.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final name = me.value?.displayName ?? user?.displayName;
    return ArtaPage(
      eyebrow: DateFormat('EEEE, d MMMM', 'id_ID').format(DateTime.now()),
      title: name == null ? 'Halo' : 'Halo, $name',
      action: IconButton(
        tooltip: 'Akun',
        onPressed: () => context.go('/akun'),
        icon: Avatar(name ?? '', size: 44),
      ),
      onRefresh: () => ref.refresh(meProvider.future),
      children: [
        if (me.error case final error? when !me.isLoading)
          ErrorPanel(
            message: error is ApiException
                ? error.message
                : 'Terjadi kesalahan. Coba lagi.',
            onRetry: () => ref.invalidate(meProvider),
          ),
        _AccountCard(connected: me.hasValue && !me.hasError),
      ],
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.connected});

  final bool connected;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Akun',
            style: text.labelMedium?.copyWith(
              color: artaColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Text('Siap dipakai', style: text.displaySmall),
          const SizedBox(height: 6),
          Text(
            'Dompet dan pencatatan transaksi hadir di versi berikutnya.',
            style: text.bodyMedium?.copyWith(
              color: artaColors.onSurfaceVariant,
            ),
          ),
          if (connected) ...[
            const SizedBox(height: 18),
            InfoChip(
              icon: Icons.cloud_done_rounded,
              label: 'Tersambung',
              color: artaColors.tertiary,
            ),
          ],
        ],
      ),
    );
  }
}
