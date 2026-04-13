import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/models/active_session_model.dart';
import 'package:shuffleup/models/game_model.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/services/audio_service.dart';
import 'package:shuffleup/services/game_service.dart';
import 'package:shuffleup/services/haptic_service.dart';
import 'package:shuffleup/services/user_stats_service.dart';
import 'package:shuffleup/models/active_session_model.dart';
import 'package:shuffleup/theme.dart';
import 'package:shuffleup/widgets/active_tools_widgets.dart';

/// Score tracker tool content (used by [ScoreFullScreen]).
/// 
/// This widget reads and writes score data from/to the [ActiveSessionProvider]
/// so that game state persists across navigation.
class ScoreToolContent extends StatefulWidget {
  const ScoreToolContent({super.key});

  @override
  State<ScoreToolContent> createState() => _ScoreToolContentState();
}

class _ScoreToolContentState extends State<ScoreToolContent> {
  final AudioService _audioService = AudioService();
  final HapticService _hapticService = HapticService();

  bool _isWinnerDialogShowing = false;
  String? _celebratedWinnerKey;

  ActiveSessionProvider get _provider => context.read<ActiveSessionProvider>();

  Future<void> _showAddOrEditPlayerSheet({int? existingPlayerIndex}) async {
    final provider = _provider;
    final existingPlayer = existingPlayerIndex != null ? provider.scorePlayers[existingPlayerIndex] : null;
    final scheme = context.colors;
    final controller = TextEditingController(text: existingPlayer?.name ?? '');

    final String? result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: scheme.surface,
      builder: (context) {
        final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.lg + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(existingPlayer == null ? 'Add Player' : 'Edit Player', style: context.textStyles.titleSmall),
              SizedBox(height: AppSpacing.md),
              TextField(
                controller: controller,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(hintText: 'Player name'),
                onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
              ),
              SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(controller.text.trim()),
                      child: Text(existingPlayer == null ? 'Add' : 'Save'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    if (!mounted) return;
    final name = (result ?? '').trim();
    if (name.isEmpty) return;

    if (existingPlayerIndex == null) {
      provider.addScorePlayer(name);
    } else {
      provider.updateScorePlayerName(existingPlayerIndex, name);
    }
    _hapticService.light();
  }

  Future<void> _showSetWinningScoreModal() async {
    final provider = _provider;
    final scheme = context.colors;
    final controller = TextEditingController(text: provider.scoreTargetScore?.toString() ?? '');

    final int? result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: scheme.surface,
      builder: (context) {
        final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.lg + bottomInset),
          child: _SetWinningScoreSheetContent(
            controller: controller,
            onCancel: () => Navigator.of(context).pop(),
            onSet: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed == null || parsed <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid winning score')));
                return;
              }
              Navigator.of(context).pop(parsed);
            },
            onPreset: (value) => controller.text = value.toString(),
          ),
        );
      },
    );

    if (!mounted) return;
    if (result == null) return;

    provider.setScoreTargetScore(result);
    _hapticService.medium();
  }

  void _updateScore(int playerIndex, int delta) {
    final provider = _provider;
    if (playerIndex < 0 || playerIndex >= provider.scorePlayers.length) return;

    final playerName = provider.scorePlayers[playerIndex].name;
    final oldScore = provider.scorePlayers[playerIndex].score;
    final newScore = (oldScore + delta).clamp(0, 9999);

    provider.updateScorePlayerScore(playerIndex, delta);

    _maybeCelebrateWinner(playerName: playerName, newScore: newScore);

    _hapticService.light();
    _audioService.playScoreUpdate();
  }

  void _deletePlayer(int playerIndex) {
    _provider.deleteScorePlayer(playerIndex);
    _hapticService.light();
  }

  Future<void> _confirmResetAllScores() async {
    if (_provider.scorePlayers.isEmpty) return;
    
    final confirmed = await _showConfirmDialog(
      title: 'Reset All Scores?',
      content: 'All player scores will be reset to zero.',
      confirmText: 'Reset',
    );
    
    if (!mounted || !confirmed) return;
    
    _provider.resetAllScores();
    _hapticService.medium();
  }

  Future<void> _confirmNewGame() async {
    if (_provider.scorePlayers.isEmpty) {
      _newGame();
      return;
    }
    
    final confirmed = await _showConfirmDialog(
      title: 'Start a New Game?',
      content: 'Current scores will be cleared.',
      confirmText: 'New Game',
    );
    
    if (!mounted || !confirmed) return;
    _newGame();
  }

  Future<bool> _showConfirmDialog({
    required String title,
    required String content,
    required String confirmText,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmText),
          ),
        ],
      ),
    );
    
    return result ?? false;
  }

  void _newGame() {
    _celebratedWinnerKey = null;
    _provider.endScoreSession();
    _hapticService.medium();
  }

  Future<void> _maybeCelebrateWinner({required String playerName, required int newScore}) async {
    final target = _provider.scoreTargetScore;
    if (!mounted || target == null) return;
    if (newScore < target) return;

    final key = '$playerName|$target';
    if (_celebratedWinnerKey == key) return;
    if (_isWinnerDialogShowing) return;

    _isWinnerDialogShowing = true;
    _celebratedWinnerKey = key;

    try {
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierLabel: 'Winner Celebration',
        barrierColor: Colors.black.withValues(alpha: 0.65),
        pageBuilder: (context, _, __) => _WinnerCelebrationDialog(
          playerName: playerName,
          targetScore: target,
          onNewGame: () {
            context.pop();
            _newGame();
          },
          onKeepPlaying: () => context.pop(),
        ),
        transitionDuration: const Duration(milliseconds: 220),
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(scale: Tween<double>(begin: 0.96, end: 1).animate(curved), child: child),
          );
        },
      );
    } catch (e) {
      debugPrint('Winner celebration dialog failed: $e');
    } finally {
      _isWinnerDialogShowing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    
    // Watch provider for reactive updates
    final session = context.watch<ActiveSessionProvider>();
    final players = session.scorePlayers;
    final targetScore = session.scoreTargetScore;
    final activity = session.scoreActivity;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TargetScoreBanner(
          targetScore: targetScore,
          onSetTarget: _showSetWinningScoreModal,
        ),
        SizedBox(height: AppSpacing.lg),
        if (players.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(
              child: Text(
                'Add players to start tracking scores',
                style: context.textStyles.bodyMedium!.withColor(scheme.onSurface.withValues(alpha: 0.65)),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          _PlayerListFromProvider(
            players: players,
            onEditIndex: (idx) => _showAddOrEditPlayerSheet(existingPlayerIndex: idx),
            onIncrementIndex: (idx) => _updateScore(idx, 1),
            onDecrementIndex: (idx) => _updateScore(idx, -1),
            onDeleteIndex: _deletePlayer,
          ),
        SizedBox(height: AppSpacing.md),
        DashedAddButton(
          label: 'Add Player',
          onTap: () => _showAddOrEditPlayerSheet(),
        ),
        SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: players.isEmpty ? null : _confirmResetAllScores,
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                child: const Text('Reset All'),
              ),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: FilledButton(
                onPressed: players.isEmpty ? null : _confirmNewGame,
                child: const Text('New Game'),
              ),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.xl),
        ActivityLogSectionFromProvider(entries: activity),
      ],
    );
  }
}

