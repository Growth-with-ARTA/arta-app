import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/server_repository.dart';

final serverStatusProvider =
    AsyncNotifierProvider.autoDispose<ServerStatusViewModel, void>(
      ServerStatusViewModel.new,
    );

class ServerStatusViewModel extends AsyncNotifier<void> {
  @override
  Future<void> build() => ref.watch(serverRepositoryProvider).checkReady();

  void retry() => ref.invalidateSelf();
}
