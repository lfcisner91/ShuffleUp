import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/models/active_session_model.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/screens/cards_screen.dart';
import 'package:shuffleup/theme.dart';
import 'package:shuffleup/widgets/active_tools_widgets.dart';

/// Full screen cards/deck with app bar
class CardsFullScreen extends StatelessWidget {
  const CardsFullScreen({super.key});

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
        title: const Text('Card Decks'),
        centerTitle: true,
        actions: const [
          ActiveToolsPillBadge(currentTool: ToolType.cards),
          SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: const SafeArea(child: CardsToolContent()),
    );
  }
}
