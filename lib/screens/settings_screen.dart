import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/providers/user_provider.dart';
import 'package:shuffleup/services/user_stats_service.dart';
import 'package:shuffleup/theme.dart';

/// Settings screen for app preferences.
///
/// Note: This screen is intentionally routed outside the bottom-nav shell.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  bool _isSameLocalDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  ({int diceRolledToday, int gamesTimedToday, int cardGamesPlayedToday, int scoresTrackedToday}) _computeCounters(UserStatsModel stats) {
    final now = DateTime.now();

    int diceRolledToday = 0;
    int gamesTimedToday = 0;
    int cardGamesPlayedToday = 0;
    int scoresTrackedToday = 0;

    bool sawCardsGameStartedToday = false;
    bool sawScoreGameStartedToday = false;
    bool sawCardsShuffleToday = false;
    bool sawScoreUpdateToday = false;

    for (final a in stats.recentActivities) {
      if (_isSameLocalDay(a.createdAt, now)) {
        if (a.type == ActivityType.diceRoll) {
          final raw = a.payload['diceCount'];
          final qty = raw is int ? raw : int.tryParse(raw?.toString() ?? '') ?? 1;
          diceRolledToday += qty;
        }

        if (a.type == ActivityType.timer) gamesTimedToday += 1;

        if (a.type == ActivityType.cardsGameStarted) {
          sawCardsGameStartedToday = true;
          cardGamesPlayedToday += 1;
        } else if (a.type == ActivityType.cardsShuffle) {
          sawCardsShuffleToday = true;
        }

        if (a.type == ActivityType.scoreGameStarted) {
          sawScoreGameStartedToday = true;
          scoresTrackedToday += 1;
        } else if (a.type == ActivityType.scoreUpdate) {
          sawScoreUpdateToday = true;
        }
      }
    }

    // Backward compatible fallback: if older logs don't have "game started" events,
    // show 1 if there was any activity of the legacy type today.
    if (!sawCardsGameStartedToday && sawCardsShuffleToday) cardGamesPlayedToday = 1;
    if (!sawScoreGameStartedToday && sawScoreUpdateToday) scoresTrackedToday = 1;

    return (
      diceRolledToday: diceRolledToday,
      gamesTimedToday: gamesTimedToday,
      cardGamesPlayedToday: cardGamesPlayedToday,
      scoresTrackedToday: scoresTrackedToday,
    );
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
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppInsets.page,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: AppSpacing.md),
              const _SectionHeader(title: 'Preferences'),
              SizedBox(height: AppSpacing.md),
              Selector<UserProvider, bool>(
                selector: (_, p) => p.soundEffectsEnabled,
                builder: (context, enabled, _) {
                  return _SettingTile(
                    icon: Icons.volume_up,
                    title: 'Sound Effects',
                    subtitle: 'Play dice and timer sounds',
                    value: enabled,
                    onChanged: (value) => context.read<UserProvider>().setSoundEffectsEnabled(value),
                  );
                },
              ),
              SizedBox(height: AppSpacing.sm),
              Selector<UserProvider, bool>(
                selector: (_, p) => p.hapticEnabled,
                builder: (context, enabled, _) {
                  return _SettingTile(
                    icon: Icons.vibration,
                    title: 'Haptic Feedback',
                    subtitle: 'Vibrate on interactions',
                    value: enabled,
                    onChanged: (value) => context.read<UserProvider>().setHapticEnabled(value),
                  );
                },
              ),
              SizedBox(height: AppSpacing.xl),
              const _SectionHeader(title: 'Stats'),
              SizedBox(height: AppSpacing.md),
              StreamBuilder<UserStatsModel>(
                stream: UserStatsService().streamStats(),
                builder: (context, snapshot) {
                  final stats = snapshot.data ?? UserStatsModel.empty();
                  final counters = _computeCounters(stats);

                  return Column(
                    children: [
                      _StatCard(icon: Icons.casino, label: 'Dice Rolled Today', value: counters.diceRolledToday.toString()),
                      SizedBox(height: AppSpacing.sm),
                      _StatCard(icon: Icons.timer, label: 'Games Timed Today', value: counters.gamesTimedToday.toString()),
                      SizedBox(height: AppSpacing.sm),
                      _StatCard(icon: Icons.scoreboard, label: 'Scores Tracked Today', value: counters.scoresTrackedToday.toString()),
                      SizedBox(height: AppSpacing.sm),
                      _StatCard(icon: Icons.style, label: 'Card Games Played Today', value: counters.cardGamesPlayedToday.toString()),
                    ],
                  );
                },
              ),
              SizedBox(height: AppSpacing.xl),
              const _SectionHeader(title: 'Legal'),
              SizedBox(height: AppSpacing.md),
              _LinkTile(
                icon: Icons.privacy_tip,
                title: 'Privacy Policy',
                onTap: () {
                  // TODO: Open privacy policy URL
                },
              ),
              SizedBox(height: AppSpacing.sm),
              _LinkTile(
                icon: Icons.description,
                title: 'Terms of Service',
                onTap: () {
                  // TODO: Open terms URL
                },
              ),
              SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: context.textStyles.titleSmall,
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingTile({required this.icon, required this.title, required this.subtitle, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppSpacing.paddingMd,
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.textStyles.bodyMedium),
                  Text(subtitle, style: context.textStyles.bodySmall),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatCard({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppSpacing.paddingMd,
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.secondary),
            SizedBox(width: AppSpacing.md),
            Expanded(child: Text(label, style: context.textStyles.bodyMedium)),
            Text(value, style: context.textStyles.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _LinkTile({required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: AppSpacing.paddingMd,
          child: Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
              SizedBox(width: AppSpacing.md),
              Expanded(child: Text(title, style: context.textStyles.bodyMedium)),
              Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
