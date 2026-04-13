import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/models/active_session_model.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/services/audio_service.dart';
import 'package:shuffleup/services/haptic_service.dart';
import 'package:shuffleup/services/user_stats_service.dart';
import 'package:shuffleup/theme.dart';
import 'package:shuffleup/widgets/active_tools_widgets.dart';
import 'package:shuffleup/widgets/recent_activity_section.dart';

/// Full screen timer using global ActiveSessionProvider
class TimerFullScreen extends StatefulWidget {
  const TimerFullScreen({super.key});

  @override
  State<TimerFullScreen> createState() => _TimerFullScreenState();
}

class _TimerFullScreenState extends State<TimerFullScreen> {
  final AudioService _audioService = AudioService();
  final HapticService _hapticService = HapticService();
  final UserStatsService _statsService = UserStatsService();

  final TextEditingController _minutesController = TextEditingController();
  final TextEditingController _secondsController = TextEditingController();

  // The main display seconds (starts at 5 minutes = 300 seconds)
  int _displaySeconds = 300;

  int? _lastPlayedBeepAt;
  bool _timesUpSheetOpen = false;

  @override
  void dispose() {
    _minutesController.dispose();
    _secondsController.dispose();
    super.dispose();
  }

  void _checkTimerAlerts(int remainingSeconds, bool isRunning) {
    if (isRunning) {
      if (remainingSeconds == 10 && _lastPlayedBeepAt != 10) {
        _lastPlayedBeepAt = 10;
        _audioService.playTimerBeep();
        _hapticService.medium();
      }
    }
  }

