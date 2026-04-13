import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/theme.dart';

/// Timer landing card for carousel preview
class TimerLandingCard extends StatelessWidget {
  const TimerLandingCard({super.key});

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

        debugPrint('🟡 TimerLandingCard: isActive=$isActive, isRunning=$isRunning, remainingSeconds=$remainingSeconds');

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: 120,
              height: 120,
              child: Center(
                child: Image.asset('assets/images/Timer_3x.png', width: 120, height: 120, fit: BoxFit.contain),
              ),
            ),
            SizedBox(height: AppSpacing.xl),
            Text('Game Timer', style: context.textStyles.headlineMedium!.copyWith(fontSize: AppTypeScale.moduleTitle).bold.withColor(scheme.primary)),
            SizedBox(height: AppSpacing.sm),
            if (isActive) ...[
              // Live countdown display
              Text(
                _formatTime(remainingSeconds),
                style: context.textStyles.displayMedium!.bold.withColor(scheme.secondary),
              ),
              SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isRunning ? Colors.green : Colors.orange,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: AppSpacing.xs),
                  Text(
                    isRunning ? 'Running' : 'Paused',
                    style: context.textStyles.bodyMedium!.withColor(scheme.onSurface.withValues(alpha: 0.75)),
                  ),
                ],
              ),
            ] else
              Padding(
                padding: EdgeInsets.zero,
                child: Text(
                  'Keep track of turns, rounds, and game time',
                  style: context.textStyles.bodyLarge!.withColor(scheme.onSurface.withValues(alpha: 0.75)),
                  textAlign: TextAlign.center,
                ),
              ),
            SizedBox(height: AppSpacing.xl),
            Padding(
              padding: EdgeInsets.zero,
              child: SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: () => context.push('/timer'),
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppPrimaryCtaColors.forSession(isSessionActive: isActive).background,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      boxShadow: AppShadows.button,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isActive ? Icons.open_in_new_rounded : Icons.play_arrow_rounded,
                          size: 22,
                          color: AppPrimaryCtaColors.forSession(isSessionActive: isActive).foreground,
                        ),
                        SizedBox(width: AppSpacing.sm),
                        Text(
                          isActive ? 'Go to Timer' : 'Start Timer',
                          style: context.textStyles.titleMedium!.semiBold.withColor(AppPrimaryCtaColors.forSession(isSessionActive: isActive).foreground),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: AppSpacing.sm),
          ],
        );
      },
    );
  }
}
