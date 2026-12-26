import 'dart:async';
import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format.dart';
import '../../../shared/amount_text.dart';
import '../../../shared/display.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../../profile/state/me_view_model.dart';
import '../state/compounding_view_model.dart';

/// The way in, on Wawasan.
class CompoundingEntry extends StatelessWidget {
  const CompoundingEntry({super.key});

  @override
  Widget build(BuildContext context) => PanelRow(
    leading: const IconTile(Icons.show_chart_rounded),
    title: 'Simulator compounding',
    subtitle: 'Setoran rutin yang tumbuh bertahun-tahun',
    onTap: () => context.go('/wawasan/simulator'),
  );
}

/// What regular deposits could grow to, worked out by the server.
class CompoundingScreen extends ConsumerStatefulWidget {
  const CompoundingScreen({super.key});

  @override
  ConsumerState<CompoundingScreen> createState() => _CompoundingScreenState();
}

class _CompoundingScreenState extends ConsumerState<CompoundingScreen> {
  // Kept here, because the list drops a form that is scrolled away.
  final _form = GlobalKey<FormState>();
  final _result = GlobalKey();
  final _initial = TextEditingController();
  final _monthly = TextEditingController();
  final _return = TextEditingController();
  final _years = TextEditingController();
  final _inflation = TextEditingController();
  bool _filled = false;
  bool _busy = false;
  ApiException? _error;

  @override
  void dispose() {
    for (final field in [_initial, _monthly, _return, _years, _inflation]) {
      field.dispose();
    }
    super.dispose();
  }

  void _fill(Scenario scenario) {
    if (_filled) return;
    _filled = true;
    _initial.text = MoneyField.textOf(scenario.initial);
    _monthly.text = MoneyField.textOf(scenario.monthly);
    _return.text = formatDecimal(scenario.returnPercent);
    _years.text = '${scenario.years}';
    _inflation.text = scenario.inflationPercent == 0
        ? ''
        : formatDecimal(scenario.inflationPercent);
  }

  Future<void> _simulate() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(simulationProvider.notifier)
          .simulate(
            Scenario(
              initial: MoneyField.amountOf(_initial),
              monthly: MoneyField.amountOf(_monthly),
              returnPercent: _decimal(_return.text)!,
              years: int.parse(_years.text),
              inflationPercent: _decimal(_inflation.text) ?? 0,
            ),
          );
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final result = _result.currentContext;
        if (result == null || !result.mounted) return;
        unawaited(
          Scrollable.ensureVisible(
            result,
            duration: motion(result, 420),
            curve: Curves.easeOutCubic,
          ),
        );
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final simulation = ref.watch(simulationProvider);
    final shown = simulation.value;
    if (shown != null) _fill(shown.scenario);
    return ArtaPage(
      title: 'Simulator',
      backTo: '/wawasan',
      status: const IconLine(
        Icons.info_outline_rounded,
        'Simulasi, bukan jaminan',
      ),
      children: [
        if (shown != null)
          PanelColumns(
            two: [0, 1, if (shown.rows.last.value > 0) 0],
            children: [
              _fields(context),
              KeyedSubtree(
                key: _result,
                child: shown.rows.last.value == 0
                    ? const EmptyPanel(
                        icon: Icons.show_chart_rounded,
                        text:
                            'Isi setoran awal atau setoran per bulan, lalu hitung '
                            'untuk melihat pertumbuhannya.',
                      )
                    : _Result(shown),
              ),
              if (shown.rows.last.value > 0) _Years(shown),
            ],
          )
        else if (simulation.isLoading)
          const _Skeleton()
        else
          ErrorPanel(
            message: switch (simulation.error) {
              ApiException(:final message) => message,
              _ => 'Terjadi kesalahan. Coba lagi.',
            },
            onRetry: () => ref.invalidate(simulationProvider),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Text(
            'Setoran dihitung masuk di akhir bulan, dengan imbal hasil yang '
            'sama setiap bulan. Hasil nyata bisa berbeda, juga bisa rugi. '
            'Biaya dan pajak belum dihitung. Simulasi ini tidak disimpan. ARTA '
            'bukan nasihat keuangan atau investasi.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: artaColors.onSurfaceVariant),
            textAlign: prose(context),
          ),
        ),
      ],
    );
  }

  Widget _fields(BuildContext context) {
    final error = _error;
    final known = {'return_percent', 'years', 'inflation_percent'};
    final large = MediaQuery.textScalerOf(context).scale(10) > 14;
    final returns = _NumberField(
      controller: _return,
      label: 'Imbal hasil',
      suffix: '%/tahun',
      error: error?.fields['return_percent'],
      validator: (text) =>
          _decimal(text) == null ? 'Tulis angka, misalnya 5,5.' : null,
    );
    final years = _NumberField(
      controller: _years,
      label: 'Durasi',
      suffix: 'tahun',
      whole: true,
      error: error?.fields['years'],
      validator: (text) =>
          int.tryParse(text) == null ? 'Isi 1 sampai 40.' : null,
    );
    return Panel(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Text(
              'Compounding berarti hasil bulan ini ikut menghasilkan di bulan '
              'berikutnya. Imbal hasilnya hanya asumsi, dan semua angka di '
              'bawah bisa Anda ubah.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: artaColors.onSurfaceVariant),
              textAlign: prose(context),
            ),
            MoneyField(controller: _initial, label: 'Setoran awal'),
            MoneyField(controller: _monthly, label: 'Setoran per bulan'),
            if (large) ...[
              returns,
              years,
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Expanded(child: returns),
                  Expanded(child: years),
                ],
              ),
            _NumberField(
              controller: _inflation,
              label: 'Inflasi, opsional',
              suffix: '%/tahun',
              error: error?.fields['inflation_percent'],
              validator: (text) => text.isNotEmpty && _decimal(text) == null
                  ? 'Tulis angka, misalnya 3.'
                  : null,
            ),
            if (error != null && !error.fields.keys.any(known.contains))
              ErrorLine(
                error.fields.isEmpty
                    ? error.message
                    : error.fields.values.join(' '),
              ),
            Pressable(
              child: FilledButton(
                onPressed: _busy ? null : _simulate,
                child: Text(_busy ? 'Menghitung…' : 'Hitung'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "5,5" and "5.5" are both 5.5; null when it is no number.
double? _decimal(String text) => double.tryParse(text.replaceAll(',', '.'));

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.suffix,
    required this.error,
    required this.validator,
    this.whole = false,
  });

  final TextEditingController controller;
  final String label;
  final String suffix;

  /// From the server; [validator] only checks that there is a number.
  final String? error;
  final String? Function(String text) validator;
  final bool whole;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      suffixText: suffix,
      errorText: error,
      errorMaxLines: 8,
    ),
    style: Theme.of(context).textTheme.titleMedium,
    keyboardType: TextInputType.numberWithOptions(decimal: !whole),
    textInputAction: TextInputAction.done,
    inputFormatters: [
      FilteringTextInputFormatter.allow(RegExp(whole ? r'\d' : r'[\d.,]')),
      LengthLimitingTextInputFormatter(whole ? 2 : 5),
    ],
    validator: (text) => validator(text ?? ''),
  );
}