// ScoreActivityAction is now defined in active_session_model.dart

class TargetScoreBanner extends StatelessWidget {
  final int? targetScore;
  final VoidCallback onSetTarget;

  const TargetScoreBanner({super.key, required this.targetScore, required this.onSetTarget});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final String label = targetScore == null ? 'No Target Set' : 'Target: $targetScore';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: scheme.outline.withValues(alpha: 0.25), width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.flag_outlined, color: scheme.onSurface.withValues(alpha: 0.7)),
          SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(label, style: context.textStyles.bodyLarge!.withColor(scheme.onSurface.withValues(alpha: 0.8)).semiBold)),
          OutlinedButton(
            onPressed: onSetTarget,
            child: const Text('Set Target'),
          ),
        ],
      ),
    );
  }
}

/// Player list that works with provider data and indexes
class _PlayerListFromProvider extends StatelessWidget {
  final List<ScorePlayerData> players;
  final ValueChanged<int> onEditIndex;
  final ValueChanged<int> onIncrementIndex;
  final ValueChanged<int> onDecrementIndex;
  final ValueChanged<int> onDeleteIndex;

  const _PlayerListFromProvider({
    required this.players,
    required this.onEditIndex,
    required this.onIncrementIndex,
    required this.onDecrementIndex,
    required this.onDeleteIndex,
  });

