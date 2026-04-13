import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shuffleup/screens/main_navigation.dart';
import 'package:shuffleup/screens/home_screen.dart';
import 'package:shuffleup/screens/settings_screen.dart';
import 'package:shuffleup/screens/dice_game_screen.dart';
import 'package:shuffleup/screens/timer_full_screen.dart';
import 'package:shuffleup/screens/score_full_screen.dart';
import 'package:shuffleup/screens/cards_full_screen.dart';

/// GoRouter configuration for ShuffleUp
class AppRouter {
  static final _rootNavigatorKey = GlobalKey<NavigatorState>();
  static final _shellNavigatorKey = GlobalKey<NavigatorState>();
  static final _pageNotifier = ValueNotifier<int>(0);

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.home,
    routes: [
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => MainNavigation(
          child: child,
          pageNotifier: _pageNotifier,
        ),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            name: 'home',
            pageBuilder: (context, state) => NoTransitionPage(
              child: HomeScreen(pageNotifier: _pageNotifier),
            ),
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.settings,
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      // Full tool screens (outside shell navigation)
      GoRoute(
        path: AppRoutes.dice,
        name: 'dice',
        builder: (context, state) => const DiceGameScreen(),
      ),
      GoRoute(
        path: AppRoutes.timer,
        name: 'timer',
        builder: (context, state) => const TimerFullScreen(),
      ),
      GoRoute(
        path: AppRoutes.score,
        name: 'score',
        builder: (context, state) => const ScoreFullScreen(),
      ),
      GoRoute(
        path: AppRoutes.cards,
        name: 'cards',
        builder: (context, state) => const CardsFullScreen(),
      ),
    ],
  );
}

/// Route path constants
class AppRoutes {
  static const String home = '/';
  static const String settings = '/settings';
  static const String dice = '/dice';
  static const String timer = '/timer';
  static const String score = '/score';
  static const String cards = '/cards';
}
