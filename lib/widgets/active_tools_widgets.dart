import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/models/active_session_model.dart';
import 'package:shuffleup/nav.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/theme.dart';


/// Floating pill badge that shows count of active tools (excluding current tool).
///
/// Place this in the AppBar actions, next to settings icon.
/// Only visible when `activeToolsCount > 0`.
class ActiveToolsPillBadge extends StatelessWidget {
/// The current tool type to exclude from the count
final ToolType? currentTool;

const ActiveToolsPillBadge({super.key, this.currentTool});

@override
Widget build(BuildContext context) {
return Consumer<ActiveSessionProvider>(
builder: (context, provider, _) {
final count = currentTool != null
? provider.activeToolsCountExcluding(currentTool!)
: provider.totalActiveToolsCount;

// Hide completely when no other tools are active
if (count == 0) return const SizedBox.shrink();

return GestureDetector(
onTap: () => _showActiveToolsBottomSheet(context, currentTool),
child: Container(
margin: EdgeInsets.only(right: AppSpacing.sm),
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
decoration: BoxDecoration(
color: AppColorTokens.activeToolsBadgeBackground,
borderRadius: BorderRadius.circular(20),
),
child: Row(
mainAxisSize: MainAxisSize.min,
children: [
const Icon(Icons.sports_esports, size: 18, color: Colors.white),
const SizedBox(width: 4),
Text(
'$count',
style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
),
],
),
),
);
},
);
}
}

/// Shows the Active Tools bottom sheet modal
void _showActiveToolsBottomSheet(BuildContext context, ToolType? currentTool) {
showModalBottomSheet(
context: context,
isScrollControlled: true,
backgroundColor: Colors.transparent,
builder: (context) => ActiveToolsBottomSheet(currentTool: currentTool),
);
}

/// Bottom sheet modal showing list of active tools
class ActiveToolsBottomSheet extends StatelessWidget {
final ToolType? currentTool;

const ActiveToolsBottomSheet({super.key, this.currentTool});

@override
Widget build(BuildContext context) {
final scheme = context.colors;

return Container(
decoration: BoxDecoration(
color: scheme.surface,
borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
),
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
// Drag handle
Container(
margin: EdgeInsets.symmetric(vertical: AppSpacing.sm),
width: 40,
height: 4,
decoration: BoxDecoration(
color: scheme.outline.withValues(alpha: 0.4),
borderRadius: BorderRadius.circular(2),
),
),
// Header row
Padding(
padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.md),
child: Row(
children: [
Expanded(
child: Text(
'Active Tools',
style: context.textStyles.titleSmall,
),
),
IconButton(
onPressed: () => Navigator.of(context).pop(),
icon: Icon(Icons.close, color: scheme.onSurface),
),
],
),
),
// Tools list
Consumer<ActiveSessionProvider>(
builder: (context, provider, _) {
final activeTools = provider.activeTools
.where((tool) => tool != currentTool)
.toList();

if (activeTools.isEmpty) {
return Padding(
padding: EdgeInsets.all(AppSpacing.xl),
child: Text(
'No active tools',
style: context.textStyles.bodyLarge!.withColor(scheme.onSurface.withValues(alpha: 0.6)),
),
);
}

return ListView.separated(
shrinkWrap: true,
physics: const NeverScrollableScrollPhysics(),
padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
itemCount: activeTools.length,
separatorBuilder: (_, __) => Divider(height: 1, thickness: 1, color: scheme.outline.withValues(alpha: 0.40)),
itemBuilder: (context, index) {
final tool = activeTools[index];
return _ActiveToolRow(
tool: tool,
provider: provider,
onTap: () {
Navigator.of(context).pop();
_navigateToTool(context, tool);
},
);
},
);
},
),
// Add Tool button (hidden when all 4 tools are already active)
Consumer<ActiveSessionProvider>(
builder: (context, provider, _) {
if (provider.totalActiveToolsCount >= 4) return const SizedBox.shrink();
return Padding(
padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xl),
child: SizedBox(
width: double.infinity,
child: OutlinedButton.icon(
onPressed: () {
Navigator.of(context).pop();
context.go(AppRoutes.home);
},
icon: const Icon(Icons.add),
label: const Text('Add Tool'),
style: OutlinedButton.styleFrom(
padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
),
),
),
);
},
),
// Bottom safe area padding
SizedBox(height: MediaQuery.paddingOf(context).bottom),
],
),
);
}

