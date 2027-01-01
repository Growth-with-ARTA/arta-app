import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/session/session_view_model.dart';
import '../features/accounts/ui/account_detail_screen.dart';
import '../features/accounts/ui/accounts_screen.dart';
import '../features/admin/ui/registrations_screen.dart';
import '../features/auth/ui/email_link_screen.dart';
import '../features/auth/ui/email_request_screen.dart';
import '../features/auth/ui/login_screen.dart';
import '../features/auth/ui/pending_screen.dart';
import '../features/auth/ui/register_screen.dart';
import '../features/categories/ui/categories_screen.dart';
import '../features/chat/ui/chat_screen.dart';
import '../features/chat/ui/conversation_screen.dart';
import '../features/chat/ui/memories_screen.dart';
import '../features/home/ui/home_screen.dart';
import '../features/insights/ui/allocation_screen.dart';
import '../features/insights/ui/benchmark_screen.dart';
import '../features/insights/ui/compounding_screen.dart';
import '../features/insights/ui/insights_screen.dart';
import '../features/insights/ui/ladder_screen.dart';
import '../features/insights/ui/period_insight_screen.dart';
import '../features/market/data/price_history.dart';
import '../features/market/ui/price_screen.dart';
import '../features/onboarding/state/intro_view_model.dart';
import '../features/onboarding/state/onboarding_view_model.dart';
import '../features/onboarding/ui/intro_screen.dart';
import '../features/onboarding/ui/onboarding_screen.dart';
import '../features/plan/ui/plan_screen.dart';
import '../features/profile/ui/account_screen.dart';
import '../features/profile/ui/ai_consent.dart';
import '../features/profile/ui/devices_screen.dart';
import '../features/profile/ui/privacy_screen.dart';
import '../features/readiness/ui/readiness_screen.dart';
import '../features/spending/ui/move_screen.dart';
import '../features/spending/ui/spending_screen.dart';
import '../features/transactions/ui/transaction_detail_screen.dart';
import '../features/transactions/ui/transactions_screen.dart';
import 'adaptive_shell.dart';

/// Only for people who are not signed in.
const _signedOutPaths = {'/masuk', '/daftar', '/lupa-password', '/menunggu'};

/// Work whether or not someone is signed in: the links in emails, the privacy
/// policy and the introduction.
const _openPaths = {'/verifikasi', '/atur-ulang', '/privasi', '/kenalan'};

