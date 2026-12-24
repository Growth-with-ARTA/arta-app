import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _import = RegExp(
  r"^(?:import|export)\s+'([^':]+\.dart)'",
  multiLine: true,
);

/// Every file of lib with the files of lib that it imports.
Map<String, Set<String>> _imports() => {
  for (final file in Directory('lib').listSync(recursive: true))
    if (file is File && file.path.endsWith('.dart'))
      file.path.replaceAll(r'\', '/'): {
        for (final match in _import.allMatches(file.readAsStringSync()))
          file.uri.resolve(match[1]!).path,
      },
};

/// [features, plan, state, x.dart] for lib/features/plan/state/x.dart.
List<String> _place(String file) => file.split('/').sublist(1);

/// The rules of docs/04-app-architecture.md.
void main() {
  final imports = _imports();

  Iterable<String> wrong(
    bool Function(List<String> from, List<String> to) no,
  ) => [
    for (final MapEntry(key: from, value: all) in imports.entries)
      for (final to in all)
        if (no(_place(from), _place(to))) '$from -> $to',
  ];

  test('finds the imports', () {
    expect(imports.length, greaterThan(80));
    expect(imports.values.expand((all) => all).length, greaterThan(300));
    for (final to in imports.values.expand((all) => all)) {
      expect(File(to).existsSync(), isTrue, reason: to);
    }
  });

  test('core and shared do not know the app or its features', () {
    expect(
      wrong(
        (from, to) => switch (from.first) {
          'core' => to.first != 'core',
          'shared' => to.first != 'core' && to.first != 'shared',
          'features' => to.first == 'app',
          _ => false,
        },
      ),
      isEmpty,
    );
  });

  test('data does not know state, and neither knows ui', () {
    expect(
      wrong(
        (from, to) =>
            from.first == 'features' &&
            to.first == 'features' &&
            switch (from[2]) {
              'data' => to[2] != 'data',
              'state' => to[2] == 'ui',
              _ => false,
            },
      ),
      isEmpty,
    );
  });

  test('screens do not reach into the database', () {
    expect(
      wrong(
        (from, to) =>
            (from.first == 'shared' || from.length > 2 && from[2] == 'ui') &&
            to.length > 1 &&
            to[1] == 'db',
      ),
      isEmpty,
    );
  });

  test('the data and state of two features never need each other', () {
    final needs = <String, Set<String>>{};
    for (final MapEntry(key: from, value: all) in imports.entries) {
      final a = _place(from);
      if (a.first != 'features' || a[2] == 'ui') continue;
      for (final to in all) {
        final b = _place(to);
        if (b.first == 'features' && b[1] != a[1]) {
          (needs[a[1]] ??= {}).add(b[1]);
        }
      }
    }
    void visit(String feature, List<String> path) {
      expect(path, isNot(contains(feature)), reason: '$path -> $feature');
      for (final next in needs[feature] ?? const <String>{}) {
        visit(next, [...path, feature]);
      }
    }

    for (final feature in needs.keys) {
      visit(feature, const []);
    }
  });
}
