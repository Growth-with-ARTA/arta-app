import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/accounts/ui/account_detail_screen.dart';
import '../features/accounts/ui/accounts_screen.dart';
import '../features/admin/ui/registrations_screen.dart';
import '../features/auth/state/session_view_model.dart';
import '../features/auth/ui/email_link_screen.dart';
import '../features/auth/ui/email_request_screen.dart';
import '../features/auth/ui/login_screen.dart';
import '../features/auth/ui/pending_screen.dart';
import '../features/auth/ui/register_screen.dart';
import '../features/categories/ui/categories_screen.dart';
import '../features/home/ui/home_screen.dart';
import '../features/account/ui/account_screen.dart';
import '../features/transactions/ui/transaction_detail_screen.dart';
import '../features/transactions/ui/transactions_screen.dart';
import '../features/onboarding/state/onboarding_view_model.dart';
import '../features/onboarding/ui/onboarding_screen.dart';
import 'adaptive_shell.dart';

/// Only for people who are not signed in.
const _signedOutPaths = {'/masuk', '/daftar', '/lupa-password', '/menunggu'};

/// Opened from an email, so they work whether or not someone is signed in.
const _emailLinkPaths = {'/verifikasi', '/atur-ulang'};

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
      if (_emailLinkPaths.contains(path)) return null;
      final signedOutPath = _signedOutPaths.contains(path);
      return switch (ref.read(sessionProvider).status) {
        SessionStatus.loading => null, // ArtaApp shows no page yet.
        SessionStatus.signedOut => signedOutPath ? null : '/masuk',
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
                path: 'akun',
                builder: (_, _) => const AccountScreen(),
                routes: [
                  GoRoute(
                    path: 'kategori',
                    builder: (_, _) => const CategoriesScreen(),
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
