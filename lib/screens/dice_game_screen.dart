import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/models/active_session_model.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/services/audio_service.dart';
import 'package:shuffleup/services/haptic_service.dart';
import 'package:shuffleup/services/user_stats_service.dart';
import 'package:shuffleup/theme.dart';
import 'package:shuffleup/widgets/active_tools_widgets.dart';
import 'package:shuffleup/widgets/recent_activity_section.dart';

/// Dice Game Screen - The actual game interface
class DiceGameScreen extends StatefulWidget {
  const DiceGameScreen({super.key});

  @override
  State<DiceGameScreen> createState() => _DiceGameScreenState();
}

class _DiceGameScreenState extends State<DiceGameScreen> with SingleTickerProviderStateMixin {
  final AudioService _audioService = AudioService();
  final HapticService _hapticService = HapticService();
  final UserStatsService _statsService = UserStatsService();
  final Random _random = Random();

  late final AnimationController _lottieController;

  String _selectedDiceType = 'D6';
  final List<String> _diceTypes = ['D4', 'D6', 'D8', 'D10', 'D12', 'D20'];
  final Map<String, int> _diceSides = {'D4': 4, 'D6': 6, 'D8': 8, 'D10': 10, 'D12': 12, 'D20': 20};

  int _quantity = 1;
  List<int>? _results;
  bool _isRolling = false;

  @override
  void initState() {
    super.initState();
    _lottieController = AnimationController(vsync: this);

    final session = context.read<ActiveSessionProvider>().session;
    if (session.diceIsActive) {
      _selectedDiceType = session.diceSelectedType;
      _quantity = session.diceSelectedQuantity;
      _results = _parseDiceResultsFromSummary(session.diceLastResult);
    }
  }

  static List<int>? _parseDiceResultsFromSummary(String summary) {
    if (summary.isEmpty) return null;

    // Multi-die format: "6x D12 → 2, 8, 8, 6, 3, 6 (Total: 33)"
    final multi = RegExp(r'^\s*(\d+)x\s+(D\d+)\s+→\s+(.+?)\s*\(Total:\s*(\d+)\)\s*$');
    final multiMatch = multi.firstMatch(summary);
    if (multiMatch != null) {
      final valuesRaw = multiMatch.group(3) ?? '';
      final values = valuesRaw
          .split(',')
          .map((e) => int.tryParse(e.trim()))
          .whereType<int>()
          .toList();
      return values.isEmpty ? null : values;
    }

    // Single-die format: "D6 → 4"
    final single = RegExp(r'^\s*(D\d+)\s+→\s*(\d+)\s*$');
    final singleMatch = single.firstMatch(summary);
    if (singleMatch != null) {
      final v = int.tryParse(singleMatch.group(2) ?? '');
      return v == null ? null : [v];
    }

    return null;
  }

  @override
  void dispose() {
    _lottieController.dispose();
    super.dispose();
  }

  Future<void> _rollDice() async {
    if (_isRolling) return;

    setState(() {
      _isRolling = true;
      _results = null;
    });

    _hapticService.medium();
    _audioService.playDiceRoll();

    try {
      _lottieController.repeat(period: const Duration(milliseconds: 700));
      await Future.delayed(const Duration(milliseconds: 1500));

      final sides = _diceSides[_selectedDiceType]!;
      final results = List.generate(_quantity, (_) => _random.nextInt(sides) + 1);

      if (!mounted) return;
      _lottieController.stop();
      setState(() {
        _results = results;
        _isRolling = false;
      });

      // Update active session with dice result
      final sessionProvider = context.read<ActiveSessionProvider>();
      final resultSummary = _generateResultSummary(diceType: _selectedDiceType, results: results);
      if (!sessionProvider.isToolActive(ToolType.dice)) {
        sessionProvider.activateDice(result: resultSummary);
      } else {
        sessionProvider.updateDiceResult(resultSummary);
      }

      _statsService.incrementDiceRolled(_quantity, diceType: _selectedDiceType);
    } catch (e) {
      debugPrint('Failed to roll dice: $e');
      if (!mounted) return;
      _lottieController.stop();
      setState(() => _isRolling = false);
    }
  }

  String _generateResultSummary({required String diceType, required List<int> results}) {
    final total = results.reduce((a, b) => a + b);
    if (results.length == 1) {
      return '$diceType → ${results.first}';
    }
    return '${results.length}x $diceType → ${results.join(', ')} (Total: $total)';
  }

