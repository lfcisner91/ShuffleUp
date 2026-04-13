import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shuffleup/models/active_session_model.dart';
import 'package:shuffleup/screens/dice_screen.dart';
import 'package:shuffleup/theme.dart';
import 'package:shuffleup/widgets/active_tools_widgets.dart';

/// Full screen dice roller with app bar
class DiceFullScreen extends StatelessWidget {
  const DiceFullScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Scaffold(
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
      body: SingleChildScrollView(
        padding: AppInsets.page,
        child: Container(
          width: double.infinity,
          padding: AppSpacing.paddingLg,
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: scheme.outline.withValues(alpha: 0.25), width: 1.5),
            boxShadow: [
              BoxShadow(color: scheme.shadow.withValues(alpha: 0.10), blurRadius: 16, offset: const Offset(0, 10)),
            ],
          ),
          child: const DiceToolContent(),
        ),
      ),
    );
  }
}
