import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/hidden_amounts.dart';
import '../core/session/session_view_model.dart';
import '../core/sync/sync_view_model.dart';
import '../features/onboarding/state/intro_view_model.dart';
import '../features/plan/state/reminders.dart';
import '../shared/surfaces.dart';
import '../shared/theme.dart';
import 'router.dart';
import 'splash.dart';

class ArtaApp extends ConsumerStatefulWidget {
  const ArtaApp({super.key});

  @override
  ConsumerState<ArtaApp> createState() => _ArtaAppState();
}

class _ArtaAppState extends ConsumerState<ArtaApp> {
  /// Coming back to ARTA fetches what changed elsewhere. It also ends here when
  /// the access was taken away in the meantime.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(syncProvider.notifier).sync(),
    );
    // Keeps the sync running on every screen.
    ref.listenManual(syncProvider, (_, _) {});
    ref.listenManual(reminderPlanProvider, (_, _) {});
    // Amounts are texts by the time a widget gets them, so all are built again.
    // Unlike a new key this keeps the open screen and what was typed.
    ref.listenManual(hiddenAmountsProvider, (_, _) => _rebuild(context));
  }

  static void _rebuild(BuildContext context) {
    void visit(Element element) {
      element.markNeedsBuild();
      element.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'ARTA',
    theme: artaTheme(),
    routerConfig: ref.watch(routerProvider),
    locale: const Locale('id'),
    supportedLocales: const [Locale('id')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    builder: (context, child) => Ambient(
      child: Splash(
        ready:
            ref.watch(introSeenProvider) != null &&
            ref.watch(hiddenAmountsProvider) != null &&
            ref.watch(
              sessionProvider.select((s) => s.status != SessionStatus.loading),
            ),
        child: child!,
      ),
    ),
  );
}