  void _showEndSessionDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('End dice session?'),
        content: const Text('This will hide the dice session pill on other screens. Your roll history will be preserved.'),
        actions: [
          TextButton(onPressed: () => ctx.pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ctx.pop();
              context.read<ActiveSessionProvider>().endDiceSession();
            },
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('End Session'),
          ),
        ],
      ),
    );
  }

  void _clearAll() => setState(() => _results = null);

  void _incrementQuantity() {
    if (_quantity >= 10) return;
    final next = _quantity + 1;
    context.read<ActiveSessionProvider>().setDiceSelectedQuantity(next);
    setState(() => _quantity = next);
  }

  void _decrementQuantity() {
    if (_quantity <= 1) return;
    final next = _quantity - 1;
    context.read<ActiveSessionProvider>().setDiceSelectedQuantity(next);
    setState(() => _quantity = next);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final cardBorder = scheme.primary.withValues(alpha: 0.18);
    final mutedInk = scheme.primary.withValues(alpha: 0.55);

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
        title: const Text('Dice Roller'),
        centerTitle: true,
        actions: const [
          ActiveToolsPillBadge(currentTool: ToolType.dice),
          SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Select Dice Type', style: context.textStyles.titleSmall),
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
                    return _DiceTypeButton(
                      diceType: diceType,
                      isSelected: isSelected,
                      onTap: () {
                        context.read<ActiveSessionProvider>().setDiceSelectedType(diceType);
                        setState(() {
                          _selectedDiceType = diceType;
                          _results = null;
                        });
                      },
                    );
                  },
                ),
              ),
              SizedBox(height: AppSpacing.lg),
              Text('Quantity', style: context.textStyles.titleSmall),
              SizedBox(height: AppSpacing.sm),
              Container(
                padding: EdgeInsets.all(AppSpacing.xs / 2),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [scheme.primary.withValues(alpha: 0.32), scheme.primary.withValues(alpha: 0.70)],
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Container(
                  padding: EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    border: Border.all(color: cardBorder),
                    borderRadius: BorderRadius.circular(AppRadius.md - 1),
                  ),
                  child: Row(
                    children: [
                      _QuantityControlButton(icon: Icons.remove, onPressed: _quantity > 1 ? _decrementQuantity : null, isFilled: false),
                      Expanded(
                        child: Center(
                          child: Text('$_quantity', style: context.textStyles.titleLarge!.copyWith(color: scheme.primary)),
                        ),
                      ),
                      _QuantityControlButton(icon: Icons.add, onPressed: _quantity < 10 ? _incrementQuantity : null, isFilled: true),
                    ],
                  ),
                ),
              ),
              SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Dice Tray', style: context.textStyles.titleSmall),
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
                            child: GestureDetector(
                              onTap: _showEndSessionDialog,
                              child: Row(
                                children: [
                                  Icon(Icons.stop_circle_outlined, size: 16, color: Theme.of(context).colorScheme.error),
                                  SizedBox(width: AppSpacing.xs),
                                  Text(
                                    'End Session',
                                    style: context.textStyles.bodySmall!.copyWith(
                                      decoration: TextDecoration.underline,
                                      color: Theme.of(context).colorScheme.error,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      TextButton(
                        onPressed: _results != null ? _clearAll : null,
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.error,
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Clear All',
                          style: context.textStyles.bodyMedium!
                              .withColor(_results != null ? scheme.error : mutedInk)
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
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: scheme.outline.withValues(alpha: 0.25), width: 1.5),
                    boxShadow: [
                      BoxShadow(color: scheme.shadow.withValues(alpha: 0.10), blurRadius: 16, offset: const Offset(0, 10)),
                    ],
                  ),
                  child: _isRolling
                      ? _DiceTrayRollingState(controller: _lottieController)
                      : _results == null
                          ? const _DiceTrayReadyState()
                          : _DiceTrayResultsState(diceType: _selectedDiceType, results: _results!),
                ),
              ),
              SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: _isRolling ? null : _rollDice,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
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
                        Icon(Icons.casino, color: scheme.onSecondary, size: 20),
                        SizedBox(width: AppSpacing.sm),
                        Text(
                          _isRolling ? 'Rolling...' : 'Roll Dice',
                          style: context.textStyles.titleSmall!.copyWith(color: scheme.onSecondary),
                        ),
                      ],
                    ),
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
}

class _DiceTrayRollingState extends StatelessWidget {
  final AnimationController controller;

  const _DiceTrayRollingState({required this.controller});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final labelStyle = context.textStyles.bodyMedium!.copyWith(color: AppColorTokens.muted);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 150,
            height: 150,
            child: Lottie.asset(
              'assets/documents/Dice_Rolling_App_Color.json',
              controller: controller,
              fit: BoxFit.contain,
              onLoaded: (composition) {
                controller
                  ..duration = composition.duration
                  ..repeat();
              },
            ),
          ),
          SizedBox(height: AppSpacing.sm),
          Text('Rolling...', style: labelStyle),
        ],
      ),
    );
  }
}

class _DiceTrayReadyState extends StatelessWidget {
  const _DiceTrayReadyState();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: AppSpacing.paddingLg,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(Icons.casino, size: 56, color: scheme.primary.withValues(alpha: 0.65)),
          ),
          SizedBox(height: AppSpacing.md),
          Text('Ready to roll', style: context.textStyles.bodySmall),
          SizedBox(height: AppSpacing.xs),
          Text(
            'Press Roll Dice to get results',
            style: context.textStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _DiceTrayResultsState extends StatelessWidget {
  final String diceType;
  final List<int> results;

  const _DiceTrayResultsState({required this.diceType, required this.results});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final total = results.reduce((a, b) => a + b);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            alignment: WrapAlignment.center,
            children: results.map((value) => DiceShapeTile(diceType: diceType, value: value)).toList(),
          ),
          SizedBox(height: AppSpacing.md),
          Text('Total: $total', style: context.textStyles.displayLarge?.copyWith(fontSize: 34)), 
        ],
      ),
    );
  }
}

