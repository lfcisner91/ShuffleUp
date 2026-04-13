import 'package:flutter/material.dart';
import 'package:shuffleup/services/user_stats_service.dart';
import 'package:shuffleup/theme.dart';

/// A reusable Recent Activity section that renders a compact, modern list
/// matching the Home screenshot style.
///
/// - [maxItems]: number of items to display.
/// - [filterType]: optionally filter by a single [ActivityType].
class RecentActivitySection extends StatelessWidget {
  final int maxItems;
  final ActivityType? filterType;

  const RecentActivitySection({super.key, this.maxItems = 3, this.filterType});

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inSeconds < 60) return 'just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes} min ago';
    if (difference.inHours < 24) {
      final hours = difference.inHours;
      return '$hours hour${hours == 1 ? '' : 's'} ago';
    }
    final days = difference.inDays;
    return '$days day${days == 1 ? '' : 's'} ago';
  }

  IconData _iconFor(ActivityType type) {
    switch (type) {
      case ActivityType.diceRoll:
        return Icons.casino;
      case ActivityType.timer:
        return Icons.access_time;
      case ActivityType.scoreUpdate:
        return Icons.emoji_events;
      case ActivityType.scoreGameStarted:
        return Icons.flag;
      case ActivityType.cardsShuffle:
        return Icons.style;
      case ActivityType.cardsGameStarted:
        return Icons.style;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statsService = UserStatsService();
    final scheme = context.colors;

    final iconBg = scheme.surfaceContainerHighest;
    final iconInk = scheme.primary.withValues(alpha: 0.65);

    return StreamBuilder<UserStatsModel>(
      stream: statsService.streamStats(),
      builder: (context, snapshot) {
        final stats = snapshot.data ?? UserStatsModel.empty();
        final all = filterType == null ? stats.recentActivities : stats.recentActivities.where((a) => a.type == filterType).toList();
        final activities = all.take(maxItems).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recent Activity', style: context.textStyles.titleSmall),
            SizedBox(height: AppSpacing.sm),
            if (activities.isEmpty)
              Padding(
                padding: EdgeInsets.only(top: AppSpacing.xs),
                child: Text('No recent activity', style: context.textStyles.bodySmall),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: activities.length,
                separatorBuilder: (context, index) => SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  final activity = activities[index];
                  return Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(AppRadius.moduleTile)),
                        child: Center(child: Icon(_iconFor(activity.type), size: 20, color: iconInk)),
                      ),
                      SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(activity.displayText, style: context.textStyles.bodyMedium),
                      ),
                      SizedBox(width: AppSpacing.md),
                      Text(_formatTimestamp(activity.createdAt), style: context.textStyles.bodySmall),
                    ],
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