  @override
  Widget build(BuildContext context) {
    // Create a list of (originalIndex, player) pairs for sorting
    final indexed = players.asMap().entries.toList();
    indexed.sort((a, b) => b.value.score.compareTo(a.value.score));

    return ListView.separated(
      itemCount: indexed.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      separatorBuilder: (context, index) => SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, sortedIndex) {
        final entry = indexed[sortedIndex];
        final originalIndex = entry.key;
        final player = entry.value;

        return Dismissible(
          key: ValueKey('player_${player.name}_$originalIndex'),
          direction: DismissDirection.endToStart,
          background: const SizedBox.shrink(),
          secondaryBackground: const _DeleteSwipeBackground(),
          onDismissed: (_) => onDeleteIndex(originalIndex),
          child: PlayerScoreRowFromProvider(
            player: player,
            onEdit: () => onEditIndex(originalIndex),
            onIncrement: () => onIncrementIndex(originalIndex),
            onDecrement: () => onDecrementIndex(originalIndex),
          ),
        );
      },
    );
  }
}

/// Player row that works with provider data
class PlayerScoreRowFromProvider extends StatelessWidget {
  final ScorePlayerData player;
  final VoidCallback onEdit;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const PlayerScoreRowFromProvider({super.key, required this.player, required this.onEdit, required this.onIncrement, required this.onDecrement});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: scheme.outline.withValues(alpha: 0.25), width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    player.name,
                    style: context.textStyles.titleMedium!.semiBold.withColor(scheme.onSurface),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: AppSpacing.sm),
                InkWell(
                  onTap: onEdit,
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.xs),
                    child: Icon(Icons.edit, size: 18, color: scheme.onSurface.withValues(alpha: 0.6)),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 64,
            child: Text(
              player.score.toString(),
              style: context.textStyles.titleSmall,
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          _ScoreStepper(onDecrement: onDecrement, onIncrement: onIncrement),
        ],
      ),
    );
  }
}

class _ScoreStepper extends StatelessWidget {
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _ScoreStepper({required this.onDecrement, required this.onIncrement});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 44,
          height: 44,
          child: OutlinedButton(
            onPressed: onDecrement,
            style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
            child: Icon(Icons.remove, color: scheme.onSurface),
          ),
        ),
        SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 44,
          height: 44,
          child: FilledButton(
            onPressed: onIncrement,
            style: FilledButton.styleFrom(padding: EdgeInsets.zero),
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}

class _DeleteSwipeBackground extends StatelessWidget {
  const _DeleteSwipeBackground();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Container(
      alignment: Alignment.centerRight,
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.error,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Text('Delete', style: context.textStyles.titleMedium!.bold.withColor(scheme.onError)),
    );
  }
}

class DashedAddButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const DashedAddButton({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return InkWell(
      onTap: onTap,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: DashedBorderContainer(
        borderColor: scheme.outline.withValues(alpha: 0.55),
        borderRadius: AppRadius.lg,
        dashLength: 7,
        gapLength: 5,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add, color: scheme.onSurface.withValues(alpha: 0.8)),
              SizedBox(width: AppSpacing.sm),
              Text(label, style: context.textStyles.titleMedium!.semiBold.withColor(scheme.onSurface.withValues(alpha: 0.85))),
            ],
          ),
        ),
      ),
    );
  }
}

class DashedBorderContainer extends StatelessWidget {
  final Widget child;
  final Color borderColor;
  final double borderRadius;
  final double dashLength;
  final double gapLength;
  final double strokeWidth;

