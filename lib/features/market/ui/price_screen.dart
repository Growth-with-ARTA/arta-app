import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../data/price_history.dart';
import '../state/price_view_model.dart';

/// How one price of Beranda moved.
class PriceScreen extends ConsumerWidget {
  const PriceScreen(this.asset, {super.key});

  final PriceAsset asset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(priceHistoryProvider(asset));
    final shown = history.value;
    void retry() => ref.invalidate(priceHistoryProvider(asset));
    final message = switch (history.error) {
      ApiException(:final message) => message,
      _ => 'Terjadi kesalahan. Coba lagi.',
    };
    return ArtaPage(
      title: asset.title,
      backTo: '/',
      status: const IconLine(
        Icons.info_outline_rounded,
        'Hanya informasi, bukan saran jual beli',
      ),
      onRefresh: () => ref.refresh(priceHistoryProvider(asset).future),
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              // The ranges stay, so that another one can be tried after a
              // failure.
              Segments<PriceRange>(
                label: 'Rentang grafik',
                options: [
                  for (final range in PriceRange.values)
                    (range, range.label, null),
                ],
                selected: ref.watch(priceRangeProvider),
                onSelect: ref.read(priceRangeProvider.notifier).select,
              ),
              if (history.isLoading && shown != null)
                const LinearProgressIndicator(minHeight: 2),
              if (history.hasError && !history.isLoading && shown != null) ...[
                ErrorLine(message),
                FilledButton(
                  style: quietButton,
                  onPressed: retry,
                  child: const Text('Coba lagi'),
                ),
              ],
              if (shown != null) _History(asset, shown),
            ],
          ),
        ),
        if (shown == null)
          if (history.isLoading)
            const _Skeleton()
          else
            ErrorPanel(message: message, onRetry: retry),
      ],
    );
  }
}

class _History extends StatelessWidget {
  const _History(this.asset, this.history);

  final PriceAsset asset;
  final PriceHistory history;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    final last = history.points.last;
    final (icon, moved) = switch (history.change) {
      > 0 => (Icons.trending_up_rounded, 'Naik'),
      < 0 => (Icons.trending_down_rounded, 'Turun'),
      _ => (Icons.trending_flat_rounded, 'Tidak berubah'),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReadAs(
          [asset.unit, formatRupiah(last.price)],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(asset.unit, style: quiet),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(formatRupiah(last.price), style: text.displaySmall),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Words and an arrow, not a colour: a dearer dollar is not good news
        // for everyone.
        IconLine(
          icon,
          history.change == 0
              ? '$moved dalam ${history.range.span}'
              : '$moved ${formatRupiah(history.change.abs())} atau '
                    '${formatDecimal(history.changePercent.abs())}% dalam '
                    '${history.range.span}',
          color: artaColors.onSurface,
        ),
        const SizedBox(height: 16),
        _Chart(asset, history),
        const SizedBox(height: 8),
        FactRow('Terendah', formatRupiah(history.low)),
        FactRow('Tertinggi', formatRupiah(history.high)),
        const SizedBox(height: 4),
        Text(
          'Data grafik dari Yahoo Finance, per ${_when(last.at, history.range)}. '
          'Bisa sedikit berbeda dari Beranda.'
          '${asset == PriceAsset.gold ? ' Emas memakai harga kontrak '
                    'berjangka dunia, bukan harga toko.' : ''}',
          style: quiet,
          textAlign: prose(context),
        ),
      ],
    );
  }
}

/// The hour only where the chart has hours: a daily price is stamped with when
/// its day began.
String _when(DateTime at, PriceRange range) => switch (range) {
  PriceRange.day || PriceRange.week => '${formatDate(at)}, ${formatTime(at)}',
  _ => formatDate(at),
};

/// The price over time. The moments stand evenly apart, so that closed markets
/// leave no gap.
class _Chart extends StatelessWidget {
  const _Chart(this.asset, this.history);

  final PriceAsset asset;
  final PriceHistory history;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: artaColors.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final points = history.points;
    // A price that did not move still needs a little room.
    final spread = max(history.high - history.low, history.high ~/ 200 + 1);
    final step = _niceStep(spread / 3);
    final bottom = (history.low / step).floor() * step;
    final top = max((history.high / step).ceil() * step, bottom + step);
    final range = history.range;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          'Grafik harga ${asset.unit} selama ${range.span}, dari '
          '${formatRupiah(points.first.price)} ke '
          '${formatRupiah(points.last.price)}.',
      child: SizedBox(
        // Fills a wide screen, next to what stands above and below it.
        height: hasTwoPanes(context)
            ? max(220, MediaQuery.sizeOf(context).height - 500)
            : 220,
        child: LineChart(
          duration: motion(context, 420),
          curve: Curves.easeOutCubic,
          LineChartData(
            minX: 0,
            maxX: points.length - 1,
            minY: bottom,
            maxY: top,
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: step,
              getDrawingHorizontalLine: (_) => FlLine(
                color: Colors.white.withValues(alpha: 0.10),
                strokeWidth: 1,
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 56 * scale,
                  interval: step,
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    child: Text(formatAxis(value, step), style: style),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28 * scale,
                  // Three moments, or two with large text.
                  interval: max(1, (points.length - 1) / (scale > 1.4 ? 1 : 2)),
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                    child: Text(
                      _moment(points[value.round()].at, range),
                      style: style,
                    ),
                  ),
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              touchSpotThreshold: 24,
              touchTooltipData: LineTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                maxContentWidth: 240 * scale,
                tooltipBorderRadius: BorderRadius.circular(12),
                getTooltipColor: (_) => artaColors.surfaceContainerHighest,
                getTooltipItems: (spots) => [
                  for (final spot in spots)
                    _tooltip(context, points[spot.spotIndex], range),
                ],
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (final (index, point) in points.indexed)
                    FlSpot(index.toDouble(), point.price.toDouble()),
                ],
                color: artaColors.onSurface,
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.14),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _moment(DateTime at, PriceRange range) => switch (range) {
    PriceRange.day => formatTime(at),
    PriceRange.week || PriceRange.month => formatDayMonth(at),
    PriceRange.year => formatMonthYear(at),
    PriceRange.fiveYears => '${at.year}',
  };

  static LineTooltipItem _tooltip(
    BuildContext context,
    PricePoint point,
    PriceRange range,
  ) {
    final text = Theme.of(context).textTheme;
    return LineTooltipItem(
      '${formatRupiah(point.price)}\n',
      text.titleSmall!.copyWith(color: artaColors.onSurface),
      children: [
        TextSpan(
          text: _when(point.at, range),
          style: text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant),
        ),
      ],
    );
  }

  /// 1, 2 or 5 with zeros, and not below [least].
  static double _niceStep(double least) {
    final zeros = pow(10, (log(least) / ln10).floor()).toDouble();
    return zeros *
        [1, 2, 5, 10].firstWhere((n) => zeros * n >= least, orElse: () => 10);
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat grafik harga',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: skeletonEffect(context),
      child: const Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FactRow('1 dolar AS', 'Rp10.000.000'),
            SizedBox(height: 200),
            FactRow('Terendah', 'Rp10.000.000'),
            FactRow('Tertinggi', 'Rp10.000.000'),
          ],
        ),
      ),
    ),
  );
}
