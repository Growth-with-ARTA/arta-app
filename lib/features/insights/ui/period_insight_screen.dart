import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import '../../auth/ui/auth_widgets.dart';
import '../../chat/ui/chat_screen.dart';
import '../../profile/state/me_view_model.dart';
import '../data/period_insight.dart';
import '../state/period_insight_view_model.dart';

const _path = '/wawasan/insight';

/// The way in, on Wawasan.
class PeriodInsightEntry extends StatelessWidget {
  const PeriodInsightEntry({super.key});

  @override
  Widget build(BuildContext context) => PanelRow(
    leading: const IconTile(Icons.auto_awesome_rounded),
    title: 'Insight',
    subtitle: 'Penjelasan AI tiap minggu, bulan, dan tahun, atau tanggal pilihan Anda',
    onTap: () => context.go(_path),
  );
}

/// Keeps the list in view beside the insight on a wide screen.
class PeriodInsightsLayout extends StatelessWidget {
  const PeriodInsightsLayout({
    super.key,
    required this.selected,
    required this.child,
  });

  /// The key of the open range.
  final String? selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => TwoPanes(
    listWidth: 420,
    list: _InsightList(selected: selected),
    child: child,
  );
}

/// /wawasan/insight: the list, or on a wide screen the newest one beside it.
class PeriodInsightsScreen extends ConsumerWidget {
  const PeriodInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!hasTwoPanes(context)) return const _InsightList();
    final newest = ref
        .watch(periodInsightsProvider(ref.watch(insightKindProvider)))
        .value
        ?.firstOrNull;
    return newest == null
        ? const ArtaPage(
            title: 'Pilih insight',
            children: [
              EmptyPanel(
                icon: Icons.auto_awesome_rounded,
                text: 'Insight yang Anda buka tampil di sini.',
              ),
            ],
          )
        : PeriodInsightScreen(newest.range.key);
  }
}

class _InsightList extends ConsumerStatefulWidget {
  const _InsightList({this.selected});

  final String? selected;

  @override
  ConsumerState<_InsightList> createState() => _InsightListState();
}

class _InsightListState extends ConsumerState<_InsightList> {
  bool _showMissed = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final agreed = ref.watch(meProvider.select((me) => me?.aiEnabled ?? false));
    // The open one decides, also when its address was opened directly.
    final chosen = ref.watch(insightKindProvider);
    final kind = InsightRange.of(selected ?? '')?.kind ?? chosen;
    final ranges = ref.watch(periodInsightsProvider(kind));
    final custom = kind == InsightKind.custom;
    final items = ranges.value;
    // What went by without an insight only matters to who asks for it.
    final missed = [
      if (!custom)
        for (final item in items?.skip(1) ?? const <PeriodInsight>[])
          if (item.insight == null) item,
    ];
    final open =
        selected ??
        (hasTwoPanes(context) ? items?.firstOrNull?.range.key : null);
    return ArtaPage(
      title: 'Insight',
      backTo: '/wawasan',
      note: aiCaveat,
      onRefresh: () => ref.refresh(periodInsightsProvider(kind).future),
      children: [
        Panel(
          padding: const EdgeInsets.all(12),
          child: Segments<InsightKind>(
            label: 'Jenis insight',
            options: [
              for (final kind in InsightKind.values) (kind, kind.label, null),
            ],
            selected: kind,
            onSelect: (kind) {
              ref.read(insightKindProvider.notifier).select(kind);
              // What is open beside the list is of another kind.
              if (selected != null) context.go(_path);
            },
          ),
        ),
        if (!agreed) const _NeedsConsent(),
        if (custom && agreed)
          Pressable(
            child: FilledButton(
              onPressed: () => showArtaSheet<void>(
                context,
                (_) => _ChooseRange(router: GoRouter.of(context)),
              ),
              child: const Text('Pilih rentang tanggal'),
            ),
          ),
        if (items == null)
          _Waiting(ranges)
        else if (items.isNotEmpty)
          PanelGroup(
            custom ? 'Rentang pilihan Anda' : 'Yang sudah berakhir',
            children: [
              for (final item in items)
                if (!missed.contains(item))
                  _PeriodRow(item, selected: item.range.key == open),
            ],
          )
        else if (!custom)
          EmptyPanel(
            icon: Icons.auto_awesome_rounded,
            text:
                'Belum ada ${kind.label.toLowerCase()} yang berakhir dengan '
                'catatan.',
          )
        else if (agreed)
          const EmptyPanel(
            icon: Icons.date_range_rounded,
            text:
                'Belum ada. Pilih tanggal awal dan akhir, misalnya selama '
                'liburan atau sejak gajian.',
          ),
        if (missed.isNotEmpty)
          Panel(
            padding: EdgeInsets.zero,
            child: AnimatedSize(
              duration: motion(context, 280),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                children: [
                  PanelRow(
                    leading: const IconTile(Icons.history_rounded),
                    title: 'Yang terlewat',
                    subtitle: _showMissed
                        ? 'Ketuk untuk menutup'
                        : 'Dibuat hanya kalau Anda minta',
                    opensPage: false,
                    onTap: () => setState(() => _showMissed = !_showMissed),
                  ),
                  if (_showMissed)
                    for (final item in missed)
                      _PeriodRow(item, selected: item.range.key == open),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Text(
            custom
                ? 'Paling lama 366 hari. Insight yang Anda minta sendiri '
                      'dibatasi 3 per hari.'
                : 'ARTA menulis insight begitu '
                      '${kind.label.toLowerCase()} berakhir, bila AI '
                      'disetujui dan ada catatannya. Yang sudah lama lewat '
                      'tidak dibuat, kecuali Anda minta.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: artaColors.onSurfaceVariant),
            textAlign: prose(context),
          ),
        ),
      ],
    );
  }
}

/// Two days, and then the page where the insight is asked for.
class _ChooseRange extends StatefulWidget {
  const _ChooseRange({required this.router});

