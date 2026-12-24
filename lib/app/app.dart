import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/state/session_view_model.dart';
import 'router.dart';
import 'splash.dart';
import 'surfaces.dart';
import 'theme.dart';

class ArtaApp extends ConsumerWidget {
  const ArtaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'ARTA',
    theme: artaTheme(),
    routerConfig: ref.watch(routerProvider),
    locale: const Locale('id'),
    supportedLocales: const [Locale('id')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    builder: (context, child) => Ambient(
      child: Splash(
        ready: ref.watch(
          sessionProvider.select((s) => s.status != SessionStatus.loading),
        ),
        child: child!,
      ),
    ),
  );
}
