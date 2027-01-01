import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/chat_repository.dart';
import '../data/memory.dart';

final memoriesProvider =
    AsyncNotifierProvider.autoDispose<MemoriesViewModel, List<Memory>>(
      MemoriesViewModel.new,
    );

/// What Tanya ARTA remembers. Like the conversations it lives on the server
/// only. Each change throws an ApiException when it did not get there.
class MemoriesViewModel extends AsyncNotifier<List<Memory>> {
  @override
  Future<List<Memory>> build() => ref.watch(chatRepositoryProvider).memories();

  /// The [id] of a proposal keeps it from being stored twice.
  Future<void> add(String id, String content) =>
      _then(ref.read(chatRepositoryProvider).remember(id, content));

  Future<void> change(String id, String content) =>
      _then(ref.read(chatRepositoryProvider).changeMemory(id, content));

  Future<void> remove(String id) =>
      _then(ref.read(chatRepositoryProvider).forget(id));

  Future<void> _then(Future<void> change) async {
    final link = ref.keepAlive();
    try {
      await change;
      if (!ref.mounted) return;
      ref.invalidateSelf();
      // It did get there, also when reading the list again does not work.
      await future.then<void>((_) {}, onError: (_) {});
    } finally {
      link.close();
    }
  }
}