  /// Of the page: a sheet lies above it.
  final GoRouter router;

  @override
  State<_ChooseRange> createState() => _ChooseRangeState();
}

class _ChooseRangeState extends State<_ChooseRange> {
  DateTime? _start;
  DateTime? _end;
  String? _error;

  void _open() {
    final (start, end) = (_start, _end);
    if (start == null || end == null) {
      setState(() => _error = 'Pilih tanggal awal dan akhir.');
    } else if (end.isBefore(start)) {
      setState(() => _error = 'Tanggal akhir tidak boleh sebelum awal.');
    } else {
      Navigator.of(context).pop();
      widget.router.go(
        '$_path/${InsightRange(InsightKind.custom, start, end).key}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Pilih rentang tanggal',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        for (final (label, day, set) in [
          ('Dari', _start, (DateTime? day) => _start = day),
          ('Sampai', _end, (DateTime? day) => _end = day),
        ])
          DayRow(
            day,
            label: label,
            empty: 'Pilih tanggal',
            first: DateTime(2000),
            last: today,
            onChanged: (day) => setState(() {
              set(day);
              _error = null;
            }),
          ),
        if (_error case final error?) ErrorLine(error),
        Pressable(
          child: FilledButton(onPressed: _open, child: const Text('Lanjut')),
        ),
      ],
    );
  }
}

class _PeriodRow extends StatelessWidget {
  const _PeriodRow(this.item, {required this.selected});

  final PeriodInsight item;
  final bool selected;

  @override
  Widget build(BuildContext context) => PanelRow(
    leading: IconTile(
      Icons.auto_awesome_rounded,
      color: item.insight == null ? artaColors.onSurfaceVariant : null,
    ),
    title: item.range.label,
    subtitle: switch (item.insight) {
      null => 'Belum ada insight',
      Insight(outdated: true) => 'Catatannya berubah sejak insight dibuat',
      Insight(:final findings) => maskText(findings.first.text),
    },
    selected: selected,
    onTap: () => context.go('$_path/${item.range.key}'),
  );
}

/// What AI wrote about one range, or the button to have it written.
class PeriodInsightScreen extends ConsumerWidget {
  const PeriodInsightScreen(this.range, {super.key});

  /// The [InsightRange.key].
  final String range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agreed = ref.watch(meProvider.select((me) => me?.aiEnabled ?? false));
    final range = InsightRange.of(this.range);
    if (range == null) {
      return ArtaPage(
        title: 'Insight',
        backTo: hasTwoPanes(context) ? null : _path,
        children: const [_Nothing()],
      );
    }
    final ranges = ref.watch(periodInsightsProvider(range.kind));
    final item = ranges.value
        ?.where((p) => p.range.key == range.key)
        .firstOrNull;
    final insight = item?.insight;
    return ArtaPage(
      title: range.label,
      // A wide screen has the list, with its own button.
      backTo: hasTwoPanes(context) ? null : _path,
      note: hasTwoPanes(context) ? null : aiCaveat,
      onRefresh: () => ref.refresh(periodInsightsProvider(range.kind).future),
      children: [
        if (ranges.value == null)
          _Waiting(ranges)
        else if (item == null && range.kind != InsightKind.custom)
          const _Nothing()
        else ...[
          if (insight == null || insight.outdated)
            agreed
                ? _Write(range.key, again: insight != null)
                : const _NeedsConsent(),
          if (insight != null) ..._parts(context, insight),
        ],
      ],
    );
  }