/// Dice result rendered as a custom-painted poly/shape + centered value.
class DiceShapeTile extends StatelessWidget {
  final String diceType;
  final int value;
  final double size;

  const DiceShapeTile({super.key, required this.diceType, required this.value, this.size = 76});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final fill = scheme.primary;
    final stroke = scheme.primary.withValues(alpha: 0.25);
    final textStyle = context.textStyles.titleSmall!.copyWith(color: scheme.onPrimary);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size.square(size), painter: DiceShapePainter(diceType: diceType, fill: fill, stroke: stroke)),
          Text(value.toString(), style: textStyle),
        ],
      ),
    );
  }
}

class DiceShapePainter extends CustomPainter {
  final String diceType;
  final Color fill;
  final Color stroke;

  DiceShapePainter({required this.diceType, required this.fill, required this.stroke});

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildPath(size);

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.10)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.save();
    canvas.translate(0, 2);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    final fillPaint = Paint()..color = fill..style = PaintingStyle.fill;
    final strokePaint = Paint()..color = stroke..style = PaintingStyle.stroke..strokeWidth = 2;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);
  }

  Path _buildPath(Size size) {
    final w = size.width;
    final h = size.height;
    final pad = w * 0.14;

    switch (diceType) {
      case 'D4':
        return Path()..moveTo(w / 2, pad)..lineTo(w - pad, h - pad)..lineTo(pad, h - pad)..close();
      case 'D6':
        return Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(pad, pad, w - 2 * pad, h - 2 * pad), Radius.circular(w * 0.18)));
      case 'D8':
        return Path()..moveTo(w / 2, pad)..lineTo(w - pad, h / 2)..lineTo(w / 2, h - pad)..lineTo(pad, h / 2)..close();
      case 'D10':
        return Path()..moveTo(w / 2, pad)..lineTo(w - pad, h * 0.45)..lineTo(w / 2, h - pad)..lineTo(pad, h * 0.45)..close();
      case 'D12':
        return _regularPolygon(size: size, sides: 5, inset: pad);
      case 'D20':
        return _regularPolygon(size: size, sides: 6, inset: pad);
      default:
        return Path()..addOval(Rect.fromLTWH(pad, pad, w - 2 * pad, h - 2 * pad));
    }
  }

  Path _regularPolygon({required Size size, required int sides, required double inset}) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final radius = min(w, h) / 2 - inset;
    final startAngle = -pi / 2;

    final path = Path();
    for (var i = 0; i < sides; i++) {
      final angle = startAngle + (2 * pi * i / sides);
      final point = Offset(center.dx + radius * cos(angle), center.dy + radius * sin(angle));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant DiceShapePainter oldDelegate) => oldDelegate.diceType != diceType || oldDelegate.fill != fill || oldDelegate.stroke != stroke;
}

/// Dice type selection button
class _DiceTypeButton extends StatelessWidget {
  final String diceType;
  final bool isSelected;
  final VoidCallback onTap;

  const _DiceTypeButton({required this.diceType, required this.isSelected, required this.onTap});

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
    final scheme = context.colors;

    final bg = isSelected ? scheme.primary : scheme.surface;
    final border = isSelected ? scheme.primary : scheme.primary.withValues(alpha: 0.55);
    final fg = isSelected ? scheme.onPrimary : scheme.primary;
    final iconColor = isSelected ? scheme.onPrimary : scheme.primary.withValues(alpha: 0.70);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: border, width: 1.5),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(diceType, style: context.textStyles.titleSmall!.semiBold.withColor(fg)),
            SizedBox(height: 2),
            Icon(_getDiceIcon(), size: 22, color: iconColor),
          ],
        ),
      ),
    );
  }
}

/// Quantity increment/decrement button
class _QuantityControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isFilled;

  const _QuantityControlButton({required this.icon, required this.onPressed, required this.isFilled});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final isEnabled = onPressed != null;

    final fillColor = isFilled ? (isEnabled ? scheme.secondary : scheme.secondary.withValues(alpha: 0.35)) : scheme.surface;
    final borderColor = isFilled ? Colors.transparent : (isEnabled ? scheme.primary : scheme.primary.withValues(alpha: 0.22));
    final iconColor = isFilled ? scheme.onSecondary : (isEnabled ? scheme.primary : scheme.primary.withValues(alpha: 0.35));

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: fillColor,
          border: Border.all(color: borderColor, width: 1.5),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Icon(icon, size: 24, color: iconColor),
      ),
    );
  }
}

// (Recent Activity UI moved to lib/widgets/recent_activity_section.dart)
