import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';
import '../../market/data/price_history.dart';
import '../../overview/data/overview.dart';

/// What a few things cost in rupiah; each opens its chart. Only to know:
/// nothing is worked out with it.
class MarketPanel extends StatelessWidget {
  const MarketPanel(this.prices, {super.key});

  final MarketPrices prices;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    return Panel(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Wrap(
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
          ),
          for (final asset in PriceAsset.values)
            _Price(asset, switch (asset) {
              PriceAsset.usd => prices.usd,
              PriceAsset.gold => prices.goldGram,
              PriceAsset.btc => prices.btc,
            }),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Text(
              'Ketuk untuk melihat grafiknya. Emas memakai harga dunia, bukan '
              'harga toko.',
              style: quiet,
            ),
          ),
        ],
      ),
    );
  }
}

class _Price extends StatelessWidget {
  const _Price(this.asset, this.price);

  final PriceAsset asset;
  final int price;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: () => context.go('/harga/${asset.slug}'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 14, 0),
          child: Row(
            spacing: 6,
            children: [
              Expanded(child: FactRow(asset.unit, formatRupiah(price))),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: artaColors.outline,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