  const DashedBorderContainer({super.key, required this.child, required this.borderColor, required this.borderRadius, required this.dashLength, required this.gapLength, this.strokeWidth = 1.5});

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _DashedBorderPainter(
          color: borderColor,
          radius: borderRadius,
          dashLength: dashLength,
          gapLength: gapLength,
          strokeWidth: strokeWidth,
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(borderRadius), child: child),
      );
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double dashLength;
  final double gapLength;
  final double strokeWidth;

  _DashedBorderPainter({required this.color, required this.radius, required this.dashLength, required this.gapLength, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final rrect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final metric = metrics.first;
    double distance = 0;
    while (distance < metric.length) {
      final next = distance + dashLength;
      final extract = metric.extractPath(distance, next.clamp(0, metric.length));
      canvas.drawPath(extract, paint);
      distance = next + gapLength;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) => oldDelegate.color != color || oldDelegate.radius != radius || oldDelegate.dashLength != dashLength || oldDelegate.gapLength != gapLength || oldDelegate.strokeWidth != strokeWidth;
}

/// Activity log section that works with provider data
class ActivityLogSectionFromProvider extends StatelessWidget {
  final List<ScoreActivityData> entries;

  const ActivityLogSectionFromProvider({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final visibleEntries = entries.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Activity Log', style: context.textStyles.titleMedium!.semiBold.withColor(scheme.onSurface)),
        SizedBox(height: AppSpacing.md),
        if (visibleEntries.isEmpty)
          Text(
            'No activity yet',
            style: context.textStyles.bodyMedium!.withColor(scheme.onSurface.withValues(alpha: 0.65)),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: visibleEntries.length,
            separatorBuilder: (context, index) => Divider(height: AppSpacing.lg, thickness: 1, color: scheme.outline.withValues(alpha: 0.40)),
            itemBuilder: (context, index) => ActivityLogRowFromProvider(entry: visibleEntries[index]),
          ),
      ],
    );
  }
}

/// Activity log row that works with provider data
class ActivityLogRowFromProvider extends StatelessWidget {
  final ScoreActivityData entry;

  const ActivityLogRowFromProvider({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    final String leftText = switch (entry.action) {
      ScoreActivityAction.scoreChange => '${entry.playerName} ${entry.delta >= 0 ? '+' : ''}${entry.delta} points',
      ScoreActivityAction.resetAll => 'Reset all scores',
      ScoreActivityAction.deletedPlayer => 'Deleted ${entry.playerName}',
    };

    return Row(
      children: [
        Expanded(child: Text(leftText, style: context.textStyles.bodyLarge!.withColor(scheme.onSurface))),
        SizedBox(width: AppSpacing.md),
        Text(_formatRelativeTime(entry.timestamp), style: context.textStyles.bodyMedium!.withColor(scheme.onSurface.withValues(alpha: 0.6))),
      ],
    );
  }

  static String _formatRelativeTime(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inSeconds < 45) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    return '${diff.inDays} d ago';
  }
}

class _WinnerCelebrationDialog extends StatefulWidget {
  final String playerName;
  final int targetScore;
  final VoidCallback onNewGame;
  final VoidCallback onKeepPlaying;

  const _WinnerCelebrationDialog({required this.playerName, required this.targetScore, required this.onNewGame, required this.onKeepPlaying});

  @override
  State<_WinnerCelebrationDialog> createState() => _WinnerCelebrationDialogState();
}

