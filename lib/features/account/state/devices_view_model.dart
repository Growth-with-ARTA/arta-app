import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/account_repository.dart';

/// Where this account is signed in. Asks the server every time it is opened.
final devicesProvider =
    AsyncNotifierProvider.autoDispose<DevicesViewModel, List<Device>>(
      DevicesViewModel.new,
    );

class DevicesViewModel extends AsyncNotifier<List<Device>> {
  @override
  Future<List<Device>> build() =>
      ref.watch(accountRepositoryProvider).devices();

  Future<void> signOut(Device device) async {
    await ref.read(accountRepositoryProvider).signOutDevice(device.id);
    if (!ref.mounted) return;
    state = AsyncData([
      for (final other in state.value ?? const <Device>[])
        if (other.id != device.id) other,
    ]);
  }
}
