import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/row_type.dart';
import '../../../core/sync/local_store.dart';
import '../data/overview.dart';

/// Where the user stands, as the server last worked it out. Null until it has.
final overviewProvider = Provider<Overview?>((ref) {
  final json = ref.watch(localFactProvider(FactName.overview)).value;
  return json == null
      ? null
      : Overview.fromJson(jsonDecode(json) as Map<String, dynamic>);
});