  List<Widget> _parts(BuildContext context, Insight insight) {
    final text = Theme.of(context).textTheme;
    final quiet = text.bodySmall?.copyWith(color: artaColors.onSurfaceVariant);
    return [
      PanelColumns(
        two: const [0, 1, 1, 1],
        children: [
          _Part('Temuan', [
            for (final finding in insight.findings)
              AmountText(maskText(finding.text), style: text.bodyLarge),
          ]),
          _Part('Penafsiran', [
            AmountText(
              maskText(insight.interpretation),
              textAlign: prose(context),
            ),
          ]),
          _Part('Saran', [
            for (final line in insight.suggestions) AmountText(maskText(line)),
          ]),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Fold(
              'Data dan batasan',
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      for (final finding in insight.findings)
                        AmountText(
                          maskText('${finding.name}, ${finding.figure}'),
                          style: quiet,
                        ),
                      for (final line in insight.limits)
                        AmountText(maskText(line), style: quiet),
                      Text(
                        'Ditulis AI pada ${formatDate(insight.createdAt)}, '
                        '${formatTime(insight.createdAt)}. Angka di temuan '
                        'sudah dicocokkan dengan data ARTA.',
                        style: quiet,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ];
  }
}

class _Part extends StatelessWidget {
  const _Part(this.label, this.children);

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [GroupLabel(label), ...children],
    ),
  );
}

class _Write extends ConsumerWidget {
  const _Write(this.range, {required this.again});

  final String range;
  final bool again;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:busy, :error) = ref.watch(insightWriterProvider(range));
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text(
            busy
                ? 'AI sedang menulis, paling lama satu setengah menit. Anda '
                      'boleh membuka layar lain.'
                : again
                ? 'Catatan yang dipakai insight ini sudah berubah, jadi '
                      'isinya mungkin tidak cocok lagi.'
                : 'Belum ada insight untuk tanggal ini. ARTA mengirim angka '
                      'dan nama kategorinya ke AI, tanpa catatan dan '
                      'nama merchant.',
            style: TextStyle(color: artaColors.onSurfaceVariant),
            textAlign: prose(context),
          ),
          if (error != null)
            ErrorLine(error.fields.values.firstOrNull ?? error.message),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              // As wide as on a phone, also in a wide pane.
              constraints: const BoxConstraints.tightFor(width: 400),
              child: AuthSubmit(
                label: again ? 'Buat ulang insight' : 'Buat insight',
                busy: busy,
                onPressed: () => unawaited(
                  ref.read(insightWriterProvider(range).notifier).write(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NeedsConsent extends StatelessWidget {
  const _NeedsConsent();

  @override
  Widget build(BuildContext context) => EmptyPanel(
    icon: Icons.lock_rounded,
    text:
        'Insight ditulis AI, jadi ARTA butuh persetujuan Anda dulu. Insight '
        'yang sudah ada tetap bisa dibaca.',
    action: FilledButton(
      onPressed: () => context.go('/akun/ai'),
      child: const Text('Lihat persetujuan AI'),
    ),
  );
}

class _Nothing extends StatelessWidget {
  const _Nothing();

  @override
  Widget build(BuildContext context) => const EmptyPanel(
    icon: Icons.auto_awesome_rounded,
    text: 'Tidak ada catatan yang bisa dijelaskan di tanggal ini.',
  );
}

/// Loading, or why there is nothing.
class _Waiting extends ConsumerWidget {
  const _Waiting(this.ranges);

  final AsyncValue<List<PeriodInsight>> ranges;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ranges.isLoading
      ? const ListSkeleton()
      : ErrorPanel(
          message: switch (ranges.error) {
            ApiException(:final message) => message,
            _ => 'Terjadi kesalahan. Coba lagi.',
          },
          onRetry: () => ref.invalidate(periodInsightsProvider),
        );
}