class _WinnerCelebrationDialogState extends State<_WinnerCelebrationDialog> with TickerProviderStateMixin {
  final AudioService _audioService = AudioService();
  late final ConfettiController _confettiController;
  late final AnimationController _trophyController;
  late final Animation<double> _trophyScale;
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(milliseconds: 800));
    _trophyController = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _trophyScale = Tween<double>(begin: 0.5, end: 1.0).animate(CurvedAnimation(parent: _trophyController, curve: Curves.elasticOut));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _trophyController.forward();
      _confettiController.play();
      _audioService.playScoreWin();
    });
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _trophyController.dispose();
    super.dispose();
  }

  Path _particlePath(Size size) {
    final isCircle = _random.nextBool();
    if (isCircle) {
      final r = min(size.width, size.height) / 2;
      return Path()..addOval(Rect.fromCircle(center: Offset(size.width / 2, size.height / 2), radius: r));
    }

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    return Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(min(size.width, size.height) * 0.2)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Stack(
              children: [
                Container(
                  margin: EdgeInsets.all(AppSpacing.xl),
                  padding: EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    border: Border.all(color: scheme.outline.withValues(alpha: 0.25), width: 1.5),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ScaleTransition(
                        scale: _trophyScale,
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Icon(Icons.emoji_events_rounded, size: 40, color: scheme.onPrimaryContainer),
                        ),
                      ),
                      SizedBox(height: AppSpacing.lg),
                      Text(
                        '${widget.playerName} Wins!',
                        style: context.textStyles.headlineSmall!.bold.withColor(scheme.onSurface),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: AppSpacing.sm),
                      Text(
                        'Reached ${widget.targetScore} points',
                        style: context.textStyles.bodyLarge!.withColor(scheme.onSurface.withValues(alpha: 0.7)),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: AppSpacing.xl),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isNarrow = constraints.maxWidth < 360;
                          final newGameButton = FilledButton(onPressed: widget.onNewGame, child: const Text('New Game'));
                          final keepPlayingButton = OutlinedButton(onPressed: widget.onKeepPlaying, child: const Text('Keep Playing'));

                          if (isNarrow) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(height: 48, child: newGameButton),
                                SizedBox(height: AppSpacing.md),
                                SizedBox(height: 48, child: keepPlayingButton),
                              ],
                            );
                          }

                          return Row(
                            children: [
                              Expanded(child: SizedBox(height: 48, child: newGameButton)),
                              SizedBox(width: AppSpacing.md),
                              Expanded(child: SizedBox(height: 48, child: keepPlayingButton)),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: ConfettiWidget(
                        confettiController: _confettiController,
                        blastDirection: -pi / 2,
                        blastDirectionality: BlastDirectionality.directional,
                        emissionFrequency: 1.0,
                        numberOfParticles: 30,
                        maxBlastForce: 25,
                        minBlastForce: 15,
                        gravity: 0.9,
                        minimumSize: const Size(5, 5),
                        maximumSize: const Size(12, 12),
                        shouldLoop: false,
                        colors: AppColorTokens.confettiColors,
                        createParticlePath: _particlePath,
                      ),
                    ),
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

class _SetWinningScoreSheetContent extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onCancel;
  final VoidCallback onSet;
  final ValueChanged<int> onPreset;

  const _SetWinningScoreSheetContent({required this.controller, required this.onCancel, required this.onSet, required this.onPreset});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Set Winning Score', style: context.textStyles.titleSmall),
        SizedBox(height: AppSpacing.md),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'Winning score'),
        ),
        SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [10, 25, 50, 100].map((v) => OutlinedButton(onPressed: () => onPreset(v), child: Text(v.toString()))).toList(),
        ),
        SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(child: OutlinedButton(onPressed: onCancel, child: const Text('Cancel'))),
            SizedBox(width: AppSpacing.md),
            Expanded(child: FilledButton(onPressed: onSet, child: const Text('Set'))),
          ],
        ),
        if (kDebugMode) ...[
          SizedBox(height: AppSpacing.md),
          Text('Tip: swipe a player left to delete', style: context.textStyles.bodySmall!.withColor(scheme.onSurface.withValues(alpha: 0.5))),
        ],
      ],
    );
  }
}

/// Score tracker screen
class ScoreScreen extends StatefulWidget {
  const ScoreScreen({super.key});

  @override
  State<ScoreScreen> createState() => _ScoreScreenState();
}

class _ScoreScreenState extends State<ScoreScreen> {
  final GameService _gameService = GameService();
  final AudioService _audioService = AudioService();
  final HapticService _hapticService = HapticService();
  final UserStatsService _statsService = UserStatsService();
  final TextEditingController _playerNameController = TextEditingController();

  List<PlayerScore> _players = [];
  int? _targetScore;
  bool _hasStarted = false;

  @override
  void dispose() {
    _playerNameController.dispose();
    super.dispose();
  }

  void _addPlayer() {
    if (_playerNameController.text.trim().isEmpty) return;

    setState(() {
      _players.add(PlayerScore(name: _playerNameController.text.trim(), score: 0));
      _playerNameController.clear();
    });
    _hapticService.light();
  }

  void _removePlayer(int index) {
    setState(() => _players.removeAt(index));
    _hapticService.light();
  }

  void _updateScore(int index, int delta) {
    setState(() {
      final newScore = (_players[index].score + delta).clamp(0, 9999);
      _players[index] = _players[index].copyWith(score: newScore);
    });
    _hapticService.light();
    _audioService.playScoreUpdate();
  }

