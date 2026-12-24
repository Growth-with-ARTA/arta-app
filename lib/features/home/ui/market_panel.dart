import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../overview/data/overview.dart';

/// What a few things cost in rupiah. Only to know: nothing is worked out with
/// it.
class MarketPanel extends StatelessWidget {
  const MarketPanel(this.prices, {super.key});

  final MarketPrices prices;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Semantics(
                header: true,
                child: Text('Harga pasar', style: text.titleMedium),
              ),
              Text('per ${formatDate(prices.date)}', style: quiet),
            ],
          ),
          const SizedBox(height: 10),
          FactRow('1 dolar AS', formatRupiah(prices.usd)),
          FactRow('1 gram emas', formatRupiah(prices.goldGram)),
          FactRow('1 bitcoin', formatRupiah(prices.btc)),
          const SizedBox(height: 4),
          Text('Emas memakai harga dunia, bukan harga toko.', style: quiet),
        ],
      ),
    );
  }
}
