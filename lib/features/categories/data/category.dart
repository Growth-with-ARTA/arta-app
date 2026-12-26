import 'package:flutter/material.dart';

import '../../../core/sync/local_row.dart';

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

  IconData get icon => _icons[name] ?? Icons.label_rounded;

  /// What the user filled in, to compare two versions.
  List<(String label, String value)> get facts => [
    ('Nama', name),
    if (bucket case final bucket?) ('Kelompok', bucket.label),
    ('Diarsipkan', archived ? 'Ya' : 'Tidak'),
  ];
}

/// What the needs and the wants consist of; the names are those of the API.
enum PieceKind { category, fee, debt }

/// The category that hides the most, and what it can be split into. New
/// accounts get all of them from the server.
const shopping = 'Belanja';
const shoppingParts = [
  'Pakaian & Aksesori',
  'Gadget & Elektronik',
  'Perawatan Diri',
  'Rumah & Perabot',
];

/// For the categories that every account starts with.
const _icons = {
  'Makan & Minum': Icons.restaurant_rounded,
  'Transportasi': Icons.directions_bus_rounded,
  'Tempat Tinggal': Icons.house_rounded,
  'Tagihan & Langganan': Icons.receipt_long_rounded,
  'Kesehatan': Icons.medical_services_rounded,
  'Pendidikan': Icons.school_rounded,
  'Keluarga': Icons.family_restroom_rounded,
  'Sedekah & Donasi': Icons.volunteer_activism_rounded,
  'Pakaian & Aksesori': Icons.checkroom_rounded,
  'Gadget & Elektronik': Icons.devices_rounded,
  'Perawatan Diri': Icons.spa_rounded,
  'Rumah & Perabot': Icons.chair_rounded,
  shopping: Icons.shopping_bag_rounded,
  'Hiburan': Icons.movie_rounded,
  'Hobi': Icons.palette_rounded,
  'Gaji': Icons.work_rounded,
  'Bonus/THR': Icons.redeem_rounded,
  'Freelance': Icons.laptop_mac_rounded,
  'Lainnya': Icons.more_horiz_rounded,
};
