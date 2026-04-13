import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/theme.dart';

/// Score landing card for carousel preview
class ScoreLandingCard extends StatelessWidget {
  const ScoreLandingCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final isActive = context.watch<ActiveSessionProvider>().session.scoreIsActive;
    const double imageSize = 120;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: AppSpacing.lg),
        SizedBox(
          width: imageSize,
          height: imageSize,
          child: Center(
            child: Image.asset(
              'assets/images/Score-keeper-new_3x.png',
              width: imageSize,
              height: imageSize,
              fit: BoxFit.contain,
            ),
          ),
        ),
        SizedBox(height: AppSpacing.xl),
        Text('Score Keeper', style: context.textStyles.headlineMedium!.copyWith(fontSize: AppTypeScale.moduleTitle).bold.withColor(scheme.primary)),
        SizedBox(height: AppSpacing.sm),
        Padding(
          padding: EdgeInsets.zero,
          child: Text(
            isActive
                ? 'You have an active game in progress'
                : 'Track points and manage game scores for all players',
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
              onTap: () => context.push('/score'),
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
                      isActive ? Icons.play_circle_outline_rounded : Icons.play_arrow_rounded,
                      size: 22,
                      color: AppPrimaryCtaColors.forSession(isSessionActive: isActive).foreground,
                    ),
                    SizedBox(width: AppSpacing.sm),
                    Text(
                      isActive ? 'Resume Game' : 'Start Score Keeper',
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
  }
}
