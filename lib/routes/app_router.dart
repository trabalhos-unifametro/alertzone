import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../components/auth_wrapper.dart';
import '../screens/splash_screen.dart';
import '../screens/login_screen.dart';
import '../screens/home_screen.dart';
import '../screens/not_found_screen.dart';
import '../screens/privacy_policy_screen.dart';
import '../screens/terms_of_use_screen.dart';
import '../screens/register_occurrence_screen.dart';
import '../screens/occurrences_list_screen.dart';
import '../screens/my_account_screen.dart';
import '../service/auth_notifier_service.dart';
import '../utils/terms_utils.dart';

final _shellNavigatorKey = GlobalKey<NavigatorState>();
bool get isDesktop =>
    !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  refreshListenable: authNotifier,
  redirect: (context, state) async {
    // Rotas inexistentes vão direto para o errorPageBuilder (404), sem loop
    if (state.error != null) {
      return null;
    }

    final String location = state.matchedLocation;

    // Rotas públicas de privacidade, termos e documentos sempre acessíveis sem login
    final bool isPublicLegalRoute = location == '/privacidade' ||
        location == '/privacidade.html' ||
        location == '/termos' ||
        location == '/termos.html' ||
        location == '/politica-e-privacidade.pdf' ||
        location == '/termos-de-servico.pdf';
    if (isPublicLegalRoute) {
      return null;
    }

    final bool termsAccepted = await checkTermsAccepted();
    final user = authNotifier.user;
    final bool isNamedLoggedIn = user != null && !user.isAnonymous;
    final bool isSplash = location == '/';

    if (!termsAccepted && !isSplash) {
      return '/';
    }

    if (termsAccepted && isSplash && SplashScreen.hasCompletedInitialSplash) {
      return '/home';
    }

    if (location == '/login' && isNamedLoggedIn) {
      return '/home';
    }

    // Usuários anônimos também podem acessar /form, /occurrences e /account
    return null;
  },
  errorPageBuilder: (context, state) {
    final screen = NotFoundScreen(attemptedPath: state.uri.path);
    return (kIsWeb || isDesktop)
        ? NoTransitionPage(key: state.pageKey, child: screen)
        : MaterialPage(key: state.pageKey, child: screen);
  },
  routes: [
    GoRoute(
      name: 'splash',
      path: '/',
      pageBuilder: (context, state) {
        return (kIsWeb || isDesktop)
            ? const NoTransitionPage(child: SplashScreen())
            : const MaterialPage(child: SplashScreen());
      },
    ),
    GoRoute(
      name: 'privacy',
      path: '/privacidade',
      pageBuilder: (context, state) {
        return (kIsWeb || isDesktop)
            ? const NoTransitionPage(child: PrivacyPolicyScreen())
            : const MaterialPage(child: PrivacyPolicyScreen());
      },
    ),
    GoRoute(
      name: 'terms',
      path: '/termos',
      pageBuilder: (context, state) {
        return (kIsWeb || isDesktop)
            ? const NoTransitionPage(child: TermsOfUseScreen())
            : const MaterialPage(child: TermsOfUseScreen());
      },
    ),
    GoRoute(
      name: 'login',
      path: '/login',
      pageBuilder: (context, state) {
        return (kIsWeb || isDesktop)
            ? const NoTransitionPage(child: LoginScreen())
            : const MaterialPage(child: LoginScreen());
      },
    ),
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) {
        String title = '';
        bool noFull = false;
        final location = state.matchedLocation;

        if (location == '/home') {
          title = 'Alert Zone';
          noFull = true;
        } else if (location.startsWith('/form')) {
          if (location.contains('mode=edit')) {
            title = 'Editar ocorrência';
          } else {
            title = 'Registrar ocorrência';
          }
        }
        if (location == '/occurrences') title = 'Minhas ocorrências';
        if (location == '/account') title = 'Meus dados e privacidade';
        if (location.startsWith('/edit')) title = 'Editar ocorrência';

        return AuthWrapper(
          title: title,
          noFull: noFull,
          child: child,
        );
      },
      routes: [
        GoRoute(
          name: 'home',
          path: '/home',
          pageBuilder: (context, state) {
            return CustomTransitionPage(
              key: state.pageKey,
              child: const HomeScreen(),
              transitionDuration: const Duration(milliseconds: 380),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(opacity: animation, child: child);
              },
            );
          },
        ),
        GoRoute(
          name: 'form',
          path: '/form',
          pageBuilder: (context, state) {
            final Map<String, dynamic>? extra =
                state.extra as Map<String, dynamic>?;

            final String? docIdToEdit = extra?['docIdToEdit'] as String?;
            final Map<String, dynamic>? initialData =
                extra?['initialData'] as Map<String, dynamic>?;
            final LatLng? initialCoordinates =
                extra?['initialCoordinates'] as LatLng?;
            final String? initialGeometryType =
                extra?['initialGeometryType'] as String?;
            final List<LatLng>? initialPolygonPoints =
                extra?['initialPolygonPoints'] as List<LatLng>?;
            final List<LatLng>? initialRoutePoints =
                extra?['initialRoutePoints'] as List<LatLng>?;
            final LatLng? initialIncidentPoint =
                extra?['initialIncidentPoint'] as LatLng?;
            final String? initialBusDirection =
                extra?['initialBusDirection'] as String?;

            final screen = RegisterOccurrenceScreen(
              docIdToEdit: docIdToEdit,
              initialData: initialData,
              initialCoordinates: initialCoordinates,
              initialGeometryType: initialGeometryType,
              initialPolygonPoints: initialPolygonPoints,
              initialRoutePoints: initialRoutePoints,
              initialIncidentPoint: initialIncidentPoint,
              initialBusDirection: initialBusDirection,
            );

            return (kIsWeb || isDesktop)
                ? NoTransitionPage(child: screen)
                : MaterialPage(child: screen);
          },
        ),
        GoRoute(
          name: 'occurrences',
          path: '/occurrences',
          pageBuilder: (context, state) {
            return (kIsWeb || isDesktop)
                ? const NoTransitionPage(child: OccurrencesListScreen())
                : const MaterialPage(child: OccurrencesListScreen());
          },
        ),
        GoRoute(
          name: 'account',
          path: '/account',
          pageBuilder: (context, state) {
            return (kIsWeb || isDesktop)
                ? const NoTransitionPage(child: MyAccountScreen())
                : const MaterialPage(child: MyAccountScreen());
          },
        ),
      ],
    ),
  ],
);
