import 'package:flutter/material.dart';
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

/// Timer tool content (for carousel page)
class TimerToolContent extends StatefulWidget {
  const TimerToolContent({super.key});

  @override
  State<TimerToolContent> createState() => _TimerToolContentState();
}

class _TimerToolContentState extends State<TimerToolContent> {
  final AudioService _audioService = AudioService();
  final HapticService _hapticService = HapticService();
  final UserStatsService _statsService = UserStatsService();

  int _selectedMinutes = 5;
  int? _lastPlayedBeepAt;
  bool _timesUpNotified = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkTimerAlerts();
  }

  void _checkTimerAlerts() {
    final session = context.read<ActiveSessionProvider>().session;
    if (session.timerIsActive && session.timerIsRunning) {
      final seconds = session.timerRemainingSeconds;
      if (seconds == 10 && _lastPlayedBeepAt != 10) {
        _lastPlayedBeepAt = 10;
        _audioService.playTimerBeep();
        _hapticService.medium();
      }
    }
  }

  void _handleTimesUp() {
    if (!mounted) return;
    final session = context.read<ActiveSessionProvider>().session;
    final isTimesUp = session.timerIsActive && session.timerHasCompleted && session.timerRemainingSeconds <= 0;
    if (!isTimesUp || _timesUpNotified) return;

    _timesUpNotified = true;
    context.read<ActiveSessionProvider>().setTimerRunning(false);

    // Alarm sound is played centrally by ActiveSessionProvider on completion.
    _hapticService.heavy();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("Time's up!"),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(label: 'Reset', onPressed: _resetTimer),
      ),
    );
  }

  void _startTimer() {
    final provider = context.read<ActiveSessionProvider>();
    final seconds = _selectedMinutes * 60;
    provider.activateTimer(initialSeconds: seconds);
    _statsService.incrementGamesTimed(_selectedMinutes);
    _timesUpNotified = false;
    _hapticService.light();
  }

  void _pauseTimer() {
    context.read<ActiveSessionProvider>().setTimerRunning(false);
    _hapticService.light();
  }

  void _resumeTimer() {
    context.read<ActiveSessionProvider>().setTimerRunning(true);
    _timesUpNotified = false;
    _hapticService.light();
  }

  void _resetTimer() {
    context.read<ActiveSessionProvider>().endTimerSession();
    _lastPlayedBeepAt = null;
    _timesUpNotified = false;
    _hapticService.light();
  }

  void _addTime(int seconds) {
    context.read<ActiveSessionProvider>().addTimerSeconds(seconds);
    _timesUpNotified = false;
    _hapticService.light();
  }

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Consumer<ActiveSessionProvider>(
      builder: (context, provider, _) {
        final session = provider.session;
        final isActive = session.timerIsActive;
        final isRunning = session.timerIsRunning;
        final remainingSeconds = session.timerRemainingSeconds;

        debugPrint('🔵 TimerToolContent: isActive=$isActive, isRunning=$isRunning, remainingSeconds=$remainingSeconds');

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _checkTimerAlerts();
          _handleTimesUp();
        });

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Game Timer', style: context.textStyles.headlineSmall!.bold.withColor(scheme.primary)),
            SizedBox(height: AppSpacing.lg),
            if (!isActive) ...[
              Text('Select Duration', style: context.textStyles.titleMedium!.semiBold.withColor(scheme.primary)),
              SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [1, 3, 5, 10, 15, 30].map((minutes) {
                  final isSelected = _selectedMinutes == minutes;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedMinutes = minutes);
                      _hapticService.light();
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: isSelected ? scheme.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: scheme.primary, width: 2),
                      ),
                      child: Text(
                        '$minutes min',
                        style: context.textStyles.bodyMedium!.semiBold.withColor(isSelected ? scheme.onPrimary : scheme.primary),
                      ),
                    ),
                  );
                }).toList(),
              ),
              SizedBox(height: AppSpacing.xl),
            ],
            Text(
              _formatTime(isActive ? remainingSeconds : _selectedMinutes * 60),
              style: context.textStyles.displayLarge!.bold.withColor(scheme.primary),
            ),
            SizedBox(height: AppSpacing.lg),
            if (isActive) ...[
              LinearProgressIndicator(
                value: remainingSeconds / (_selectedMinutes * 60).clamp(1, double.infinity),
                minHeight: 8,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                backgroundColor: scheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(scheme.secondary),
              ),
              SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  _QuickTimeChip(label: '+30s', onTap: () => _addTime(30)),
                  _QuickTimeChip(label: '+1m', onTap: () => _addTime(60)),
                  _QuickTimeChip(label: '+2m', onTap: () => _addTime(120)),
                  _QuickTimeChip(label: '+5m', onTap: () => _addTime(300)),
                ],
              ),
            ],
            SizedBox(height: AppSpacing.xl),
            if (isActive)
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _resetTimer,
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          border: Border.all(color: scheme.secondary, width: 2),
                        ),
                        child: Center(child: Text('Reset', style: context.textStyles.titleMedium!.semiBold.withColor(scheme.secondary))),
                      ),
                    ),
                  ),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: GestureDetector(
                      onTap: isRunning ? _pauseTimer : _resumeTimer,
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                        decoration: BoxDecoration(
                          color: scheme.secondary,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          boxShadow: [
                            BoxShadow(color: scheme.shadow.withValues(alpha: 0.12), blurRadius: 14, offset: const Offset(0, 8)),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            isRunning ? 'Pause' : 'Resume',
                            style: context.textStyles.titleMedium!.semiBold.withColor(scheme.onSecondary),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: _startTimer,
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: scheme.secondary,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: [
                        BoxShadow(color: scheme.shadow.withValues(alpha: 0.12), blurRadius: 14, offset: const Offset(0, 8)),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.access_time, size: 20, color: scheme.onSecondary),
                        SizedBox(width: AppSpacing.sm),
                        Text('Start Timer', style: context.textStyles.titleMedium!.semiBold.withColor(scheme.onSecondary)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QuickTimeChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickTimeChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: scheme.outline.withValues(alpha: 0.3)),
        ),
        child: Text(label, style: context.textStyles.bodySmall!.semiBold.withColor(scheme.primary)),
      ),
    );
  }
}

