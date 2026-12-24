import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/sync/row_actions.dart';
import '../../../shared/inputs.dart';
import '../../../shared/motion.dart';
import '../../../shared/surfaces.dart';
import '../../../shared/sync_widgets.dart';
import '../../../shared/theme.dart';
import '../data/category.dart';

/// Adds a category, or changes [category].
Future<void> showCategoryForm(BuildContext context, [Category? category]) =>
    showArtaSheet<void>(context, (_) => _CategoryForm(category));

class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm(this.category);

  final Category? category;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  final _form = GlobalKey<FormState>();
  late final Category? _before = widget.category;
  late final _name = TextEditingController(text: _before?.name);
  late CategoryType _type = _before?.type ?? CategoryType.expense;
  late Bucket _bucket = _before?.bucket ?? Bucket.needs;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _do(
    Future<void> Function(RowActions) work,
    String done, {
    VoidCallback? onUndo,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await work(ref.read(rowActionsProvider));
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      showMessage(messenger, 'Belum tersimpan. Coba lagi.');
      return;
    }
    if (mounted) Navigator.of(context).pop();
    showMessage(messenger, done, onUndo: onUndo);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final name = _name.text.trim();
    final fields = <String, Object?>{
      'name': name,
      if (_before == null) 'type': _type.name,
      if (_type == CategoryType.expense) 'bucket': _bucket.name,
    };
    _do(
      (actions) => _before == null
          ? actions.add(RowType.category, fields)
          : actions.change(RowType.category, _before.row, fields),
      '$name tersimpan.',
    );
  }

  void _archive(Category category) {
    final actions = ref.read(rowActionsProvider);
    final archive = !category.archived;
    _do(
      (_) =>
          actions.change(RowType.category, category.row, {'archived': archive}),
      archive
          ? '${category.name} diarsipkan.'
          : '${category.name} dipakai lagi.',
      onUndo: () => actions.changeLatest(RowType.category, category.id, {
        'archived': !archive,
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final before = _before;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          Semantics(
            header: true,
            child: Text(
              before == null ? 'Tambah kategori' : 'Ubah kategori',
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
          if (before != null && before.row.hasProblem)
            ProblemPanel(
              type: RowType.category,
              row: before.row,
              facts: (row) => Category(row).facts,
              onDone: () {
                if (mounted) Navigator.of(context).pop();
              },
            ),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Nama'),
            textCapitalization: TextCapitalization.sentences,
            maxLength: 40,
            buildCounter: (
              _, {
              required currentLength,
              required isFocused,
              required maxLength,
            }) => null,
            onFieldSubmitted: (_) => _save(),
            validator: (value) =>
                value!.trim().isEmpty ? 'Isi nama kategori.' : null,
          ),
          if (before == null)
            Choices(
              label: 'Untuk',
              options: [
                for (final type in CategoryType.values)
                  (type, type.label, null),
              ],
              selected: _type,
              onSelect: (type) => setState(() => _type = type),
            ),
          if (_type == CategoryType.expense) ...[
            Choices(
              label: 'Kelompok',
              options: [
                for (final bucket in Bucket.values)
                  (bucket, bucket.label, null),
              ],
              selected: _bucket,
              onSelect: (bucket) => setState(() => _bucket = bucket),
            ),
            Text(
              _bucket.explanation,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: artaColors.onSurfaceVariant),
            ),
          ],
          Pressable(
            child: FilledButton(
              onPressed: _busy ? null : _save,
              child: const Text('Simpan'),
            ),
          ),
          if (before != null)
            Pressable(
              child: FilledButton(
                style: quietButton,
                onPressed: _busy ? null : () => _archive(before),
                child: Text(before.archived ? 'Pakai lagi' : 'Arsipkan'),
              ),
            ),
        ],
      ),
    );
  }
}
