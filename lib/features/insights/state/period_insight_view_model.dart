import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/sync/sync_view_model.dart';
import '../data/period_insight.dart';

/// The periods that ended, the newest first.
final periodInsightsProvider =
    AsyncNotifierProvider.autoDispose<
      PeriodInsightsViewModel,
      List<PeriodInsight>
    >(PeriodInsightsViewModel.new);

class PeriodInsightsViewModel extends AsyncNotifier<List<PeriodInsight>> {
  @override
  Future<List<PeriodInsight>> build() =>
      ref.watch(insightRepositoryProvider).all();

  void put(String key, Insight insight) {
    final items = state.value;
    if (items == null) return;
    state = AsyncData([
      for (final item in items)
        if (item.key == key)
          PeriodInsight(item.start, item.end, insight)
        else
          item,
    ]);
  }
}

typedef Writing = ({bool busy, ApiException? error});

/// Whether the insight of a period is being written, by its first day.
final insightWriterProvider = NotifierProvider.autoDispose
    .family<InsightWriter, Writing, String>(InsightWriter.new);

class InsightWriter extends Notifier<Writing> {
  InsightWriter(this.key);

  final String key;

  @override
  Writing build() {
    ref.watch(insightRepositoryProvider);
    return (busy: false, error: null);
  }

  Future<void> write() async {
    if (state.busy) return;
    // It goes on when the user looks at another screen meanwhile.
    final link = ref.keepAlive();
    final repository = ref.read(insightRepositoryProvider);
    state = (busy: true, error: null);
    try {
      final insight = await repository.create(key);
      // Of the same account still, or this belongs on nobody's screen.
      if (!ref.mounted || repository != ref.read(insightRepositoryProvider)) {
        return;
      }
      state = (busy: false, error: null);
      ref.read(periodInsightsProvider.notifier).put(key, insight);
    } on ApiException catch (error) {
      if (!ref.mounted || repository != ref.read(insightRepositoryProvider)) {
        return;
      }
      state = (busy: false, error: error);
      // Withdrawn on another device, so this one has to hear of it.
      if (error.code == 'ai_consent_required') {
        unawaited(ref.read(syncProvider.notifier).sync());
      }
    } finally {
      link.close();
    }
  }
}
