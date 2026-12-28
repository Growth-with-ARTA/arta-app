import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../data/profile_repository.dart';
import '../state/devices_view_model.dart';

/// Where this account is signed in, and a way to end each of those sessions.
class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devices = ref.watch(devicesProvider);
    return ArtaPage(
      title: 'Perangkat',
      backTo: '/akun',
      onRefresh: () => ref.refresh(devicesProvider.future),
      children: [
        if (devices.error case final error? when !devices.isLoading)
          ErrorPanel(
            message: error is ApiException
                ? error.message
                : 'Terjadi kesalahan. Coba lagi.',
            onRetry: () => ref.invalidate(devicesProvider),
          )
        else if (devices.value case final items?)
          PanelColumns(
            children: [
              Panel(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [for (final item in items) _DeviceRow(item)],
                ),
              ),
              Panel(
                child: Text(
                  items.length == 1
                      ? 'Anda hanya masuk di perangkat ini.'
                      : 'Ada yang tidak Anda kenali? Keluarkan perangkat itu, lalu '
                            'ganti password dengan keluar dari ARTA dan memilih '
                            'Lupa password di layar masuk.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: artaColors.onSurfaceVariant),
                  textAlign: prose(context),
                ),
              ),
            ],
          )
        else
          const _Loading(),
      ],
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow(this.device);

  final Device device;

  @override
  Widget build(BuildContext context) {
    final day = formatDay(device.lastActiveAt, today: DateTime.now());
    return PanelRow(
      leading: IconTile(
        device.isPhone ? Icons.smartphone_rounded : Icons.computer_rounded,
      ),
      title: device.name,
      subtitle: device.isCurrent
          ? 'Perangkat ini'
          : 'Terakhir aktif $day, ${formatTime(device.lastActiveAt)}',
      // This one is signed out with Keluar, which also empties it.
      onTap: device.isCurrent
          ? null
          : () => showArtaSheet<void>(context, (_) => _SignOutDevice(device)),
    );
  }
}

class _SignOutDevice extends ConsumerStatefulWidget {
  const _SignOutDevice(this.device);

  final Device device;

  @override
  ConsumerState<_SignOutDevice> createState() => _SignOutDeviceState();
}

class _SignOutDeviceState extends ConsumerState<_SignOutDevice> {
  bool _busy = false;
  String? _error;

  Future<void> _signOut() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(devicesProvider.notifier).signOut(widget.device);
      if (mounted) Navigator.of(context).pop();
      showMessage(messenger, '${widget.device.name} sudah dikeluarkan.');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the list alive while the request is on its way.
    ref.listen(devicesProvider, (_, _) {});
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Text('Keluarkan ${widget.device.name}?', style: text.displaySmall),
        Text(
          'Perangkat itu harus masuk lagi, paling lambat 15 menit dari '
          'sekarang. Data yang sudah tersimpan di sana tidak ikut terhapus.',
          style: text.bodyMedium?.copyWith(color: artaColors.onSurfaceVariant),
          textAlign: prose(context),
        ),
        if (_error case final error?)
          Semantics(
            liveRegion: true,
            child: Text(error, style: TextStyle(color: artaColors.error)),
          ),
        const SizedBox(height: 4),
        Pressable(
          child: FilledButton(
            style: dangerButton,
            onPressed: _busy ? null : _signOut,
            child: const Text('Ya, keluarkan'),
          ),
        ),
        Pressable(
          child: FilledButton(
            style: quietButton,
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
        ),
      ],
    );
  }
}

/// The shape of the list while it loads, so nothing jumps afterwards.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat perangkat',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: skeletonEffect(context),
      child: Panel(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            for (var i = 0; i < 2; i++)
              const PanelRow(
                leading: IconTile(Icons.computer_rounded),
                title: 'Chrome di Windows',
                subtitle: 'Terakhir aktif Kemarin, 10.00',
              ),
          ],
        ),
      ),
    ),
  );
}