/// Game timer screen
class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  final AudioService _audioService = AudioService();
  final HapticService _hapticService = HapticService();
  final UserStatsService _statsService = UserStatsService();

  int _selectedMinutes = 5;
  int? _lastPlayedBeepAt;
  bool _timesUpNotified = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkTimerAlerts();
  }

  void _checkTimerAlerts() {
    final session = context.read<ActiveSessionProvider>().session;
    if (session.timerIsActive && session.timerIsRunning) {
      final seconds = session.timerRemainingSeconds;
      if (seconds == 10 && _lastPlayedBeepAt != 10) {
        _lastPlayedBeepAt = 10;
        _audioService.playTimerBeep();
        _hapticService.medium();
      }
    }
  }

  void _handleTimesUp() {
    if (!mounted) return;
    final session = context.read<ActiveSessionProvider>().session;
    final isTimesUp = session.timerIsActive && session.timerHasCompleted && session.timerRemainingSeconds <= 0;
    if (!isTimesUp || _timesUpNotified) return;

    _timesUpNotified = true;
    context.read<ActiveSessionProvider>().setTimerRunning(false);

    // Alarm sound is played centrally by ActiveSessionProvider on completion.
    _hapticService.heavy();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("Time's up!"),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(label: 'Reset', onPressed: _resetTimer),
      ),
    );
  }

  void _startTimer() {
    final provider = context.read<ActiveSessionProvider>();
    final seconds = _selectedMinutes * 60;
    provider.activateTimer(initialSeconds: seconds);
    _statsService.incrementGamesTimed(_selectedMinutes);
    _timesUpNotified = false;
    _hapticService.light();
  }

  void _pauseTimer() {
    context.read<ActiveSessionProvider>().setTimerRunning(false);
    _hapticService.light();
  }

  void _resumeTimer() {
    context.read<ActiveSessionProvider>().setTimerRunning(true);
    _timesUpNotified = false;
    _hapticService.light();
  }

  void _resetTimer() {
    context.read<ActiveSessionProvider>().endTimerSession();
    _lastPlayedBeepAt = null;
    _timesUpNotified = false;
    _hapticService.light();
  }

  void _addTime(int seconds) {
    context.read<ActiveSessionProvider>().addTimerSeconds(seconds);
    _timesUpNotified = false;
    _hapticService.light();
  }

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: Container(
            margin: EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onPrimary, size: 22),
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

            WidgetsBinding.instance.addPostFrameCallback((_) {
              _checkTimerAlerts();
              _handleTimesUp();
            });

            debugPrint('🟢 TimerScreen: isActive=$isActive, isRunning=$isRunning, remainingSeconds=$remainingSeconds');

            return SingleChildScrollView(
              padding: AppInsets.page,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isActive) ...[
                    SizedBox(height: AppSpacing.xl),
                    Text('Select Duration', style: context.textStyles.titleSmall),
                    SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [1, 3, 5, 10, 15, 30].map((minutes) {
                        final isSelected = _selectedMinutes == minutes;
                        return FilterChip(
                          label: Text('$minutes min'),
                          selected: isSelected,
                          onSelected: (_) {
                            setState(() => _selectedMinutes = minutes);
                            _hapticService.light();
                          },
                          selectedColor: Theme.of(context).colorScheme.primaryContainer,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Theme.of(context).colorScheme.onPrimaryContainer
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  SizedBox(height: AppSpacing.xl),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _formatTime(isActive ? remainingSeconds : _selectedMinutes * 60),
                          style: context.textStyles.displayLarge!.bold.withColor(Theme.of(context).colorScheme.primary),
                        ),
                        SizedBox(height: AppSpacing.lg),
                        if (isActive) ...[
                          SizedBox(
                            width: double.infinity,
                            child: LinearProgressIndicator(
                              value: remainingSeconds / (_selectedMinutes * 60).clamp(1, double.infinity),
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                          ),
                          SizedBox(height: AppSpacing.lg),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              ActionChip(label: const Text('+30s'), onPressed: () => _addTime(30)),
                              ActionChip(label: const Text('+1m'), onPressed: () => _addTime(60)),
                              ActionChip(label: const Text('+2m'), onPressed: () => _addTime(120)),
                              ActionChip(label: const Text('+5m'), onPressed: () => _addTime(300)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: AppSpacing.xl),
                  if (isActive)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _resetTimer,
                            style: OutlinedButton.styleFrom(padding: AppSpacing.verticalLg),
                            child: const Text('Reset'),
                          ),
                        ),
                        SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: FilledButton(
                            onPressed: isRunning ? _pauseTimer : _resumeTimer,
                            style: FilledButton.styleFrom(padding: AppSpacing.verticalLg),
                            child: Text(isRunning ? 'Pause' : 'Resume'),
                          ),
                        ),
                      ],
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _startTimer,
                        style: FilledButton.styleFrom(padding: AppSpacing.verticalLg),
                        child: const Text('⏱️ Start Timer'),
                      ),
                    ),
                  SizedBox(height: AppSpacing.xl),
                  const RecentActivitySection(maxItems: 5, filterType: ActivityType.timer),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
