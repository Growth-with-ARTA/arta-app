import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Flutter web builds the accessibility tree only on request.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  await initializeDateFormatting('id_ID');
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Figtree',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  runApp(const ArtaRoot());
}

class ArtaRoot extends StatelessWidget {
  const ArtaRoot({super.key, this.overrides = const []});

  final List<Object> overrides;

  @override
  Widget build(BuildContext context) => ProviderScope(
    // Riverpod 3 retries failed providers by itself. Screens show the error
    // with a "Coba lagi" button instead.
    retry: (_, _) => null,
    overrides: overrides.cast(),
    child: const ArtaApp(),
  );
}