/// The end of the simulation, what it is made of, and how it got there.
class _Result extends ConsumerWidget {
  const _Result(this.simulation);

  final CompoundingResult simulation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    final used = simulation.scenario;
    final last = simulation.rows.last;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Simulasi setelah ${last.year} tahun',
              style: text.titleMedium,
            ),
          ),
          if (ref.watch(meProvider)?.age case final age?)
            Text('Saat Anda berumur ${age + last.year} tahun.', style: quiet),
          // Again, as the header is scrolled away when the result arrives.
          Text(
            'Simulasi, bukan jaminan. Hasil nyata bisa berbeda.',
            style: quiet,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AmountText(
              formatRupiah(last.value),
              style: text.displaySmall,
            ),
          ),
          const SizedBox(height: 4),
          AmountText(
            used.inflationPercent == 0
                ? 'Inflasi belum diperhitungkan.'
                : 'Setara ${formatRupiah(last.realValue)} dengan harga hari '
                      'ini.',
            style: quiet,
          ),
          const SizedBox(height: 10),
          _Part(artaColors.outline, 'Total setoran', last.deposits),
          _Part(artaColors.onSurface, 'Hasil pengembangan', last.gain),
          const SizedBox(height: 16),
          _Chart(simulation.rows),
          const SizedBox(height: 14),
          AmountText(
            'Asumsi: setoran awal ${formatRupiah(used.initial)}, lalu '
            '${formatRupiah(used.monthly)} per bulan, imbal hasil '
            '${formatDecimal(used.returnPercent)}% per tahun, inflasi '
            '${formatDecimal(used.inflationPercent)}% per tahun.',
            style: quiet,
            textAlign: prose(context),
          ),
        ],
      ),
    );
  }
}

/// A part of the result; its square is the legend of the chart.
class _Part extends StatelessWidget {
  const _Part(this.color, this.label, this.amount);

  final Color color;
  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      Expanded(child: FactRow(label, formatRupiah(amount))),
    ],
  );
}

/// The deposits of every year, with the gain on top of them.
class _Chart extends StatelessWidget {
  const _Chart(this.rows);