void _navigateToTool(BuildContext context, ToolType tool) {
switch (tool) {
case ToolType.timer:
context.push(AppRoutes.timer);
case ToolType.dice:
context.push(AppRoutes.dice);
case ToolType.score:
context.push(AppRoutes.score);
case ToolType.cards:
context.push(AppRoutes.cards);
}
}
}

/// Individual row for an active tool in the bottom sheet
class _ActiveToolRow extends StatelessWidget {
final ToolType tool;
final ActiveSessionProvider provider;
final VoidCallback onTap;

const _ActiveToolRow({
required this.tool,
required this.provider,
required this.onTap,
});

@override
Widget build(BuildContext context) {
final scheme = context.colors;

return InkWell(
onTap: onTap,
child: Padding(
padding: EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.sm),
child: Row(
children: [
// Tool icon
Container(
width: 44,
height: 44,
decoration: BoxDecoration(
color: scheme.primaryContainer,
borderRadius: BorderRadius.circular(AppRadius.moduleTile),
),
child: Icon(_getToolIcon(tool), color: scheme.onPrimaryContainer, size: 22),
),
SizedBox(width: AppSpacing.md),
// Tool name (keep a stable width so it never wraps vertically)
ConstrainedBox(
constraints: const BoxConstraints(minWidth: 72, maxWidth: 96),
child: Text(
_getToolName(tool),
maxLines: 1,
overflow: TextOverflow.ellipsis,
style: context.textStyles.bodyLarge!.semiBold.withColor(scheme.onSurface),
),
),
SizedBox(width: AppSpacing.md),
// Live status (can get long; keep it on one line)
Expanded(
child: Text(
_getToolStatus(tool, provider),
maxLines: 1,
overflow: TextOverflow.ellipsis,
textAlign: TextAlign.right,
style: context.textStyles.bodyMedium!.withColor(scheme.onSurface.withValues(alpha: 0.7)),
),
),
SizedBox(width: AppSpacing.sm),
// Chevron
Icon(Icons.chevron_right, color: scheme.onSurface.withValues(alpha: 0.5), size: 24),
],
),
),
);
}

IconData _getToolIcon(ToolType tool) {
switch (tool) {
case ToolType.timer:
return Icons.access_time;
case ToolType.dice:
return Icons.casino;
case ToolType.score:
return Icons.emoji_events;
case ToolType.cards:
return Icons.style;
}
}

String _getToolName(ToolType tool) {
switch (tool) {
case ToolType.timer:
return 'Timer';
case ToolType.dice:
return 'Dice';
case ToolType.score:
return 'Score';
case ToolType.cards:
return 'Cards';
}
}

String _getToolStatus(ToolType tool, ActiveSessionProvider provider) {
final session = provider.session;
switch (tool) {
case ToolType.timer:
final seconds = session.timerRemainingSeconds;
final minutes = seconds ~/ 60;
final secs = seconds % 60;
return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
case ToolType.dice:
final result = session.diceLastResult;
return result.isNotEmpty ? 'Last: $result' : 'Active';
case ToolType.score:
return 'Game Active';
case ToolType.cards:
final deckName = session.cardsCurrentDeckName;
final remaining = session.cardsRemainingCount;
if (deckName.isNotEmpty) {
return '$deckName • $remaining left';
}
return '$remaining cards left';
}
}
}

/// Helper widget that wraps the pill badge for use in a custom header (like HomeScreen)
class ActiveToolsHeaderBadge extends StatelessWidget {
final ToolType? currentTool;

const ActiveToolsHeaderBadge({super.key, this.currentTool});

@override
Widget build(BuildContext context) {
return Consumer<ActiveSessionProvider>(
builder: (context, provider, _) {
final count = currentTool != null
? provider.activeToolsCountExcluding(currentTool!)
: provider.totalActiveToolsCount;

// Hide completely when no other tools are active
if (count == 0) return const SizedBox.shrink();

return GestureDetector(
onTap: () => _showActiveToolsBottomSheet(context, currentTool),
child: Container(
margin: EdgeInsets.only(right: AppSpacing.sm),
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
decoration: BoxDecoration(
color: AppColorTokens.activeToolsBadgeBackground,
borderRadius: BorderRadius.circular(20),
),
child: Row(
mainAxisSize: MainAxisSize.min,
children: [
const Icon(Icons.sports_esports, size: 18, color: Colors.white),
const SizedBox(width: 4),
Text(
'$count',
style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
),
],
),
),
);
},
);
}
}
