import 'package:flutter/material.dart';

import '../core/format.dart';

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
