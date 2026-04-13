import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/theme.dart';

/// Dice landing card for carousel preview
class DiceLandingCard extends StatelessWidget {
  const DiceLandingCard({super.key});

  static String _formatLastRollSubtitle(String resultSummary) {
    // Stored summary examples:
    // - "D6 → 4"
    // - "6x D12 → 2, 8, 8, 6, 3, 6 (Total: 33)"
    final multi = RegExp(r'^(\d+)x\s+(D\d+)\s+→\s+.*\(Total:\s*(\d+)\)\s*$');
    final multiMatch = multi.firstMatch(resultSummary);
    if (multiMatch != null) {
      final count = multiMatch.group(1) ?? '';
      final type = multiMatch.group(2) ?? '';
      final total = multiMatch.group(3) ?? '';
      return 'Last: $count× $type → Total $total';
    }

    final single = RegExp(r'^(D\d+)\s+→\s*(\d+)\s*$');
    final singleMatch = single.firstMatch(resultSummary);
    if (singleMatch != null) {
      final type = singleMatch.group(1) ?? '';
      final value = singleMatch.group(2) ?? '';
      return 'Last: 1× $type → Total $value';
    }

    return 'Last: ${resultSummary.replaceAll('x', '×')}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final session = context.watch<ActiveSessionProvider>().session;

    String? lastRollSubtitle;
    if (session.diceIsActive && session.diceLastResult.isNotEmpty) {
      lastRollSubtitle = _formatLastRollSubtitle(session.diceLastResult);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxH = constraints.hasBoundedHeight ? constraints.maxHeight : double.infinity;
        final bool compact = maxH.isFinite && maxH < 460;
        final bool veryCompact = maxH.isFinite && maxH < 430;

        const double imageSize = 120;
        final double topGap = compact ? AppSpacing.md : AppSpacing.lg;
        final double afterImageGap = compact ? AppSpacing.lg : AppSpacing.xl;
        final double beforeButtonGap = compact ? AppSpacing.lg : AppSpacing.xl;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: topGap),
            Container(
              padding: EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.xl)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.moduleTile),
                child: Image.asset('assets/images/Dice-Roller_3x.png', width: imageSize, height: imageSize, fit: BoxFit.contain),
              ),
            ),
            SizedBox(height: afterImageGap),
            Text('Dice Roller', style: context.textStyles.headlineMedium!.copyWith(fontSize: AppTypeScale.moduleTitle).bold.withColor(scheme.primary)),
            if (lastRollSubtitle != null) ...[
              SizedBox(height: AppSpacing.sm),
              Padding(
                padding: EdgeInsets.zero,
                child: Text(
                  lastRollSubtitle!,
                  style: context.textStyles.bodyMedium!.withColor(scheme.onSurface.withValues(alpha: 0.70)),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            SizedBox(height: AppSpacing.sm),
            Padding(
              padding: EdgeInsets.zero,
              child: Text(
                'Roll any polyhedral dice for your game',
                style: context.textStyles.bodyLarge!.withColor(scheme.onSurface.withValues(alpha: 0.75)),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: beforeButtonGap),
            Padding(
              padding: EdgeInsets.zero,
              child: SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: () => context.push('/dice'),
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppPrimaryCtaColors.forSession(isSessionActive: session.diceIsActive).background,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      boxShadow: AppShadows.button,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          size: 22,
                          color: AppPrimaryCtaColors.forSession(isSessionActive: session.diceIsActive).foreground,
                        ),
                        SizedBox(width: AppSpacing.sm),
                        Text(
                          session.diceIsActive ? 'Resume Dice Roller' : 'Start Dice Roller',
                          style: context.textStyles.titleMedium!.semiBold.withColor(AppPrimaryCtaColors.forSession(isSessionActive: session.diceIsActive).foreground),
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
