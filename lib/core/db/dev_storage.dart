import 'package:drift/drift.dart';

/// Nothing to fall back to outside a browser.
Future<DatabaseConnection?> openDevStorage(String name) async => null;
