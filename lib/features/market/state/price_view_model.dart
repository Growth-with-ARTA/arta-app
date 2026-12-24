import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/session/session_view_model.dart';
import '../data/price_history.dart';

/// The range on screen.
final priceRangeProvider =
    NotifierProvider.autoDispose<PriceRangeViewModel, PriceRange>(
      PriceRangeViewModel.new,
    );

class PriceRangeViewModel extends Notifier<PriceRange> {
  @override
  PriceRange build() => PriceRange.month;

  void select(PriceRange range) => state = range;
}

/// The history of one price over the chosen range. While another range loads it
/// still holds the last one. It is not kept on the device.
final priceHistoryProvider = FutureProvider.autoDispose
    .family<PriceHistory, PriceAsset>((ref, asset) {
      final range = ref.watch(priceRangeProvider);
      final dio = ref.watch(authorizedDioProvider);
      return guarded(() async {
        final response = await dio.get<Map<String, dynamic>>(
          '/market/history',
          queryParameters: {'asset': asset.name, 'range': range.code},
        );
        return PriceHistory.fromJson(response.data!);
      });
    });
