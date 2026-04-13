import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shuffleup/models/active_session_model.dart';
import 'package:shuffleup/screens/score_screen.dart';
import 'package:shuffleup/theme.dart';
import 'package:shuffleup/widgets/active_tools_widgets.dart';

/// Full screen score keeper with app bar
class ScoreFullScreen extends StatelessWidget {
  const ScoreFullScreen({super.key});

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
        title: const Text('Score Keeper'),
        centerTitle: true,
        actions: const [
          ActiveToolsPillBadge(currentTool: ToolType.score),
          SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppInsets.page,
          child: const ScoreToolContent(),
        ),
      ),
    );
  }
}