  void _handleTimesUp(ActiveSessionModel session, {bool claimOnly = false}) {
    if (!mounted) return;
    final shouldShow = session.timerIsActive && session.timerHasCompleted && session.timerRemainingSeconds <= 0;
    if (!shouldShow) return;
    
    // IMMEDIATELY claim the completion so the global banner listener skips showing.
    // This runs synchronously whenever the condition is met.
    if (!session.timerCompletionClaimed) {
      context.read<ActiveSessionProvider>().claimTimerCompletion();
    }
    
    // If we're just claiming (called synchronously in build), don't show sheet yet
    if (claimOnly || _timesUpSheetOpen) return;

    _timesUpSheetOpen = true;
    context.read<ActiveSessionProvider>().setTimerRunning(false);

    // Alarm sound is played centrally by ActiveSessionProvider on completion.
    _hapticService.heavy();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: false,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) {
        final scheme = context.colors;
        return Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.alarm, size: 32, color: scheme.secondary),
              SizedBox(height: AppSpacing.sm),
              Text("Time's up!", style: context.textStyles.headlineSmall!.bold.withColor(scheme.primary)),
              SizedBox(height: AppSpacing.xs),
              Text(
                'The timer has finished. Reset to start a new one.',
                textAlign: TextAlign.center,
                style: context.textStyles.bodyMedium!.withColor(scheme.onSurface.withValues(alpha: 0.8)),
              ),
              SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    context.pop();
                    _resetTimer();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reset'),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      _timesUpSheetOpen = false;
      // Stop alarm sound when bottom sheet is dismissed by any means
      _audioService.stopTimerAlarm();
    });
  }

  void _startTimer() {
    if (_displaySeconds <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('Set a time first (use Quick Time or Custom Time).'), behavior: SnackBarBehavior.floating),
      );
      _hapticService.light();
      return;
    }

    final provider = context.read<ActiveSessionProvider>();
    provider.activateTimer(initialSeconds: _displaySeconds);
    _statsService.incrementGamesTimed(_displaySeconds ~/ 60);
    _lastPlayedBeepAt = null;
    _hapticService.light();
    debugPrint('🚀 TimerFullScreen: Started timer with $_displaySeconds seconds');
  }

  void _pauseTimer() {
    context.read<ActiveSessionProvider>().setTimerRunning(false);
    _hapticService.light();
    debugPrint('⏸️ TimerFullScreen: Paused timer');
  }

  void _resumeTimer() {
    context.read<ActiveSessionProvider>().setTimerRunning(true);
    _hapticService.light();
    debugPrint('▶️ TimerFullScreen: Resumed timer');
  }

  void _resetTimer() {
    // Stop the alarm sound immediately
    _audioService.stopTimerAlarm();
    context.read<ActiveSessionProvider>().endTimerSession();
    _lastPlayedBeepAt = null;
    setState(() {
      _displaySeconds = 300; // Reset to default 5 minutes
    });
    _minutesController.clear();
    _secondsController.clear();
    _hapticService.light();
    debugPrint('🔄 TimerFullScreen: Reset timer');
  }

  void _addQuickTime(int additionalSeconds) {
    final provider = context.read<ActiveSessionProvider>();
    final session = provider.session;

    if (session.timerIsActive) {
      // Timer is running - add time to the running timer
      provider.addTimerSeconds(additionalSeconds);
    } else {
      // Timer not started - add time to the display seconds (big timer)
      setState(() {
        _displaySeconds += additionalSeconds;
      });
    }
    _hapticService.light();
    debugPrint('⏱️ TimerFullScreen: Added $additionalSeconds seconds, displaySeconds=$_displaySeconds');
  }

  void _applyCustomTime() {
    final minutes = int.tryParse(_minutesController.text) ?? 0;
    final secs = int.tryParse(_secondsController.text) ?? 0;
    final totalSeconds = (minutes * 60) + secs;

    if (totalSeconds > 0) {
      setState(() {
        _displaySeconds = totalSeconds;
      });
      _hapticService.light();
      // Clear the input fields after applying
      _minutesController.clear();
      _secondsController.clear();
      // Hide keyboard
      FocusScope.of(context).unfocus();
      debugPrint('✅ TimerFullScreen: Applied custom time $totalSeconds seconds');
    }
  }

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: scheme.primary,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: Container(
            margin: EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(Icons.arrow_back, color: scheme.onPrimary, size: 22),
          ),
        ),
        title: const Text('Game Timer'),
        centerTitle: true,
        actions: const [
          ActiveToolsPillBadge(currentTool: ToolType.timer),
          SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: Consumer<ActiveSessionProvider>(
          builder: (context, provider, _) {
            final session = provider.session;
            final isActive = session.timerIsActive;
            final isRunning = session.timerIsRunning;
            final remainingSeconds = session.timerRemainingSeconds;

            debugPrint('🔴 TimerFullScreen: isActive=$isActive, isRunning=$isRunning, remainingSeconds=$remainingSeconds');

            // IMMEDIATELY claim completion if timer has finished - this runs synchronously
            // to beat the global banner listener to the claim.
            _handleTimesUp(session, claimOnly: true);

            // Check for timer alerts and show bottom sheet (deferred to postFrameCallback)
            WidgetsBinding.instance.addPostFrameCallback((_) => _checkTimerAlerts(remainingSeconds, isRunning));
            WidgetsBinding.instance.addPostFrameCallback((_) => _handleTimesUp(session));

            // Display time: use provider state if timer is active, otherwise use local display seconds
            final displayTime = isActive ? _formatTime(remainingSeconds) : _formatTime(_displaySeconds);

            return Padding(
              padding: AppInsets.page,
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          SizedBox(height: AppSpacing.xl),
                          // Big timer display
                          Text(
                            displayTime,
                            style: context.textStyles.displayLarge!,
                          ),
                          if (isActive) ...[
                            SizedBox(height: AppSpacing.sm),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: isRunning ? Colors.green : Colors.orange,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: AppSpacing.xs),
                                Text(
                                  isRunning ? 'Running' : 'Paused',
                                  style: context.textStyles.bodyLarge!.withColor(scheme.onSurface.withValues(alpha: 0.75)),
                                ),
                              ],
                            ),
                          ],
                          SizedBox(height: AppSpacing.xl),
                          // Play/Pause and Reset buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  if (isActive) {
                                    if (isRunning) {
                                      _pauseTimer();
                                    } else {
                                      _resumeTimer();
                                    }
                                  } else {
                                    _startTimer();
                                  }
                                },
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                                  child: Icon(
                                    isActive && isRunning ? Icons.pause : Icons.play_arrow,
                                    color: scheme.onPrimary,
                                    size: 36,
                                  ),
                                ),
                              ),
                              SizedBox(width: AppSpacing.lg),
                              GestureDetector(
                                onTap: _resetTimer,
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    color: Colors.transparent,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: scheme.primary, width: 2),
                                  ),
                                  child: Icon(Icons.refresh, color: scheme.primary, size: 32),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: AppSpacing.xl),
                          // Quick Time section
                          Text('Quick Time', style: context.textStyles.titleSmall),
                          SizedBox(height: AppSpacing.md),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _QuickTimeButton(label: '+30s', onTap: () => _addQuickTime(30)),
                              SizedBox(width: AppSpacing.sm),
                              _QuickTimeButton(label: '+1m', onTap: () => _addQuickTime(60)),
                              SizedBox(width: AppSpacing.sm),
                              _QuickTimeButton(label: '+2m', onTap: () => _addQuickTime(120)),
                              SizedBox(width: AppSpacing.sm),
                              _QuickTimeButton(label: '+5m', onTap: () => _addQuickTime(300)),
                            ],
                          ),
                          // Custom Time section - only show when timer is not active
                          if (!isActive) ...[
                            SizedBox(height: AppSpacing.xl),
                            Text('Set Custom Time', style: context.textStyles.titleMedium!.semiBold.withColor(scheme.primary)),
                            SizedBox(height: AppSpacing.md),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Column(
                                  children: [
                                    Text('Minutes', style: context.textStyles.bodySmall!.withColor(scheme.primary)),
                                    SizedBox(height: AppSpacing.xs),
                                    SizedBox(
                                      width: 70,
                                      child: TextField(
                                        controller: _minutesController,
                                        keyboardType: TextInputType.number,
                                        textAlign: TextAlign.center,
                                        style: context.textStyles.titleLarge!.withColor(scheme.primary),
                                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                        decoration: InputDecoration(
                                          hintText: '0',
                                          hintStyle: context.textStyles.titleLarge!.withColor(scheme.primary.withValues(alpha: 0.3)),
                                          contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.md),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(AppRadius.md),
                                            borderSide: BorderSide(color: scheme.primary, width: 2),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(AppRadius.md),
                                            borderSide: BorderSide(color: scheme.secondary, width: 2),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: EdgeInsets.only(top: AppSpacing.lg),
                                  child: Text(' : ', style: context.textStyles.headlineMedium!.bold.withColor(scheme.primary)),
                                ),
                                Column(
                                  children: [
                                    Text('Seconds', style: context.textStyles.bodySmall!.withColor(scheme.primary)),
                                    SizedBox(height: AppSpacing.xs),
                                    SizedBox(
                                      width: 70,
                                      child: TextField(
                                        controller: _secondsController,
                                        keyboardType: TextInputType.number,
                                        textAlign: TextAlign.center,
                                        style: context.textStyles.titleLarge!.withColor(scheme.primary),
                                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                        decoration: InputDecoration(
                                          hintText: '0',
                                          hintStyle: context.textStyles.titleLarge!.withColor(scheme.primary.withValues(alpha: 0.3)),
                                          contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.md),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(AppRadius.md),
                                            borderSide: BorderSide(color: scheme.primary, width: 2),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(AppRadius.md),
                                            borderSide: BorderSide(color: scheme.secondary, width: 2),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(height: AppSpacing.md),
                            // "Set" button to apply custom time to big timer
                            GestureDetector(
                              onTap: _applyCustomTime,
                              child: Container(
                                padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.sm),
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  borderRadius: BorderRadius.circular(AppRadius.md),
                                ),
                                child: Text('Set', style: context.textStyles.bodyLarge!.semiBold.withColor(scheme.onPrimary)),
                              ),
                            ),
                          ],
                          SizedBox(height: AppSpacing.lg),
                          RecentActivitySection(filterType: ActivityType.timer),
                          SizedBox(height: AppSpacing.xl),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _QuickTimeButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickTimeButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: scheme.primary, width: 2),
        ),
        child: Text(label, style: context.textStyles.bodyMedium!.semiBold.withColor(scheme.primary)),
      ),
    );
  }
}
