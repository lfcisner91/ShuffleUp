import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shuffleup/theme.dart';
import 'package:shuffleup/widgets/active_tools_widgets.dart';
import 'package:shuffleup/widgets/banner_ad_widget.dart';
import 'package:shuffleup/widgets/cards_landing_card.dart';
import 'package:shuffleup/widgets/dice_landing_card.dart';
import 'package:shuffleup/widgets/recent_activity_section.dart';
import 'package:shuffleup/widgets/score_landing_card.dart';
import 'package:shuffleup/widgets/timer_landing_card.dart';

/// Home screen with 5-page carousel
class HomeScreen extends StatefulWidget {
  final ValueNotifier<int>? pageNotifier;

  const HomeScreen({super.key, this.pageNotifier});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final PageController _pageController = PageController(viewportFraction: 1.0);
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    widget.pageNotifier?.addListener(_onExternalPageChange);
  }

  @override
  void dispose() {
    widget.pageNotifier?.removeListener(_onExternalPageChange);
    _pageController.dispose();
    super.dispose();
  }

  void _onExternalPageChange() {
    final targetPage = widget.pageNotifier?.value ?? 0;
    if (targetPage != _currentPage && _pageController.hasClients) {
      _navigateToPage(targetPage);
    }
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    widget.pageNotifier?.value = page;
  }

  void _navigateToPage(int page) {
    _pageController.animateToPage(page, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    final headerButtonBg = Color.lerp(scheme.primary, Colors.black, 0.18)!;



    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: scheme.primary,
        elevation: 0,
        titleSpacing: AppSpacing.md,
        title: const Text('ShuffleUp'),
        centerTitle: false,
        actions: [
          const ActiveToolsPillBadge(),
          GestureDetector(
            onTap: () => context.push('/settings'),
            child: Container(
              margin: EdgeInsets.only(right: AppSpacing.md),
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: headerButtonBg, borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Icon(Icons.settings, color: scheme.onPrimary, size: 22),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Calculate carousel height: take available height minus space for dots and activity section
                // Use a minimum of 420 and scale with screen height for larger devices
                final carouselHeight = (constraints.maxHeight * 0.58).clamp(420.0, 550.0);

                return SingleChildScrollView(
                  padding: AppInsets.page.copyWith(top: 20, bottom: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: carouselHeight,
                        child: PageView(
                          controller: _pageController,
                          onPageChanged: _onPageChanged,
                          children: [
                            _CarouselPage(child: _CarouselCard(child: _WelcomeCardContent(onStartGame: () => _navigateToPage(1)))),
                            _CarouselPage(child: const _CarouselCard(scrollable: false, child: DiceLandingCard())),
                            _CarouselPage(child: const _CarouselCard(child: TimerLandingCard())),
                            _CarouselPage(child: const _CarouselCard(child: ScoreLandingCard())),
                            _CarouselPage(child: const _CarouselCard(child: CardsLandingCard())),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      HomeCarouselDots(currentPage: _currentPage, totalPages: 5),
                      SizedBox(height: AppSpacing.lg),
                      const _CarouselPage(child: RecentActivitySection(maxItems: 3)),
                    ],
                  ),
                );
              },
            ),
          ),
          // Banner ad pinned at bottom - only on mobile platforms
          if (!kIsWeb) const BannerAdWidget(),
        ],
      ),
    );
  }
}

/// Shared carousel card container.
class _CarouselCard extends StatelessWidget {
  final Widget child;
  final bool scrollable;

  const _CarouselCard({required this.child, this.scrollable = true});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: scrollable
            ? SingleChildScrollView(padding: const EdgeInsets.all(24), child: child)
            : Padding(padding: const EdgeInsets.all(24), child: child),
      ),
    );
  }
}

/// Applies a small horizontal inset so neighboring pages don't visually touch
/// while swiping, while keeping all sections aligned.
class _CarouselPage extends StatelessWidget {
  final Widget child;

  const _CarouselPage({required this.child});

  @override
  Widget build(BuildContext context) => Padding(padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs), child: child);
}

/// Welcome card content (Page 1)
class _WelcomeCardContent extends StatelessWidget {
  final VoidCallback onStartGame;

  const _WelcomeCardContent({required this.onStartGame});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Image.asset('assets/images/ShuffleUp_Logo.png', fit: BoxFit.contain, width: 260, height: 180),
        ),
        SizedBox(height: AppSpacing.xl),
        Text(
          'Your Ultimate Game Night\nCompanion',
          style: context.textStyles.bodyLarge!.withColor(scheme.primary.withValues(alpha: 0.75)).copyWith(height: 1.45),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: AppSpacing.xl),
        SizedBox(
          width: double.infinity,
          child: GestureDetector(
            onTap: onStartGame,
            child: Container(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.lg),
              decoration: BoxDecoration(
                color: scheme.secondary,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                boxShadow: AppShadows.button,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add, size: 20, color: scheme.onSecondary),
                  SizedBox(width: AppSpacing.sm),
                  Text('Start a Game', style: context.textStyles.titleMedium!.semiBold.withColor(scheme.onSecondary)),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

/// Carousel dots indicator
class HomeCarouselDots extends StatelessWidget {
  final int currentPage;
  final int totalPages;

  const HomeCarouselDots({super.key, required this.currentPage, required this.totalPages});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalPages, (index) {
        final isActive = index == currentPage;
        return Container(
          margin: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: isActive ? scheme.secondary : scheme.onSurfaceVariant.withValues(alpha: 0.35),
            shape: BoxShape.circle,
          ),
        );
      }),
    );
  }
}
