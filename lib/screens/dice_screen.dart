import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/services/audio_service.dart';
import 'package:shuffleup/services/haptic_service.dart';
import 'package:shuffleup/services/user_stats_service.dart';
import 'package:shuffleup/models/active_session_model.dart';
import 'package:shuffleup/theme.dart';
import 'package:shuffleup/widgets/active_tools_widgets.dart';
import 'package:shuffleup/widgets/recent_activity_section.dart';

/// Dice roller tool content (for carousel page)
class DiceToolContent extends StatefulWidget {
  const DiceToolContent({super.key});

  @override
  State<DiceToolContent> createState() => _DiceToolContentState();
}

class _DiceToolContentState extends State<DiceToolContent> with SingleTickerProviderStateMixin {
  final List<int> _diceValues = [1, 1];
  final Random _random = Random();
  final AudioService _audioService = AudioService();
  final HapticService _hapticService = HapticService();
  final UserStatsService _statsService = UserStatsService();

  late AnimationController _controller;
  late Animation<double> _animation;
  bool _isRolling = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 500), vsync: this);
    _animation = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _rollDice() {
    if (_isRolling) return;

    setState(() => _isRolling = true);
    _hapticService.medium();
    _audioService.playDiceRoll();

    _controller.forward(from: 0.0);

    Future.delayed(const Duration(milliseconds: 300), () {
      final newValues = <int>[];
      for (var i = 0; i < _diceValues.length; i++) {
        _diceValues[i] = _random.nextInt(6) + 1;
        newValues.add(_diceValues[i]);
      }
      setState(() => _isRolling = false);
      _statsService.incrementDiceRolled(_diceValues.length, diceType: 'D6');

      // Update active session with result
      _updateActiveSession(newValues);
    });
  }

  /// Generates a summary string for the dice roll result
  String _generateResultSummary(List<int> results) {
    final total = results.reduce((a, b) => a + b);
    if (results.length == 1) {
      return 'D6 → ${results.first}';
    } else {
      final valuesStr = results.join(', ');
      return '${results.length}x D6 → $valuesStr (Total: $total)';
    }
  }

  /// Updates the active session provider with the roll result
  void _updateActiveSession(List<int> results) {
    final sessionProvider = context.read<ActiveSessionProvider>();
    final resultSummary = _generateResultSummary(results);

    if (sessionProvider.session.diceIsActive) {
      sessionProvider.updateDiceResult(resultSummary);
    } else {
      sessionProvider.activateDice(result: resultSummary);
    }
  }

  void _addDie() {
    if (_diceValues.length < 6) setState(() => _diceValues.add(1));
  }

  void _removeDie() {
    if (_diceValues.length > 1) setState(() => _diceValues.removeLast());
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final total = _diceValues.reduce((a, b) => a + b);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Dice Roller', style: context.textStyles.titleSmall),
            Row(
              children: [
                IconButton(icon: Icon(Icons.remove_circle_outline, color: scheme.primary), onPressed: _diceValues.length > 1 ? _removeDie : null),
                IconButton(icon: Icon(Icons.add_circle_outline, color: scheme.primary), onPressed: _diceValues.length < 6 ? _addDie : null),
              ],
            ),
          ],
        ),
        SizedBox(height: AppSpacing.lg),
        ScaleTransition(
          scale: _animation,
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            alignment: WrapAlignment.center,
            children: _diceValues.map((value) => _DieWidget(value: value)).toList(),
          ),
        ),
        SizedBox(height: AppSpacing.xl),
        Text('Total: $total', style: context.textStyles.displayMedium!.bold.withColor(scheme.primary)),
        SizedBox(height: AppSpacing.xl),
        SizedBox(
          width: double.infinity,
          child: GestureDetector(
            onTap: _isRolling ? null : _rollDice,
            child: Container(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.lg),
              decoration: BoxDecoration(
                color: _isRolling ? scheme.secondary.withValues(alpha: 0.55) : scheme.secondary,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                boxShadow: [
                  BoxShadow(color: scheme.shadow.withValues(alpha: 0.12), blurRadius: 14, offset: const Offset(0, 8)),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.casino),
                  SizedBox(width: AppSpacing.sm),
                  Text(
                    _isRolling ? 'Rolling...' : 'Roll Dice',
                    style: GoogleFonts.bubblegumSans(textStyle: context.textStyles.titleMedium!.semiBold.withColor(AppColorTokens.primaryButtonForeground)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Dice roller screen
class DiceScreen extends StatefulWidget {
  const DiceScreen({super.key});

  @override
  State<DiceScreen> createState() => _DiceScreenState();
}

class _DiceScreenState extends State<DiceScreen> with SingleTickerProviderStateMixin {
  final AudioService _audioService = AudioService();
  final HapticService _hapticService = HapticService();
  final UserStatsService _statsService = UserStatsService();
  final Random _random = Random();

  late AnimationController _rollAnimationController;
  late Animation<double> _rollAnimation;

  String _selectedDiceType = 'D6';
  final List<String> _diceTypes = ['D4', 'D6', 'D8', 'D10', 'D12', 'D20'];
  final Map<String, int> _diceSides = {'D4': 4, 'D6': 6, 'D8': 8, 'D10': 10, 'D12': 12, 'D20': 20};

  int _quantity = 1;

  List<int>? _results;
  bool _isRolling = false;

  @override
  void initState() {
    super.initState();
    _rollAnimationController = AnimationController(duration: const Duration(milliseconds: 600), vsync: this);
    _rollAnimation = CurvedAnimation(parent: _rollAnimationController, curve: Curves.elasticOut);
  }

  @override
  void dispose() {
    _rollAnimationController.dispose();
    super.dispose();
  }

  void _rollDice() async {
    if (_isRolling) return;

    setState(() {
      _isRolling = true;
      _results = null;
    });

    _hapticService.medium();
    _audioService.playDiceRoll();

    _rollAnimationController.forward(from: 0.0);

    await Future.delayed(const Duration(milliseconds: 600));

    final sides = _diceSides[_selectedDiceType]!;
    final results = List.generate(_quantity, (_) => _random.nextInt(sides) + 1);

    setState(() {
      _results = results;
      _isRolling = false;
    });

    _statsService.incrementDiceRolled(_quantity, diceType: _selectedDiceType);

    // Update the active session with the roll result
    _updateActiveSession(results);
  }

  /// Generates a summary string for the dice roll result
  String _generateResultSummary(List<int> results) {
    final total = results.reduce((a, b) => a + b);
    if (results.length == 1) {
      return '$_selectedDiceType → ${results.first}';
    } else {
      final valuesStr = results.join(', ');
      return '${results.length}x $_selectedDiceType → $valuesStr (Total: $total)';
    }
  }

  /// Updates the active session provider with the roll result
  void _updateActiveSession(List<int> results) {
    final sessionProvider = context.read<ActiveSessionProvider>();
    final resultSummary = _generateResultSummary(results);

    if (sessionProvider.session.diceIsActive) {
      // Update existing session with new result
      sessionProvider.updateDiceResult(resultSummary);
    } else {
      // Activate new dice session
      sessionProvider.activateDice(result: resultSummary);
    }
  }

  /// Shows confirmation dialog and ends the dice session
  void _showEndSessionDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('End dice session?'),
        content: const Text('The dice pill will disappear from other screens. Your roll history will be preserved.'),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ctx.pop();
              context.read<ActiveSessionProvider>().endDiceSession();
            },
            child: const Text('Yes'),
          ),
        ],
      ),
    );
  }

  void _clearAll() => setState(() => _results = null);



  void _incrementQuantity() {
    if (_quantity < 10) setState(() => _quantity++);
  }

  void _decrementQuantity() {
    if (_quantity > 1) setState(() => _quantity--);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
        title: const Text('Dice Roller'),
        centerTitle: true,
        actions: const [
          ActiveToolsPillBadge(currentTool: ToolType.dice),
          SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppInsets.page,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Select Dice Type', style: context.textStyles.titleMedium!.semiBold),
              SizedBox(height: AppSpacing.sm),
              SizedBox(
                height: 72,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _diceTypes.length,
                  separatorBuilder: (_, __) => SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final diceType = _diceTypes[index];
                    final isSelected = _selectedDiceType == diceType;
                    return DiceTypeButton(
                      diceType: diceType,
                      isSelected: isSelected,
                      onTap: () {
                        setState(() {
                          _selectedDiceType = diceType;
                          _results = null;
                        });
                      },
                    );
                  },
                ),
              ),
              SizedBox(height: AppSpacing.xl),
              Text('Quantity', style: context.textStyles.titleMedium!.semiBold),
              SizedBox(height: AppSpacing.sm),
              Container(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  children: [
                    _QuantityButton(icon: Icons.remove, onPressed: _quantity > 1 ? _decrementQuantity : null, isFilled: false),
                    Expanded(
                      child: Center(
                        child: Text('$_quantity', style: context.textStyles.displaySmall!.bold),
                      ),
                    ),
                    _QuantityButton(icon: Icons.add, onPressed: _quantity < 10 ? _incrementQuantity : null, isFilled: true),
                  ],
                ),
              ),
              SizedBox(height: AppSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Dice Tray', style: context.textStyles.titleMedium!.semiBold),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Consumer<ActiveSessionProvider>(
                        builder: (context, sessionProvider, _) {
                          if (!sessionProvider.session.diceIsActive) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: EdgeInsets.only(right: AppSpacing.sm),
                            child: TextButton.icon(
                              onPressed: _showEndSessionDialog,
                              icon: Icon(Icons.stop_circle_outlined, size: 16, color: theme.colorScheme.error),
                              label: Text(
                                'End Session',
                                style: context.textStyles.bodySmall!.withColor(theme.colorScheme.error),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: theme.colorScheme.error,
                                padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                          );
                        },
                      ),
                      TextButton(
                        onPressed: _results != null ? _clearAll : null,
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Clear All',
                          style: context.textStyles.bodyMedium!
                              .withColor(_results != null ? theme.colorScheme.error : Colors.grey)
                              .copyWith(decoration: TextDecoration.underline),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(height: AppSpacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 220),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.2)),
                  ),
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: _isRolling ? _buildRollingState(theme) : _results == null ? _buildReadyState(theme) : _buildResultsState(theme),
                ),
              ),
              SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isRolling ? null : _rollDice,
                  style: FilledButton.styleFrom(padding: AppSpacing.verticalLg, shape: const StadiumBorder()),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.casino, color: theme.colorScheme.onPrimary),
                      SizedBox(width: AppSpacing.sm),
                      Text(
                        _isRolling ? 'Rolling...' : 'Roll Dice',
                        style: context.textStyles.titleLarge!.semiBold.withColor(theme.colorScheme.onPrimary),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: AppSpacing.xl),
              const RecentActivitySection(maxItems: 5, filterType: ActivityType.diceRoll),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRollingState(ThemeData theme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ScaleTransition(
          scale: _rollAnimation,
          child: RotationTransition(
            turns: _rollAnimation,
            child: Container(
              padding: AppSpacing.paddingXl,
              decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Icon(Icons.casino, size: 64, color: theme.colorScheme.primary),
            ),
          ),
        ),
        SizedBox(height: AppSpacing.md),
        Text('Rolling...', style: context.textStyles.titleLarge!.semiBold.withColor(theme.colorScheme.primary)),
      ],
    );
  }

  Widget _buildReadyState(ThemeData theme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: AppSpacing.paddingXl,
          decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(AppRadius.md)),
          child: Icon(Icons.casino, size: 64, color: Colors.grey),
        ),
        SizedBox(height: AppSpacing.md),
        Text('Ready to roll', style: context.textStyles.bodySmall),
        SizedBox(height: AppSpacing.xs),
        Text('Press Roll Dice to get results', style: context.textStyles.bodySmall),
      ],
    );
  }

  Widget _buildResultsState(ThemeData theme) {
    final total = _results!.reduce((a, b) => a + b);
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.center,
          children: _results!.map((value) => DiceResultWidget(value: value)).toList(),
        ),
        SizedBox(height: AppSpacing.md),
        Text('Total: $total', style: context.textStyles.displayLarge?.copyWith(fontSize: 34)), 
      ],
    );
  }
}

