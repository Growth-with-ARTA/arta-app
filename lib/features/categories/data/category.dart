import '../../../core/sync/local_store.dart';

enum CategoryType {
  expense('Pengeluaran'),
  income('Pemasukan');

  const CategoryType(this.label);

  final String label;
}

/// The group of an expense, for 50/30/20.
enum Bucket {
  needs('Kebutuhan', 'Yang harus ada, seperti makan dan tempat tinggal.'),
  wants('Keinginan', 'Yang menyenangkan, tetapi bisa ditunda.');

  const Bucket(this.label, this.explanation);

  final String label;
  final String explanation;
}

class Category {
  Category(this.row)
    : name = row.data['name'] as String,
      type = CategoryType.values.byName(row.data['type'] as String),
      bucket = switch (row.data['bucket']) {
        final String name => Bucket.values.byName(name),
        _ => null,
      },
      archived = row.data['archived'] as bool? ?? false;

  final LocalRow row;
  final String name;
  final CategoryType type;
  final Bucket? bucket;
  final bool archived;

  String get id => row.id;

  /// What the user filled in, to compare two versions.
  List<(String label, String value)> get facts => [
    ('Nama', name),
    if (bucket case final bucket?) ('Kelompok', bucket.label),
    ('Diarsipkan', archived ? 'Ya' : 'Tidak'),
  ];
}