  Future<void> _saveGame() async {
    if (_players.isEmpty) return;

    try {
      await _statsService.incrementScoresTracked(_players.length);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Game saved successfully!')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving game: $e')));
    }
  }

  void _resetGame() {
    setState(() {
      _players = [];
      _targetScore = null;
      _hasStarted = false;
    });
    _hapticService.medium();
  }

  @override
  Widget build(BuildContext context) => !_hasStarted ? _buildSetup() : _buildScoreTracker();

  Widget _buildSetup() {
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
        title: const Text('Score Keeper'),
        centerTitle: true,
        actions: const [
          ActiveToolsPillBadge(currentTool: ToolType.score),
          SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: AppInsets.page,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Players', style: context.textStyles.titleSmall),
              SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _playerNameController,
                      decoration: const InputDecoration(hintText: 'Player name', border: OutlineInputBorder()),
                      onSubmitted: (_) => _addPlayer(),
                    ),
                  ),
                  SizedBox(width: AppSpacing.sm),
                  IconButton.filled(icon: const Icon(Icons.add), onPressed: _addPlayer),
                ],
              ),
              SizedBox(height: AppSpacing.lg),
              if (_players.isNotEmpty) ...[
                Text('Players (${_players.length})', style: context.textStyles.titleMedium!.semiBold),
                SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: ListView.builder(
                    itemCount: _players.length,
                    itemBuilder: (context, index) {
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(child: Text(_players[index].name[0].toUpperCase())),
                          title: Text(_players[index].name),
                          trailing: IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => _removePlayer(index)),
                        ),
                      );
                    },
                  ),
                ),
              ] else
                const Expanded(child: Center(child: Text('Add at least 2 players to start'))),
              SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _players.length >= 2
                      ? () {
                          setState(() => _hasStarted = true);
                          _hapticService.medium();
                          _statsService.addScoreGameStarted(_players.length);
                        }
                      : null,
                  style: FilledButton.styleFrom(padding: AppSpacing.verticalLg),
                  child: const Text('Start Game'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScoreTracker() {
    final sortedPlayers = List<PlayerScore>.from(_players)..sort((a, b) => b.score.compareTo(a.score));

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
        title: const Text('Score Keeper'),
        centerTitle: true,
        actions: [
          IconButton(icon: Icon(Icons.save, color: Theme.of(context).colorScheme.onPrimary), onPressed: _saveGame),
          IconButton(
            icon: Icon(Icons.refresh, color: Theme.of(context).colorScheme.onPrimary),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Reset Game?'),
                  content: const Text('This will clear all scores and players.'),
                  actions: [
                    TextButton(onPressed: () => context.pop(), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () {
                        context.pop();
                        _resetGame();
                      },
                      child: const Text('Reset'),
                    ),
                  ],
                ),
              );
            },
          ),
          const ActiveToolsPillBadge(currentTool: ToolType.score),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: ListView.builder(
          padding: AppInsets.page,
          itemCount: sortedPlayers.length,
          itemBuilder: (context, index) {
            final player = sortedPlayers[index];
            final originalIndex = _players.indexOf(player);

            return Card(
              child: Padding(
                padding: AppSpacing.paddingMd,
                child: Row(
                  children: [
                    if (index == 0)
                      const Icon(Icons.emoji_events, color: Colors.amber, size: 32)
                    else
                      SizedBox(
                        width: 32,
                        child: Text('#${index + 1}', style: context.textStyles.titleMedium!.semiBold, textAlign: TextAlign.center),
                      ),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(player.name, style: context.textStyles.titleMedium!.semiBold),
                          Text(
                            '${player.score} points',
                            style: context.textStyles.bodySmall!.withColor(Theme.of(context).colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filled(
                      icon: const Icon(Icons.remove),
                      onPressed: () => _updateScore(originalIndex, -1),
                      style: IconButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.errorContainer,
                        foregroundColor: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                    SizedBox(width: AppSpacing.xs),
                    Container(
                      padding: AppSpacing.horizontalMd,
                      child: Text(
                        player.score.toString(),
                        style: context.textStyles.headlineMedium!.bold.withColor(Theme.of(context).colorScheme.primary),
                      ),
                    ),
                    SizedBox(width: AppSpacing.xs),
                    IconButton.filled(
                      icon: const Icon(Icons.add),
                      onPressed: () => _updateScore(originalIndex, 1),
                      style: IconButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                        foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
