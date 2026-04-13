import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/nav.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/services/audio_service.dart';
import 'package:shuffleup/theme.dart';

class GlobalTimerCompletionListener extends StatefulWidget {
  final Widget child;

  const GlobalTimerCompletionListener({super.key, required this.child});

  @override
  State<GlobalTimerCompletionListener> createState() => _GlobalTimerCompletionListenerState();
}

class _GlobalTimerCompletionListenerState extends State<GlobalTimerCompletionListener> {
  final AudioService _audioService = AudioService();
  StreamSubscription<ActiveSessionEvent>? _sub;
  Timer? _autoDismissTimer;

  @override
  void initState() {
    super.initState();

    // Subscribe once at app-root. This makes the banner truly global.
    _sub = context.read<ActiveSessionProvider>().events.listen((event) {
      if (!mounted) return;
      if (event.type == ActiveSessionEventType.timerCompleted) {
        _showTimeUpBanner();
      }
    });
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  void _showTimeUpBanner() {
    _autoDismissTimer?.cancel();

    // Wait a bit longer to give TimerFullScreen's Consumer time to claim the completion first.
    // Using Future.delayed ensures we wait for multiple frames and any async work.
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted) return;
      _showTimeUpBannerIfNotClaimed();
    });
  }

  void _showTimeUpBannerIfNotClaimed() {
    // Check multiple ways if the user is on the Timer route.
    final currentLocation = AppRouter.router.routerDelegate.currentConfiguration.uri.toString();
    final isOnTimerRoute = currentLocation == AppRoutes.timer || 
                           currentLocation.startsWith('${AppRoutes.timer}?') ||
                           currentLocation.startsWith('${AppRoutes.timer}/');
    
    if (isOnTimerRoute) {
      debugPrint('🏷️ GlobalTimerCompletionListener: already on timer route ($currentLocation), skipping banner');
      return;
    }

    // Check if TimerFullScreen already claimed this completion.
    final provider = context.read<ActiveSessionProvider>();
    if (provider.session.timerCompletionClaimed) {
      debugPrint('🏷️ GlobalTimerCompletionListener: completion claimed by TimerFullScreen, skipping banner');
      return;
    }
    
    debugPrint('🏷️ GlobalTimerCompletionListener: currentLocation=$currentLocation, showing banner');

    // Need a ScaffoldMessenger. At the MaterialApp.router builder level, this is available.
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      debugPrint('⚠️ GlobalTimerCompletionListener: no ScaffoldMessenger found; cannot show banner.');
      return;
    }

    messenger.clearMaterialBanners();

    final scheme = context.colors;

    messenger.showMaterialBanner(
      MaterialBanner(
        backgroundColor: scheme.surface,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        forceActionsBelow: false,
        leading: Icon(Icons.access_time_filled, color: scheme.secondary, size: 20),
        content: Text("Time's up!", style: context.textStyles.titleMedium!.semiBold.withColor(scheme.onSurface)),
        actions: [
          SizedBox(
            height: 40,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () {
                    _audioService.stopTimerAlarm();
                    messenger.hideCurrentMaterialBanner();
                    // Use the static router instance since this widget is high in the tree
                    AppRouter.router.push(AppRoutes.timer);
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: scheme.primary.withValues(alpha: 0.10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text('Go to Timer', style: context.textStyles.labelLarge!.semiBold.withColor(scheme.primary)),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () {
                    _audioService.stopTimerAlarm();
                    messenger.hideCurrentMaterialBanner();
                  },
                  icon: Icon(Icons.close, color: scheme.onSurface.withValues(alpha: 0.7), size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // Persistent banner: stays until the user taps "Go to Timer" or dismisses it.
    // (We intentionally do NOT auto-dismiss to match the desired behavior.)

    // On web especially, banners can be subtle; keep a debug trace.
    debugPrint('✅ GlobalTimerCompletionListener: showed Time\'s up banner');
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
