import 'package:flutter/material.dart';

import '../../../shared/motion.dart';
import '../../../shared/page.dart';
import '../../../shared/theme.dart';

/// Where a question is written. With [onStop] ARTA is answering, and the button
/// stops that instead.
class Composer extends StatefulWidget {
  const Composer({super.key, required this.onAsk, this.onStop});

  final ValueChanged<String> onAsk;
  final VoidCallback? onStop;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  /// The most the server takes.
  static const _longest = 1000;

  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _ask() {
    final question = _text.text.trim();
    if (question.isEmpty || widget.onStop != null) return;
    _text.clear();
    // Makes room for the answer. A wide screen has it, so typing can go on.
    if (!hasTwoPanes(context)) _focus.unfocus();
    widget.onAsk(question);
  }

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Expanded(
        child: TextField(
          controller: _text,
          focusNode: _focus,
          minLines: 1,
          maxLines: 4,
          maxLength: _longest,
          // One line to the keyboard, so Enter sends; it still wraps.
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.send,
          textCapitalization: TextCapitalization.sentences,
          onEditingComplete: _ask,
          decoration: const InputDecoration(
            labelText: 'Tanya, atau catat "kopi 18rb"',
          ),
          buildCounter:
              (
                context, {
                required currentLength,
                required isFocused,
                required maxLength,
              }) => currentLength < _longest - 100
              ? null
              : Text('$currentLength dari $maxLength'),
        ),
      ),
      Pressable(
        child: IconButton.filled(
          tooltip: widget.onStop == null ? 'Kirim' : 'Hentikan jawaban',
          onPressed: widget.onStop ?? _ask,
          style: IconButton.styleFrom(
            fixedSize: const Size.square(52),
            backgroundColor: artaColors.primary,
            foregroundColor: artaColors.onPrimary,
          ),
          icon: Icon(
            widget.onStop == null
                ? Icons.arrow_upward_rounded
                : Icons.stop_rounded,
            size: 22,
          ),
        ),
      ),
    ],
  );
}
