import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shuffleup/models/active_session_model.dart';
import 'package:shuffleup/models/deck_model.dart';
import 'package:shuffleup/providers/active_session_provider.dart';
import 'package:shuffleup/services/audio_service.dart';
import 'package:shuffleup/services/deck_service.dart';
import 'package:shuffleup/services/haptic_service.dart';
import 'package:shuffleup/services/user_stats_service.dart';
import 'package:shuffleup/theme.dart';
import 'package:shuffleup/widgets/active_tools_widgets.dart';

/// Cards tool content (for carousel page)
class CardsToolContent extends StatefulWidget {
  final String? initialDeckId;

  const CardsToolContent({super.key, this.initialDeckId});

  @override
  State<CardsToolContent> createState() => _CardsToolContentState();
}

class _CardsToolContentState extends State<CardsToolContent> with SingleTickerProviderStateMixin {
  final DeckService _deckService = DeckService();
  final AudioService _audioService = AudioService();
  final HapticService _hapticService = HapticService();
  final UserStatsService _statsService = UserStatsService();
  final Random _random = Random();

  late AnimationController _controller;
  late Animation<double> _animation;

  List<DeckModel> _allDecks = [];
  DeckModel? _selectedDeck;
  String? _currentCard;
  List<String> _remainingCards = [];
  List<String> _recentCards = [];
  bool _isLoading = true;
  bool _showDeckSelection = true;
  bool _restoredFromSession = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 300), vsync: this, value: 1.0);
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _loadDecks();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadDecks() async {
    setState(() => _isLoading = true);

    await _deckService.initializeDefaultDecks();
    final allDecks = await _deckService.getAllDecks();

    final session = context.read<ActiveSessionProvider>().session;
    final hasActiveSession = session.cardsIsActive && session.cardsCurrentDeckName.isNotEmpty;

    setState(() {
      _allDecks = allDecks;
      _selectedDeck = null;
      _remainingCards = [];
      _currentCard = null;
      _showDeckSelection = true;

      if (hasActiveSession && !_restoredFromSession) {
        final activeDeck = allDecks.where((d) => d.name == session.cardsCurrentDeckName).firstOrNull;
        if (activeDeck != null) {
          _selectedDeck = activeDeck;
          final drawnCount = activeDeck.cards.length - session.cardsRemainingCount;
          _remainingCards = List.from(activeDeck.cards)..shuffle(_random);
          if (drawnCount > 0 && _remainingCards.length > session.cardsRemainingCount) {
            _remainingCards = _remainingCards.sublist(0, session.cardsRemainingCount);
          }
          if (session.cardsCurrentCard.isNotEmpty) {
            _currentCard = session.cardsCurrentCard;
          }
          _showDeckSelection = false;
          _restoredFromSession = true;
        }
      } else if (widget.initialDeckId != null && allDecks.isNotEmpty) {
        final initialDeck = allDecks.where((d) => d.id == widget.initialDeckId).firstOrNull;
        if (initialDeck != null) {
          _selectedDeck = initialDeck;
          _remainingCards = List.from(_selectedDeck!.cards)..shuffle(_random);
          _showDeckSelection = false;
        }
      }
      _isLoading = false;
    });

    if (_selectedDeck != null) {
      final recentCards = await _deckService.getRecentCards(_selectedDeck!.id);
      if (mounted) {
        setState(() => _recentCards = recentCards);
      }
    }
  }

  void _selectDeck(DeckModel deck) async {
    final recentCards = await _deckService.getRecentCards(deck.id);
    setState(() {
      _selectedDeck = deck;
      _remainingCards = List.from(deck.cards)..shuffle(_random);
      _currentCard = null;
      _recentCards = recentCards;
      _showDeckSelection = false;
    });
    if (mounted) {
      context.read<ActiveSessionProvider>().activateCards(deckName: deck.name, cardCount: deck.cards.length);
    }
    _hapticService.light();
  }

  void _resumeActiveSession(DeckModel deck, String currentCard, int remainingCount) async {
    final recentCards = await _deckService.getRecentCards(deck.id);
    setState(() {
      _selectedDeck = deck;
      _remainingCards = List.from(deck.cards)..shuffle(_random);
      if (remainingCount < _remainingCards.length) {
        _remainingCards = _remainingCards.sublist(0, remainingCount);
      }
      _currentCard = currentCard.isNotEmpty ? currentCard : null;
      _recentCards = recentCards;
      _showDeckSelection = false;
      _restoredFromSession = true;
    });
    _hapticService.light();
  }

  void _backToDeckSelection() {
    setState(() {
      _showDeckSelection = true;
      _selectedDeck = null;
      _currentCard = null;
      _remainingCards = [];
      _recentCards = [];
    });
    _hapticService.light();
  }

  void _drawCard() {
    if (_selectedDeck == null) return;

    if (_remainingCards.isEmpty) {
      _hapticService.light();
      return;
    }

    _controller.reverse(from: 1.0).then((_) {
      setState(() {
        _currentCard = _remainingCards.removeAt(0);
        _recentCards.insert(0, _currentCard!);
        if (_recentCards.length > 5) {
          _recentCards = _recentCards.sublist(0, 5);
        }
      });

      _deckService.saveRecentCards(_selectedDeck!.id, _recentCards);
      if (mounted) {
        final provider = context.read<ActiveSessionProvider>();
        provider.updateCardsRemaining(_remainingCards.length);
        provider.updateCurrentCard(_currentCard!);
      }
      _controller.forward();
      _hapticService.light();
      _audioService.playCardDraw();
    }).catchError((e) {
      debugPrint('Failed to draw card: $e');
    });
  }

  void _shuffleDeck() {
    if (_selectedDeck == null) return;

    setState(() {
      _remainingCards.shuffle(_random);
      _currentCard = null;
    });
    _hapticService.medium();
    _audioService.playCardShuffle();
    _statsService.addCardsShuffle(_selectedDeck!.name);
  }

  bool get _isDeckEmpty => _remainingCards.isEmpty && _currentCard != null;

  void _changeDeck() {
    if (mounted) {
      context.read<ActiveSessionProvider>().endCardsSession();
    }
    setState(() {
      _showDeckSelection = true;
      _selectedDeck = null;
      _currentCard = null;
      _remainingCards = [];
      _recentCards = [];
      _restoredFromSession = false;
    });
    _hapticService.light();
  }

  void _resetDeck() {
    if (_selectedDeck == null) return;

    if (mounted) {
      context.read<ActiveSessionProvider>().endCardsSession();
    }
    _deckService.clearRecentCards(_selectedDeck!.id);

    setState(() {
      _showDeckSelection = true;
      _selectedDeck = null;
      _currentCard = null;
      _remainingCards = [];
      _recentCards = [];
      _restoredFromSession = false;
    });
    _hapticService.light();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: scheme.secondary));
    }

    if (_showDeckSelection) {
      return SingleChildScrollView(padding: EdgeInsets.zero, child: _buildDeckSelectionView());
    }

    return _buildGameView();
  }

  Widget _buildDeckSelectionView() {
    final scheme = context.colors;
    const horizontalMargin = 24.0;

    final pokerDeck = _allDecks.where((d) => d.type == DeckType.poker).firstOrNull;
    final promptDecks = _allDecks.where((d) => d.type == DeckType.prompts).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: horizontalMargin),
            child: Text('Select a Deck', style: context.textStyles.headlineSmall!.bold.withColor(scheme.primary)),
          ),
          SizedBox(height: AppSpacing.md),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalMargin),
            child: DeckSelectionInfoBanner(),
          ),
          SizedBox(height: AppSpacing.md),
          if (pokerDeck != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: horizontalMargin),
              child: _buildDeckCard(pokerDeck, _iconForDeck(pokerDeck)),
            ),
            SizedBox(height: AppSpacing.sm),
          ],
          ...promptDecks.map((deck) => Padding(
            padding: const EdgeInsets.fromLTRB(horizontalMargin, 0, horizontalMargin, AppSpacing.sm),
            child: _buildDeckCard(deck, _iconForDeck(deck)),
          )),
        ],
      ),
    );
  }

  IconData _iconForDeck(DeckModel deck) => deckIconForDeckName(deck.name);

  Widget _buildDeckCard(DeckModel deck, IconData icon) {
    final scheme = context.colors;
    final isPoker = deck.type == DeckType.poker;

    final session = context.watch<ActiveSessionProvider>().session;
    final isActiveSession = session.cardsIsActive && session.cardsCurrentDeckName == deck.name;
    final remainingCount = session.cardsRemainingCount;
    final currentCard = session.cardsCurrentCard;

    return GestureDetector(
      onTap: () {
        if (isActiveSession) {
          _resumeActiveSession(deck, currentCard, remainingCount);
        } else {
          _selectDeck(deck);
        }
      },
      child: Container(
        width: double.infinity,
        padding: AppSpacing.paddingMd,
        decoration: BoxDecoration(
          color: isActiveSession ? scheme.secondary : (isPoker ? scheme.primary : scheme.surface),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: isActiveSession ? scheme.secondary : scheme.primary, width: 2),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: AppColorTokens.primaryButtonForeground, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          deck.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.bodyLarge!.semiBold.withColor(
                            isActiveSession ? scheme.onSecondary : (isPoker ? scheme.onPrimary : scheme.onSurface),
                          ),
                        ),
                      ),
                      if (isActiveSession) ...[
                        SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('IN PROGRESS', style: context.textStyles.labelSmall!.semiBold.withColor(scheme.onSecondary)),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isActiveSession ? '$remainingCount cards left' : (deck.description.isNotEmpty ? deck.description : '${deck.cards.length} cards'),
                    style: context.textStyles.bodySmall!.withColor(
                      isActiveSession
                          ? scheme.onSecondary.withValues(alpha: 0.8)
                          : (isPoker ? scheme.onPrimary.withValues(alpha: 0.8) : scheme.onSurface.withValues(alpha: 0.65)),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 56,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isActiveSession)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Resume', maxLines: 1, overflow: TextOverflow.ellipsis, style: context.textStyles.bodySmall!.semiBold.withColor(scheme.onSecondary)),
                    ),
                  Icon(Icons.chevron_right, color: isActiveSession ? scheme.onSecondary : (isPoker ? scheme.onPrimary : scheme.primary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameView() {
    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        _CurrentDeckSubtitleBar(deckName: _selectedDeck?.name ?? 'Current Deck', onChange: _changeDeck),
        Expanded(
          child: SingleChildScrollView(
            padding: AppInsets.page,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(height: AppSpacing.lg),
                FadeTransition(opacity: _animation, child: _buildCardDisplay()),
                SizedBox(height: AppSpacing.lg),
                Text(
                  '${_remainingCards.length} cards remaining',
                  style: context.textStyles.bodySmall!.withColor(context.colors.onSurface.withValues(alpha: 0.65)),
                ),
                SizedBox(height: AppSpacing.md),
                Column(
                  children: [
                    SizedBox(
                      height: 56,
                      width: double.infinity,
                      child: FilledButton(onPressed: _drawCard, child: const Text('Draw Card')),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: OutlinedButton(
                              onPressed: _shuffleDeck,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColorTokens.primaryButtonForeground,
                                side: const BorderSide(color: AppColorTokens.primaryButtonForeground, width: 2),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9999)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.shuffle, size: 18),
                                  SizedBox(width: AppSpacing.xs),
                                  const Text('Reshuffle'),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: OutlinedButton(
                              onPressed: _resetDeck,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColorTokens.primaryButtonForeground,
                                side: const BorderSide(color: AppColorTokens.primaryButtonForeground, width: 2),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9999)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.refresh, size: 18),
                                  SizedBox(width: AppSpacing.xs),
                                  const Text('Reset'),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (_recentCards.isNotEmpty) ...[
                  SizedBox(height: AppSpacing.lg),
                  _buildRecentCardsSection(context.colors),
                ],
                SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentCardsSection(ColorScheme scheme) {
    final titleInk = scheme.onSurface.withValues(alpha: 0.88);
    final iconBg = scheme.surfaceContainerHighest;
    final iconInk = scheme.primary.withValues(alpha: 0.65);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Recent Cards', style: context.textStyles.titleMedium!.semiBold.withColor(titleInk)),
        SizedBox(height: AppSpacing.sm),
        ...List.generate(_recentCards.length, (index) {
          return Padding(
            padding: EdgeInsets.only(bottom: index < _recentCards.length - 1 ? AppSpacing.md : 0),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                  child: Center(child: Icon(Icons.style, size: 20, color: iconInk)),
                ),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    _recentCards[index],
                    style: context.textStyles.bodyMedium!.medium.withColor(scheme.onSurface.withValues(alpha: 0.92)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  double get _cardDisplayHeight => _selectedDeck?.type == DeckType.poker ? 280.0 : 200.0;

  Widget _buildFixedCardSurface({required Widget child, required double height}) {
    final scheme = context.colors;
    return Padding(
      padding: EdgeInsets.zero,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: Material(
          color: Colors.white,
          elevation: 4,
          shadowColor: scheme.shadow.withValues(alpha: 0.18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: scheme.outline.withValues(alpha: 0.22), width: 1),
          ),
          child: Padding(padding: const EdgeInsets.all(16), child: Center(child: child)),
        ),
      ),
    );
  }

  TextStyle _promptTextStyle() => context.textStyles.bodyMedium!.copyWith(fontSize: 34, color: AppColorTokens.primary);

  Widget _buildCardDisplay() {
    if (_selectedDeck == null) return const SizedBox.shrink();

    if (_isDeckEmpty) {
      return _buildEmptyDeckState();
    }

    final isPoker = _selectedDeck!.type == DeckType.poker;
    if (_currentCard == null) {
      return isPoker ? _buildPokerCardBack() : _buildPromptCardBack();
    }

    return isPoker ? _buildPokerCard(_currentCard!) : _buildPromptCard(_currentCard!);
  }

  Widget _buildEmptyDeckState() {
    const mutedTextColor = Color(0xFF7A7974);
    return _buildFixedCardSurface(
      height: _cardDisplayHeight,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.layers_clear, size: 44, color: mutedTextColor),
          const SizedBox(height: 10),
          Text('Deck empty!', style: context.textStyles.titleMedium!.semiBold.withColor(mutedTextColor), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text('Tap Reset to start over', style: context.textStyles.bodySmall!.withColor(mutedTextColor), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildPokerCardBack() {
    const mutedTextColor = Color(0xFF7A7974);
    return _buildFixedCardSurface(
      height: _cardDisplayHeight,
      child: Text(
        'Tap Draw Card to begin',
        style: _promptTextStyle().copyWith(color: mutedTextColor),
        textAlign: TextAlign.center,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildPromptCardBack() {
    const mutedTextColor = Color(0xFF7A7974);
    const text = 'Tap Draw Card to begin';
    return _buildFixedCardSurface(
      height: _cardDisplayHeight,
      child: Text(text, style: _promptTextStyle().copyWith(color: mutedTextColor), textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis),
    );
  }

  Widget _buildPokerCard(String card) {
    final suit = card.substring(card.length - 1);
    final rank = card.substring(0, card.length - 1);
    final isRed = suit == '♥' || suit == '♦';
    final ink = isRed ? const Color(0xFF9E2A2B) : const Color(0xFF1B1B1B);

    return _buildFixedCardSurface(
      height: _cardDisplayHeight,
      child: Text('$rank$suit', style: context.textStyles.displayLarge!.copyWith(height: 1, color: ink), textAlign: TextAlign.center),
    );
  }

  Widget _buildPromptCard(String prompt) {
    final icon = _selectedDeck == null ? Icons.style : deckIconForDeckName(_selectedDeck!.name);

    return _buildFixedCardSurface(
      height: _cardDisplayHeight,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(color: AppColorTokens.primaryButtonForeground, shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: 30),
              ),
              const SizedBox(height: 2),
              Text(prompt, style: _promptTextStyle(), textAlign: TextAlign.center, maxLines: 5, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}

IconData deckIconForDeckName(String deckName) {
  final name = deckName.trim().toLowerCase();
  if (name == 'standard deck') return Icons.local_play;
  if (name == 'guessing categories') return Icons.question_mark;
  if (name == 'act it out') return Icons.theater_comedy;
  if (name == 'act it out or describe') return Icons.bolt;
  if (name == 'describe the word') return Icons.chat_bubble_outline;
  return Icons.style;
}

class DeckSelectionInfoBanner extends StatelessWidget {
  const DeckSelectionInfoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColorTokens.decksInfoBannerBackground, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(color: AppColorTokens.primaryButtonForeground, shape: BoxShape.circle),
            child: const Icon(Icons.info_outline, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Select a deck to start playing. Each deck contains different types of prompts and challenges for your game session.',
              style: context.textStyles.bodyMedium!.withSize(14).withColor(AppColorTokens.decksInfoBannerText),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentDeckSubtitleBar extends StatelessWidget {
  final String deckName;
  final VoidCallback onChange;

  const _CurrentDeckSubtitleBar({required this.deckName, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    const muted = Color(0xFF6B7280);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: scheme.surface, border: Border(bottom: BorderSide(color: scheme.outline.withValues(alpha: 0.40), width: 1))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                const Text('Current Deck:', style: TextStyle(color: muted)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    deckName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onChange,
            child: Row(
              children: [
                Text(
                  'Change',
                  style: const TextStyle().copyWith(
                    color: AppColorTokens.primaryButtonForeground,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColorTokens.primaryButtonForeground,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward, color: AppColorTokens.primaryButtonForeground, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Card deck screen for poker and prompts
class CardsScreen extends StatefulWidget {
  const CardsScreen({super.key});

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> with SingleTickerProviderStateMixin {
  final DeckService _deckService = DeckService();
  final AudioService _audioService = AudioService();
  final HapticService _hapticService = HapticService();
  final UserStatsService _statsService = UserStatsService();
  final Random _random = Random();

  late AnimationController _controller;
  late Animation<double> _animation;

  List<DeckModel> _allDecks = [];
  DeckModel? _selectedDeck;
  String? _currentCard;
  List<String> _remainingCards = [];
  List<String> _recentCards = [];
  bool _isLoading = true;
  bool _showDeckSelection = true;
  bool _restoredFromSession = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 300), vsync: this, value: 1.0);
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _loadDecks();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadDecks() async {
    setState(() => _isLoading = true);

    await _deckService.initializeDefaultDecks();
    final allDecks = await _deckService.getAllDecks();

    final session = context.read<ActiveSessionProvider>().session;
    final hasActiveSession = session.cardsIsActive && session.cardsCurrentDeckName.isNotEmpty;

    setState(() {
      _allDecks = allDecks;
      _selectedDeck = null;
      _remainingCards = [];
      _currentCard = null;
      _showDeckSelection = true;

      if (hasActiveSession && !_restoredFromSession) {
        final activeDeck = allDecks.where((d) => d.name == session.cardsCurrentDeckName).firstOrNull;
        if (activeDeck != null) {
          _selectedDeck = activeDeck;
          final drawnCount = activeDeck.cards.length - session.cardsRemainingCount;
          _remainingCards = List.from(activeDeck.cards)..shuffle(_random);
          if (drawnCount > 0 && _remainingCards.length > session.cardsRemainingCount) {
            _remainingCards = _remainingCards.sublist(0, session.cardsRemainingCount);
          }
          if (session.cardsCurrentCard.isNotEmpty) {
            _currentCard = session.cardsCurrentCard;
          }
          _showDeckSelection = false;
          _restoredFromSession = true;
        }
      }
      _isLoading = false;
    });

    if (_selectedDeck != null) {
      final recentCards = await _deckService.getRecentCards(_selectedDeck!.id);
      if (mounted) {
        setState(() => _recentCards = recentCards);
      }
    }
  }

  void _selectDeck(DeckModel deck) async {
    final recentCards = await _deckService.getRecentCards(deck.id);
    setState(() {
      _selectedDeck = deck;
      _remainingCards = List.from(deck.cards)..shuffle(_random);
      _currentCard = null;
      _recentCards = recentCards;
      _showDeckSelection = false;
    });
    if (mounted) {
      context.read<ActiveSessionProvider>().activateCards(deckName: deck.name, cardCount: deck.cards.length);
    }
    _hapticService.light();
  }

  void _resumeActiveSession(DeckModel deck, String currentCard, int remainingCount) async {
    final recentCards = await _deckService.getRecentCards(deck.id);
    setState(() {
      _selectedDeck = deck;
      _remainingCards = List.from(deck.cards)..shuffle(_random);
      if (remainingCount < _remainingCards.length) {
        _remainingCards = _remainingCards.sublist(0, remainingCount);
      }
      _currentCard = currentCard.isNotEmpty ? currentCard : null;
      _recentCards = recentCards;
      _showDeckSelection = false;
      _restoredFromSession = true;
    });
    _hapticService.light();
  }

  void _backToDeckSelection() {
    setState(() {
      _showDeckSelection = true;
      _selectedDeck = null;
      _currentCard = null;
      _remainingCards = [];
      _recentCards = [];
    });
    _hapticService.light();
  }

  void _drawCard() {
    if (_selectedDeck == null) return;

    if (_remainingCards.isEmpty) {
      _hapticService.light();
      return;
    }

    _controller.reverse(from: 1.0).then((_) {
      setState(() {
        _currentCard = _remainingCards.removeAt(0);
        _recentCards.insert(0, _currentCard!);
        if (_recentCards.length > 5) {
          _recentCards = _recentCards.sublist(0, 5);
        }
      });

      _deckService.saveRecentCards(_selectedDeck!.id, _recentCards);
      if (mounted) {
        final provider = context.read<ActiveSessionProvider>();
        provider.updateCardsRemaining(_remainingCards.length);
        provider.updateCurrentCard(_currentCard!);
      }
      _controller.forward();
      _hapticService.light();
      _audioService.playCardDraw();
    }).catchError((e) {
      debugPrint('Failed to draw card: $e');
    });
  }

  void _shuffleDeck() {
    if (_selectedDeck == null) return;

    setState(() {
      _remainingCards.shuffle(_random);
      _currentCard = null;
    });
    _hapticService.medium();
    _audioService.playCardShuffle();
    _statsService.addCardsShuffle(_selectedDeck!.name);
  }

  bool get _isDeckEmptyFullScreen => _remainingCards.isEmpty && _currentCard != null;

  void _resetDeck() {
    if (_selectedDeck == null) return;

    if (mounted) {
      context.read<ActiveSessionProvider>().endCardsSession();
    }
    _deckService.clearRecentCards(_selectedDeck!.id);

    setState(() {
      _showDeckSelection = true;
      _selectedDeck = null;
      _currentCard = null;
      _remainingCards = [];
      _recentCards = [];
      _restoredFromSession = false;
    });
    _hapticService.light();
  }

  @override
  Widget build(BuildContext context) {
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
        title: const Text('Cards'),
        centerTitle: true,
        actions: const [
          ActiveToolsPillBadge(currentTool: ToolType.cards),
          SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: _isLoading ? const Center(child: CircularProgressIndicator()) : _showDeckSelection ? _buildDeckSelectionScreen() : _buildGameScreen(),
      ),
    );
  }

  Widget _buildDeckSelectionScreen() {
    final pokerDeck = _allDecks.where((d) => d.type == DeckType.poker).firstOrNull;
    final promptDecks = _allDecks.where((d) => d.type == DeckType.prompts).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, AppSpacing.lg, 24, AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Select a Deck', style: context.textStyles.headlineSmall!.bold),
          SizedBox(height: AppSpacing.md),
          const DeckSelectionInfoBanner(),
          SizedBox(height: AppSpacing.md),
          if (pokerDeck != null) ...[
            _buildDeckSelectionCard(pokerDeck, deckIconForDeckName(pokerDeck.name)),
            SizedBox(height: AppSpacing.md),
          ],
          ...promptDecks.map((deck) => Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.md),
            child: _buildDeckSelectionCard(deck, deckIconForDeckName(deck.name)),
          )),
        ],
      ),
    );
  }

  Widget _buildDeckSelectionCard(DeckModel deck, IconData icon) {
    final scheme = Theme.of(context).colorScheme;
    final isPoker = deck.type == DeckType.poker;

    final session = context.watch<ActiveSessionProvider>().session;
    final isActiveSession = session.cardsIsActive && session.cardsCurrentDeckName == deck.name;
    final remainingCount = session.cardsRemainingCount;
    final currentCard = session.cardsCurrentCard;

    return GestureDetector(
      onTap: () {
        if (isActiveSession) {
          _resumeActiveSession(deck, currentCard, remainingCount);
        } else {
          _selectDeck(deck);
        }
      },
      child: Container(
        width: double.infinity,
        padding: AppSpacing.paddingLg,
        decoration: BoxDecoration(
          color: isActiveSession ? scheme.secondary : (isPoker ? scheme.primary : scheme.surface),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: isActiveSession ? scheme.secondary : scheme.primary, width: 2),
          boxShadow: [
            BoxShadow(color: scheme.shadow.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 6)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(color: AppColorTokens.primaryButtonForeground, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          deck.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.titleMedium!.semiBold.withColor(
                            isActiveSession ? scheme.onSecondary : (isPoker ? scheme.onPrimary : scheme.onSurface),
                          ),
                        ),
                      ),
                      if (isActiveSession) ...[
                        SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text('IN PROGRESS', style: context.textStyles.labelSmall!.semiBold.withColor(scheme.onSecondary)),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (!isActiveSession && deck.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      deck.description,
                      style: context.textStyles.bodyMedium!.withColor(isPoker ? scheme.onPrimary.withValues(alpha: 0.8) : scheme.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    isActiveSession ? '$remainingCount cards remaining' : '${deck.cards.length} cards',
                    style: context.textStyles.bodySmall!.withColor(
                      isActiveSession
                          ? scheme.onSecondary.withValues(alpha: 0.8)
                          : (isPoker ? scheme.onPrimary.withValues(alpha: 0.7) : scheme.onSurfaceVariant.withValues(alpha: 0.8)),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 64,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isActiveSession)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Resume', maxLines: 1, overflow: TextOverflow.ellipsis, style: context.textStyles.bodySmall!.semiBold.withColor(scheme.onSecondary)),
                    ),
                  Icon(Icons.chevron_right, color: isActiveSession ? scheme.onSecondary : (isPoker ? scheme.onPrimary : scheme.primary), size: 28),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameScreen() {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
          child: Row(
            children: [
              IconButton(onPressed: _backToDeckSelection, icon: const Icon(Icons.arrow_back), tooltip: 'Back to deck selection'),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_selectedDeck?.name ?? 'Card Deck', style: context.textStyles.titleMedium!.semiBold),
                    if (_selectedDeck?.description.isNotEmpty ?? false)
                      Text(_selectedDeck!.description, style: context.textStyles.bodySmall!.withColor(scheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: AppInsets.page,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(height: AppSpacing.lg),
                Center(child: FadeTransition(opacity: _animation, child: _buildCardDisplayFullScreen())),
                SizedBox(height: AppSpacing.lg),
                Text('${_remainingCards.length} cards remaining', style: context.textStyles.bodySmall!.withColor(scheme.onSurfaceVariant)),
                SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _shuffleDeck,
                        style: OutlinedButton.styleFrom(
                          padding: AppSpacing.verticalMd,
                          foregroundColor: AppColorTokens.primaryButtonForeground,
                          side: const BorderSide(color: AppColorTokens.primaryButtonForeground, width: 2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9999)),
                        ),
                        child: const Text('Shuffle'),
                      ),
                    ),
                    SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: _drawCard,
                        style: FilledButton.styleFrom(padding: AppSpacing.verticalMd),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.layers, size: 18),
                            SizedBox(width: AppSpacing.xs),
                            const Text('Draw Card'),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _resetDeck,
                        style: OutlinedButton.styleFrom(
                          padding: AppSpacing.verticalMd,
                          foregroundColor: AppColorTokens.primaryButtonForeground,
                          side: const BorderSide(color: AppColorTokens.primaryButtonForeground, width: 2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9999)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.refresh, size: 16),
                            SizedBox(width: AppSpacing.xs),
                            const Text('Reset'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_recentCards.isNotEmpty) ...[
                  SizedBox(height: AppSpacing.xl),
                  _buildRecentCardsSectionFullScreen(scheme),
                ],
                SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentCardsSectionFullScreen(ColorScheme scheme) {
    final titleInk = scheme.onSurface.withValues(alpha: 0.88);
    final iconBg = scheme.surfaceContainerHighest;
    final iconInk = scheme.primary.withValues(alpha: 0.65);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Recent Cards', style: context.textStyles.titleMedium!.semiBold.withColor(titleInk)),
        SizedBox(height: AppSpacing.sm),
        ...List.generate(_recentCards.length, (index) {
          return Padding(
            padding: EdgeInsets.only(bottom: index < _recentCards.length - 1 ? AppSpacing.md : 0),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                  child: Center(child: Icon(Icons.style, size: 20, color: iconInk)),
                ),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    _recentCards[index],
                    style: context.textStyles.bodyMedium!.medium.withColor(scheme.onSurface.withValues(alpha: 0.92)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCardDisplayFullScreen() {
    if (_isDeckEmptyFullScreen) {
      return _buildEmptyDeckStateFullScreen();
    }

    if (_currentCard == null) {
      if (_selectedDeck?.type == DeckType.poker) {
        return _buildPokerCardBackFullScreen();
      } else {
        return _buildPromptCardBackFullScreen();
      }
    }

    if (_selectedDeck?.type == DeckType.poker) {
      return _buildPokerCard(_currentCard!);
    } else {
      return _buildPromptCardFullScreen(_currentCard!);
    }
  }

  Widget _buildEmptyDeckStateFullScreen() {
    const mutedTextColor = Color(0xFF7A7974);
    const creamBackground = Color(0xFFFAF8F5);
    final isPoker = _selectedDeck?.type == DeckType.poker;

    return Container(
      width: isPoker ? 180.0 : double.infinity,
      constraints: isPoker ? null : const BoxConstraints(maxWidth: 400, minHeight: 250),
      height: isPoker ? 260.0 : null,
      padding: AppSpacing.paddingXl,
      decoration: BoxDecoration(
        color: creamBackground,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: mutedTextColor.withValues(alpha: 0.4), width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.layers_clear, size: 48, color: mutedTextColor),
          SizedBox(height: AppSpacing.md),
          Text('Deck empty!', style: context.textStyles.titleLarge!.semiBold.withColor(mutedTextColor), textAlign: TextAlign.center),
          SizedBox(height: AppSpacing.xs),
          Text('Tap Reset to start over', style: context.textStyles.bodyMedium!.withColor(mutedTextColor), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildPokerCardBackFullScreen() {
    const brandTeal = Color(0xFF335C67);

    return Container(
      width: 180,
      height: 260,
      decoration: BoxDecoration(
        color: brandTeal,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: const Color(0xFF28251D), width: 2.5),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Center(child: Icon(Icons.style, size: 72, color: Colors.white.withValues(alpha: 0.85))),
    );
  }

  Widget _buildPromptCardBackFullScreen() {
    const mutedTextColor = Color(0xFF7A7974);
    const creamBackground = Color(0xFFFAF8F5);

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 400, minHeight: 250),
      padding: AppSpacing.paddingXl,
      decoration: BoxDecoration(
        color: creamBackground,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: mutedTextColor.withValues(alpha: 0.25), width: 2),
      ),
      child: Center(
        child: Text('Tap Draw Card to begin', style: context.textStyles.titleLarge!.withColor(mutedTextColor), textAlign: TextAlign.center),
      ),
    );
  }

  Widget _buildPokerCard(String card) {
    final suit = card.substring(card.length - 1);
    final rank = card.substring(0, card.length - 1);
    final isRed = suit == '♥' || suit == '♦';
    final cardColor = isRed ? const Color(0xFF9E2A2B) : const Color(0xFF28251D);

    return Container(
      width: 180,
      height: 260,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: const Color(0xFF28251D), width: 2.5),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 12,
            left: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(rank, style: context.textStyles.titleSmall!.copyWith(color: cardColor, height: 1)),
                Text(suit, style: context.textStyles.bodySmall!.copyWith(color: cardColor, height: 1)),
              ],
            ),
          ),
          Center(child: Text(suit, style: context.textStyles.displayLarge!.copyWith(color: cardColor))),
          Positioned(
            bottom: 12,
            right: 12,
            child: Transform.rotate(
              angle: 3.14159,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(rank, style: context.textStyles.titleSmall!.copyWith(color: cardColor, height: 1)),
                  Text(suit, style: context.textStyles.bodySmall!.copyWith(color: cardColor, height: 1)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromptCardFullScreen(String prompt) {
    final icon = _selectedDeck == null ? Icons.style : deckIconForDeckName(_selectedDeck!.name);

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 400),
      padding: AppSpacing.paddingXl,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Theme.of(context).colorScheme.primaryContainer, Theme.of(context).colorScheme.secondaryContainer],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(color: AppColorTokens.primaryButtonForeground, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 30),
          ),
          const SizedBox(height: 4),
          Text(prompt, style: context.textStyles.headlineMedium!.semiBold.withColor(Theme.of(context).colorScheme.onPrimaryContainer), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
