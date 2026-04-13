import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/theme.dart';
import 'package:shuffleup/nav.dart';
import 'package:shuffleup/firebase_options.dart';
import 'package:shuffleup/providers/user_provider.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/services/remote_config_service.dart';
import 'package:shuffleup/widgets/global_timer_completion_listener.dart';

/// Main entry point for ShuffleUp
Future<void> main() async {
  // 1. MUST be first, before everything else
  WidgetsFlutterBinding.ensureInitialized();

  // Error handlers after binding is initialized
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}\n${details.stack}');
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught platform error: $error\n$stack');
    return true;
  };

  try {
    await _bootstrap();
    runApp(const ShuffleUpApp());
  } catch (e, st) {
    debugPrint('Bootstrap failed: $e\n$st');
    runApp(_BootstrapFailureApp(error: e, stack: st));
  }
}

Future<void> _bootstrap() async {
  // 2. Firebase initialization
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e, st) {
    debugPrint('Firebase.initializeApp failed: $e\n$st');
    rethrow;
  }

  if (kIsWeb) {
    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: false);
  }

  // 3 & 4. Initialize Mobile Ads SDK (blocking, proper order)
  if (!kIsWeb) {
    try {
      // 3. Configure test devices first in debug mode
      if (kDebugMode) {
        await MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(testDeviceIds: ['AUTO']),
        );
        debugPrint('MobileAds: Test mode enabled (kDebugMode)');
      }
      // 4. Then initialize the SDK
      await MobileAds.instance.initialize();
      debugPrint('MobileAds SDK initialized');
    } catch (e) {
      debugPrint('MobileAds initialization failed: $e');
    }
  }

  // Remote Config should never prevent the app from starting.
  try {
    await RemoteConfigService().initialize();
  } catch (e, st) {
    debugPrint('RemoteConfigService.initialize failed: $e\n$st');
  }
}

class _BootstrapFailureApp extends StatelessWidget {
  final Object error;
  final StackTrace stack;

  const _BootstrapFailureApp({required this.error, required this.stack});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ShuffleUp failed to start', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Text('Error: $error', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: Text(stack.toString(), style: Theme.of(context).textTheme.bodySmall),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ShuffleUpApp extends StatelessWidget {
  const ShuffleUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => ActiveSessionProvider()),
      ],
      child: const _AppContent(),
    );
  }
}

class _AppContent extends StatefulWidget {
  const _AppContent();

  @override
  State<_AppContent> createState() => _AppContentState();
}

class _AppContentState extends State<_AppContent> {
  @override
  void initState() {
    super.initState();
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    final userProvider = context.read<UserProvider>();

    // Listen to auth state changes
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      userProvider.initializeUser(user);
    });

    // Sign in anonymously if not signed in
    if (FirebaseAuth.instance.currentUser == null) {
      try {
        await FirebaseAuth.instance.signInAnonymously();
      } catch (e) {
        debugPrint('Error signing in anonymously: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ShuffleUp',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      themeMode: ThemeMode.light,
      routerConfig: AppRouter.router,
      builder: (context, child) => GlobalTimerCompletionListener(child: child ?? const SizedBox.shrink()),
    );
  }
}
