import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/row_actions.dart';
import '../../../shared/surfaces.dart';

/// A sheet that keeps something on this device, says so, and closes.
mixin SavesRows<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;

  Future<void> save(
    Future<void> Function(RowActions) work,
    String done, {
    VoidCallback? onUndo,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await work(ref.read(rowActionsProvider));
    } catch (_) {
      if (mounted) setState(() => busy = false);
      showMessage(messenger, 'Belum tersimpan. Coba lagi.');
      return;
    }
    if (mounted) Navigator.of(context).pop();
    showMessage(messenger, done, onUndo: onUndo);
  }
}
