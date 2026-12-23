import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/state/session_view_model.dart';
import '../data/account_repository.dart';

/// The signed-in account as the server knows it right now.
final meProvider = FutureProvider.autoDispose<Me>((ref) {
  // Another account must never see what was loaded for the previous one.
  ref.watch(sessionProvider.select((s) => s.status));
  return ref.watch(accountRepositoryProvider).me();
});
