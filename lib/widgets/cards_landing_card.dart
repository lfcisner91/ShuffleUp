import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/models/deck_model.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/services/deck_service.dart';
import 'package:shuffleup/theme.dart';

/// Cards/Deck landing card for carousel preview
class CardsLandingCard extends StatefulWidget {
  const CardsLandingCard({super.key});

  @override
  State<CardsLandingCard> createState() => _CardsLandingCardState();
}

class _CardsLandingCardState extends State<CardsLandingCard> {
  final DeckService _deckService = DeckService();
  List<DeckModel> _decks = [];
  bool _isLoading = true;

  final List<Map<String, dynamic>> _fallbackDecks = [
    {
      'name': 'Icebreakers',
      'type': 'Prompts',
      'cardCount': 10,
      'description': 'Fun conversation starters',
      'icon': Icons.chat_bubble_outline,
    },
    {
      'name': 'Standard Poker',
      'type': 'Playing Cards',
      'cardCount': 52,
      'description': 'Classic 52-card deck',
      'icon': Icons.style,
    },
    {
      'name': 'Truth or Dare',
      'type': 'Party Game',
      'cardCount': 30,
      'description': 'Party game prompts',
      'icon': Icons.celebration,
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadDecks();
  }

  Future<void> _loadDecks() async {
    try {
      final decks = await _deckService.getAllDecks();
      if (!mounted) return;
      setState(() {
        _decks = decks;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _openCards() => context.push('/cards');

  void _endSessionAndChangeDeck() {
    if (mounted) {
      context.read<ActiveSessionProvider>().endCardsSession();
    }
    context.push('/cards');
  }

  String _getDeckTypeDisplayName(DeckType type) {
    switch (type) {
      case DeckType.prompts:
        return 'Prompts';
      case DeckType.poker:
        return 'Playing Cards';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final session = context.watch<ActiveSessionProvider>().session;

    final displayDecks = _decks.isNotEmpty
        ? _decks
            .map(
              (d) => {
                'id': d.id,
                'name': d.name,
                'type': _getDeckTypeDisplayName(d.type),
                'cardCount': d.cards.length,
                'description': '${d.cards.length} cards in deck',
                'icon': d.type == DeckType.prompts ? Icons.chat_bubble_outline : Icons.style,
              },
            )
            .toList()
        : _fallbackDecks;

    final previewDeck = displayDecks.isNotEmpty ? displayDecks.first : null;

    const double imageSize = 120;
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: AppSpacing.md),
          SizedBox(
            width: imageSize,
            height: imageSize,
            child: Center(
              child: Image.asset('assets/images/Prompt-deck_3x.png', width: imageSize, height: imageSize, fit: BoxFit.contain),
            ),
          ),
          SizedBox(height: AppSpacing.lg),
          Text('Card Decks', style: context.textStyles.headlineMedium!.copyWith(fontSize: AppTypeScale.moduleTitle).bold.withColor(scheme.primary)),
          SizedBox(height: AppSpacing.xs),
          Padding(
            padding: EdgeInsets.zero,
            child: Text(
              'Draw cards from custom or standard decks',
              style: context.textStyles.bodyMedium!.withColor(scheme.onSurface.withValues(alpha: 0.75)),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(height: AppSpacing.lg),

          if (session.cardsIsActive)
            Padding(
              padding: EdgeInsets.zero,
              child: Container(
                width: double.infinity,
                padding: AppSpacing.paddingLg,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      session.cardsCurrentDeckName,
                      style: context.textStyles.titleMedium!.semiBold.withColor(scheme.onSurface),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Game in Progress',
                      style: context.textStyles.bodyLarge!.bold.withColor(scheme.onSurface),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 2),
                    Text(
                      '${session.cardsRemainingCount} cards remaining',
                      style: context.textStyles.bodyMedium!.withColor(scheme.onSurfaceVariant.withValues(alpha: 0.85)),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: AppSpacing.lg),
                    SizedBox(
                      width: double.infinity,
                      child: GestureDetector(
                        onTap: _openCards,
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppPrimaryCtaColors.forSession(isSessionActive: true).background,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            boxShadow: AppShadows.button,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Resume Game',
                                style: GoogleFonts.bubblegumSans(textStyle: context.textStyles.titleMedium!.semiBold.withColor(AppPrimaryCtaColors.forSession(isSessionActive: true).foreground)),
                              ),
                              SizedBox(width: AppSpacing.sm),
                              Icon(Icons.arrow_forward_rounded, size: 20, color: AppPrimaryCtaColors.forSession(isSessionActive: true).foreground),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: AppSpacing.sm),
                    Center(
                      child: GestureDetector(
                        onTap: _endSessionAndChangeDeck,
                        child: Text(
                           'Change Deck',
                           style: context.textStyles.labelLarge!.semiBold.copyWith(
                             color: AppColorTokens.primaryButtonForeground,
                             decoration: TextDecoration.underline,
                             decorationColor: AppColorTokens.primaryButtonForeground,
                             letterSpacing: 0,
                           ),
                         ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Padding(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Available Decks',
                    style: context.textStyles.labelSmall!.semiBold.withColor(scheme.onSurfaceVariant.withValues(alpha: 0.75)),
                  ),
                  SizedBox(height: AppSpacing.sm),
                  if (_isLoading)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: CircularProgressIndicator(color: scheme.primary, strokeWidth: 2),
                      ),
                    )
                  else if (previewDeck != null)
                    GestureDetector(
                      onTap: _openCards,
                      child: Container(
                        padding: EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: scheme.primary.withValues(alpha: 0.30), width: 2),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 40,
                              height: 40,
                              child: Center(
                                child: Icon(previewDeck['icon'] as IconData, size: 22, color: scheme.primary),
                              ),
                            ),
                            SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(previewDeck['name'] as String, style: context.textStyles.bodyMedium!.semiBold.withColor(scheme.onSurface)),
                                  Text(
                                    '${previewDeck['type']} • ${previewDeck['cardCount']} cards',
                                    style: context.textStyles.labelSmall!.withColor(scheme.onSurfaceVariant.withValues(alpha: 0.80)),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.check_circle, color: scheme.primary, size: 20),
                          ],
                        ),
                      ),
                    ),
                  if (displayDecks.length > 1)
                    Padding(
                      padding: EdgeInsets.only(top: AppSpacing.xs),
                      child: Text(
                        '+${displayDecks.length - 1} more deck${displayDecks.length > 2 ? 's' : ''} available',
                        style: context.textStyles.labelSmall!.withColor(scheme.onSurfaceVariant.withValues(alpha: 0.60)),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: AppSpacing.md),
            Padding(
              padding: EdgeInsets.zero,
              child: SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: _openCards,
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppPrimaryCtaColors.forSession(isSessionActive: false).background,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      boxShadow: [
                        BoxShadow(
                          color: AppPrimaryCtaColors.forSession(isSessionActive: false).background.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          size: 22,
                          color: AppPrimaryCtaColors.forSession(isSessionActive: false).foreground,
                        ),
                        SizedBox(width: AppSpacing.sm),
                        Text(
                          'Browse & Draw Cards',
                          style: context.textStyles.titleMedium!.semiBold.withColor(AppPrimaryCtaColors.forSession(isSessionActive: false).foreground),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],

          SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}