final routerProvider = Provider<GoRouter>((ref) {
  // The router must live on when the session changes; it only looks again at
  // where it is allowed to be.
  final sessionChanged = ValueNotifier(0);
  ref.listen(sessionProvider.select((s) => s.status), (_, _) {
    sessionChanged.value++;
  });
  ref.listen(needsOnboardingProvider, (_, _) => sessionChanged.value++);

  final router = GoRouter(
    refreshListenable: sessionChanged,
    redirect: (context, state) {
      final path = state.uri.path;
      if (_openPaths.contains(path)) return null;
      final signedOutPath = _signedOutPaths.contains(path);
      return switch (ref.read(sessionProvider).status) {
        SessionStatus.loading => null, // ArtaApp shows no page yet.
        SessionStatus.signedOut when signedOutPath => null,
        // Someone new; a session that ended has something else to say.
        SessionStatus.signedOut
            when path == '/' &&
                ref.read(introSeenProvider) == false &&
                ref.read(sessionProvider).notice == null =>
          '/kenalan',
        SessionStatus.signedOut => '/masuk',
        // Akun stays open, so a new user can sign out too.
        SessionStatus.signedIn
            when ref.read(needsOnboardingProvider) &&
                path != '/mulai' &&
                !path.startsWith('/akun') =>
          '/mulai',
        SessionStatus.signedIn => signedOutPath ? '/' : null,
      };
    },
    routes: [
      GoRoute(path: '/masuk', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/daftar', builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: '/lupa-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(path: '/menunggu', builder: (_, _) => const PendingScreen()),
      GoRoute(
        path: '/verifikasi',
        builder: (_, state) => switch (state.uri.queryParameters['token']) {
          final token? => VerifyEmailScreen(token: token),
          null => CheckEmailScreen(email: state.extra as String?),
        },
      ),
      GoRoute(
        path: '/atur-ulang',
        redirect: (_, state) => state.uri.queryParameters['token'] == null
            ? '/lupa-password'
            : null,
        builder: (_, state) =>
            ResetPasswordScreen(token: state.uri.queryParameters['token']!),
      ),
      GoRoute(path: '/privasi', builder: (_, _) => const PrivacyScreen()),
      GoRoute(path: '/kenalan', builder: (_, _) => const IntroScreen()),
      GoRoute(path: '/mulai', builder: (_, _) => const OnboardingScreen()),
      ShellRoute(
        builder: (context, state, child) => AdaptiveShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const HomeScreen(),
            routes: [
              ShellRoute(
                builder: (_, state, child) => AccountsLayout(
                  selectedId: state.pathParameters['id'],
                  child: child,
                ),
                routes: [
                  GoRoute(
                    path: 'dompet',
                    builder: (_, _) => const AccountsScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (_, state) =>
                            AccountDetailScreen(state.pathParameters['id']!),
                      ),
                    ],
                  ),
                ],
              ),
              ShellRoute(
                builder: (_, state, child) => TransactionsLayout(
                  selectedId: state.pathParameters['id'],
                  child: child,
                ),
                routes: [
                  GoRoute(
                    path: 'transaksi',
                    builder: (_, _) => const TransactionsScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (_, state) => TransactionDetailScreen(
                          state.pathParameters['id']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              GoRoute(
                path: 'harga/:asset',
                redirect: (_, state) =>
                    PriceAsset.of(state.pathParameters['asset']) == null
                    ? '/'
                    : null,
                builder: (_, state) {
                  final asset = PriceAsset.of(state.pathParameters['asset'])!;
                  // Of another price, nothing of this one may stay.
                  return PriceScreen(asset, key: ValueKey(asset));
                },
              ),
              GoRoute(
                path: 'ke-mana',
                builder: (_, _) => const SpendingScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, state) {
                      final id = state.pathParameters['id']!;
                      return MoveScreen(id, key: ValueKey(id));
                    },
                  ),
                ],
              ),
              GoRoute(path: 'rencana', builder: (_, _) => const PlanScreen()),
              GoRoute(
                path: 'wawasan',
                builder: (_, _) => const InsightsScreen(),
                routes: [
                  GoRoute(
                    path: '50-30-20',
                    builder: (_, _) => const BenchmarkScreen(),
                  ),
                  GoRoute(
                    path: '7-tangga',
                    builder: (_, _) => const LadderScreen(),
                  ),
                  GoRoute(
                    path: 'rencana-alokasi',
                    builder: (_, _) => const AllocationScreen(),
                  ),
                  GoRoute(
                    path: 'simulator',
                    builder: (_, _) => const CompoundingScreen(),
                  ),
                  ShellRoute(
                    builder: (_, state, child) => PeriodInsightsLayout(
                      selected: state.pathParameters['range'],
                      child: child,
                    ),
                    routes: [
                      GoRoute(
                        path: 'insight',
                        builder: (_, _) => const PeriodInsightsScreen(),
                        routes: [
                          GoRoute(
                            path: ':range',
                            builder: (_, state) {
                              final range = state.pathParameters['range']!;
                              return PeriodInsightScreen(
                                range,
                                key: ValueKey(range),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              ShellRoute(
                builder: (_, state, child) => ChatLayout(
                  selectedId: state.pathParameters['id'],
                  child: child,
                ),
                routes: [
                  GoRoute(
                    path: 'tanya',
                    builder: (_, _) => const ChatScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (_, state) {
                          final id = state.pathParameters['id']!;
                          return ConversationScreen(id, key: ValueKey(id));
                        },
                      ),
                    ],
                  ),
                ],
              ),
              GoRoute(
                path: 'akun',
                builder: (_, _) => const AccountScreen(),
                routes: [
                  GoRoute(
                    path: 'kategori',
                    builder: (_, _) => const CategoriesScreen(),
                  ),
                  GoRoute(
                    path: 'maxxing',
                    builder: (_, _) => const ReadinessScreen(),
                  ),
                  GoRoute(
                    path: 'ai',
                    builder: (_, _) => const AiPrivacyScreen(),
                  ),
                  GoRoute(
                    path: 'ingatan',
                    builder: (_, _) => const MemoriesScreen(),
                  ),
                  GoRoute(
                    path: 'perangkat',
                    builder: (_, _) => const DevicesScreen(),
                  ),
                  GoRoute(
                    path: 'pengguna-baru',
                    builder: (_, _) => const RegistrationsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Halaman tidak ditemukan.'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/'),
              child: const Text('Kembali ke Beranda'),
            ),
          ],
        ),
      ),
    ),
  );
  ref.onDispose(router.dispose);
  ref.onDispose(sessionChanged.dispose);
  return router;
});
