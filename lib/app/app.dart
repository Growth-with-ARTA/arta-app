import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/state/session_view_model.dart';
import 'router.dart';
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
    // Reading the stored session takes a moment. Until then neither Beranda
    // nor the sign-in screen may flash by.
    builder: (context, child) =>
        ref.watch(
          sessionProvider.select((s) => s.status == SessionStatus.loading),
        )
        ? const Material(
            color: Color(0xFF000000),
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                semanticsLabel: 'Memuat ARTA',
              ),
            ),
          )
        : child!,
  );
}