/// Dice type selection button
class DiceTypeButton extends StatelessWidget {
  final String diceType;
  final bool isSelected;
  final VoidCallback onTap;

  const DiceTypeButton({super.key, required this.diceType, required this.isSelected, required this.onTap});

  IconData _getDiceIcon() {
    switch (diceType) {
      case 'D4':
        return Icons.change_history_outlined;
      case 'D6':
        return Icons.square_outlined;
      case 'D8':
        return Icons.diamond_outlined;
      case 'D10':
        return Icons.pentagon_outlined;
      case 'D12':
        return Icons.hexagon_outlined;
      case 'D20':
        return Icons.circle_outlined;
      default:
        return Icons.casino;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primary : Colors.transparent,
          border: Border.all(color: theme.colorScheme.primary, width: 2),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              diceType,
              style: context.textStyles.bodyMedium!.copyWith(color: isSelected ? Colors.white : theme.colorScheme.primary),
            ),
            SizedBox(height: 2),
            Icon(_getDiceIcon(), size: 24, color: isSelected ? Colors.white : theme.colorScheme.primary),
          ],
        ),
      ),
    );
  }
}

/// Quantity increment/decrement button
class _QuantityButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isFilled;

  const _QuantityButton({required this.icon, required this.onPressed, required this.isFilled});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEnabled = onPressed != null;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: isFilled ? (isEnabled ? theme.colorScheme.primary : Colors.grey.shade300) : Colors.transparent,
          border: Border.all(
            color: isFilled ? Colors.transparent : (isEnabled ? theme.colorScheme.primary : Colors.grey.shade400),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Icon(
          icon,
          size: 28,
          color: isFilled ? Colors.white : (isEnabled ? theme.colorScheme.onSurface : Colors.grey.shade400),
        ),
      ),
    );
  }
}

/// Dice result display widget
class DiceResultWidget extends StatelessWidget {
  final int value;

  const DiceResultWidget({super.key, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Center(
        child: Text(value.toString(), style: context.textStyles.titleSmall!.copyWith(color: Colors.white)),
      ),
    );
  }
}

class _DieWidget extends StatelessWidget {
  final int value;

  const _DieWidget({required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
      ),
      child: Center(
        child: Text(
          value.toString(),
          style: context.textStyles.displayMedium!.bold.withColor(Theme.of(context).colorScheme.onPrimaryContainer),
        ),
      ),
    );
  }
}
