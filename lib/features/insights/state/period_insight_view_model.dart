import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/sync/sync_view_model.dart';
import '../data/period_insight.dart';

/// The kind in the list.
final insightKindProvider = NotifierProvider<InsightKindViewModel, InsightKind>(
  InsightKindViewModel.new,
);

class InsightKindViewModel extends Notifier<InsightKind> {
  @override
  InsightKind build() => InsightKind.month;

  void select(InsightKind kind) => state = kind;
}

/// The ranges of one kind, the newest first.
final periodInsightsProvider = AsyncNotifierProvider.autoDispose
    .family<PeriodInsightsViewModel, List<PeriodInsight>, InsightKind>(
      PeriodInsightsViewModel.new,
    );

class PeriodInsightsViewModel extends AsyncNotifier<List<PeriodInsight>> {
  PeriodInsightsViewModel(this.kind);

  final InsightKind kind;

  @override
  Future<List<PeriodInsight>> build() =>
      ref.watch(insightRepositoryProvider).all(kind);

  void put(InsightRange range, Insight insight) {
    final items = state.value;
    if (items == null) return;
    final written = PeriodInsight(range, insight);
    final known = items.any((item) => item.range.key == range.key);
    state = AsyncData([
      // Days that were just chosen are not in the list yet.
      if (!known) written,
      for (final item in items) item.range.key == range.key ? written : item,
    ]);
  }
}

typedef Writing = ({bool busy, ApiException? error});

/// Whether the insight of a range is being written, by its key.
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
      final range = InsightRange.of(key)!;
      final insight = await repository.create(range);
      // Of the same account still, or this belongs on nobody's screen.
      if (!ref.mounted || repository != ref.read(insightRepositoryProvider)) {
        return;
      }
      state = (busy: false, error: null);
      ref.read(periodInsightsProvider(range.kind).notifier).put(range, insight);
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
