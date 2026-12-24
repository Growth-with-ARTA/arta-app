import 'package:flutter/material.dart';

import '../../../shared/inputs.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/theme.dart';

/// A row with a choice that opens in place.
class PickerRow<T> extends StatelessWidget {
  const PickerRow({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    this.other,
    required this.isOpen,
    required this.onToggle,
    required this.onSelect,
  });

  final String label;
  final List<(T, String, IconData)> options;
  final T? selected;

  /// What holds now when it is none of the options.
  final String? other;
  final bool isOpen;
  final ValueChanged<bool> onToggle;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final current = options.where((o) => o.$1 == selected).firstOrNull;
    final open = isOpen || current == null && other == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelRow(
          leading: IconTile(
            current?.$3 ?? Icons.account_balance_wallet_rounded,
          ),
          title: current?.$2 ?? other ?? 'Pilih dompet',
          subtitle: label,
          opensPage: false,
          trailing: Icon(
            open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
            size: 20,
            color: artaColors.outline,
          ),
          onTap: () => onToggle(!open),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: options.isEmpty
                ? Text(
                    'Transfer butuh dua dompet. Tambahkan satu lagi dulu.',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: artaColors.onSurfaceVariant),
                  )
                : Choices(
                    label: label,
                    options: options,
                    selected: selected,
                    onSelect: onSelect,
                  ),
          ),
      ],
    );
  }
}
