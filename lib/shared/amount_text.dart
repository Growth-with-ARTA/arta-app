import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/hidden_amounts.dart';
import 'theme.dart';

/// A text that may hold an amount of the user. A screen reader says that it is
/// hidden, not how many dots there are.
class AmountText extends StatelessWidget {
  const AmountText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
    semanticsLabel: amountsHidden ? spoken(text) : null,
  );
}

/// Hides every amount in ARTA, or shows them again.
class AmountsEye extends ConsumerWidget {
  const AmountsEye({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(hiddenAmountsProvider) ?? false;
    return IconButton(
      tooltip: hidden ? 'Tampilkan nominal' : 'Sembunyikan nominal',
      color: artaColors.onSurfaceVariant,
      iconSize: 20,
      onPressed: ref.read(hiddenAmountsProvider.notifier).toggle,
      icon: Icon(
        hidden ? Icons.visibility_off_rounded : Icons.visibility_rounded,
      ),
    );
  }
}