  final List<Growth> rows;

  static const _height = 220.0;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: artaColors.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final last = rows.last;
    final step = _niceStep(last.value / 5);
    final top = (last.value / step).ceil() * step;
    // The years below the bars need room for their digits.
    final every = rows.length > 10 || scale > 1.4 ? 5 : 1;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: spoken(
        'Grafik nilai per tahun, dari ${formatRupiah(rows.first.value)} di '
        'tahun 1 sampai ${formatRupiah(last.value)} di tahun ${last.year}. '
        'Angkanya ada di daftar per tahun.',
      ),
      child: SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final axis = 48 * scale;
            final slot = (constraints.maxWidth - axis) / rows.length;
            final width = (slot - 2).clamp(1.0, 24.0);
            return TweenAnimationBuilder(
              key: ObjectKey(rows),
              tween: Tween(begin: 0.0, end: 1.0),
              duration: motion(context, 420),
              curve: Curves.easeOutCubic,
              builder: (context, grown, _) => BarChart(
                duration: Duration.zero,
                BarChartData(
                  minY: 0,
                  maxY: top,
                  alignment: BarChartAlignment.spaceAround,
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
                        reservedSize: axis,
                        interval: step,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          meta: meta,
                          child: AmountText(formatCompact(value), style: style),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28 * scale,
                        getTitlesWidget: (year, meta) =>
                            year % every == 0 || rows.length == 1
                            ? SideTitleWidget(
                                meta: meta,
                                child: Text('${year.toInt()}', style: style),
                              )
                            : const SizedBox(),
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    // All of the column, as a bar can be 5 pixels thin.
                    touchExtraThreshold: EdgeInsets.symmetric(
                      horizontal: (slot - width) / 2,
                      vertical: _height,
                    ),
                    touchTooltipData: BarTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      maxContentWidth: 240 * scale,
                      tooltipBorderRadius: BorderRadius.circular(12),
                      getTooltipColor: (_) =>
                          artaColors.surfaceContainerHighest,
                      getTooltipItem: (group, index, _, _) =>
                          _tooltip(context, rows[index]),
                    ),
                  ),
                  barGroups: [
                    for (final row in rows)
                      BarChartGroupData(
                        x: row.year,
                        barRods: [_bar(row, width, top, grown)],
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  static BarChartRodData _bar(
    Growth row,
    double width,
    double top,
    double grown,
  ) {
    // Two pixels of the panel keep the parts apart.
    final gain = min(row.deposits + 2 * top / _height, row.value.toDouble());
    return BarChartRodData(
      toY: row.value * grown,
      width: width,
      color: Colors.transparent,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(min(4, width / 2)),
      ),
      rodStackItems: [
        BarChartRodStackItem(0, row.deposits * grown, artaColors.outline),
        BarChartRodStackItem(
          gain * grown,
          row.value * grown,
          artaColors.onSurface,
        ),
      ],
    );
  }

  static BarTooltipItem _tooltip(BuildContext context, Growth row) {
    final text = Theme.of(context).textTheme;
    return BarTooltipItem(
      '${formatRupiah(row.value)}\n',
      text.titleSmall!.copyWith(color: artaColors.onSurface),
      textAlign: TextAlign.start,
      children: [
        TextSpan(
          text:
              'Tahun ${row.year}\n'
              'Setoran ${formatRupiah(row.deposits)}\n'
              'Hasil ${formatRupiah(row.gain)}',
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

/// The same numbers as the chart, for reading.
class _Years extends StatelessWidget {
  const _Years(this.simulation);

  final CompoundingResult simulation;

  @override
  Widget build(BuildContext context) {
    final inflated = simulation.scenario.inflationPercent > 0;
    final quiet = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: artaColors.onSurfaceVariant);
    return PanelGroup(
      'Simulasi per tahun',
      children: [
        for (final row in simulation.rows)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FactRow('Tahun ${row.year}', formatRupiah(row.value)),
                  AmountText(
                    'Setoran ${formatRupiah(row.deposits)} · hasil '
                    '${formatRupiah(row.gain)}',
                    style: quiet,
                  ),
                  if (inflated)
                    AmountText(
                      'Setara ${formatRupiah(row.realValue)} dengan harga hari '
                      'ini',
                      style: quiet,
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat simulator',
    excludeSemantics: true,
    child: Skeletonizer(
      effect: skeletonEffect(context),
      child: const Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FactRow('Setoran awal', 'Rp10.000.000'),
            FactRow('Setoran per bulan', 'Rp1.000.000'),
            FactRow('Imbal hasil', '5% per tahun'),
            FactRow('Durasi', '10 tahun'),
          ],
        ),
      ),
    ),
  );
}
