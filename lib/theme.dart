import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;

  static const EdgeInsets paddingXs = EdgeInsets.all(xs);
  static const EdgeInsets paddingSm = EdgeInsets.all(sm);
  static const EdgeInsets paddingMd = EdgeInsets.all(md);
  static const EdgeInsets paddingLg = EdgeInsets.all(lg);
  static const EdgeInsets paddingXl = EdgeInsets.all(xl);

  static const EdgeInsets horizontalXs = EdgeInsets.symmetric(horizontal: xs);
  static const EdgeInsets horizontalSm = EdgeInsets.symmetric(horizontal: sm);
  static const EdgeInsets horizontalMd = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets horizontalLg = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets horizontalXl = EdgeInsets.symmetric(horizontal: xl);

  static const EdgeInsets verticalXs = EdgeInsets.symmetric(vertical: xs);
  static const EdgeInsets verticalSm = EdgeInsets.symmetric(vertical: sm);
  static const EdgeInsets verticalMd = EdgeInsets.symmetric(vertical: md);
  static const EdgeInsets verticalLg = EdgeInsets.symmetric(vertical: lg);
  static const EdgeInsets verticalXl = EdgeInsets.symmetric(vertical: xl);
}

/// App-wide layout insets (use these for screen-level padding).
class AppInsets {
  static const EdgeInsets page = EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.lg);
}

class AppRadius {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;

  /// Cards/containers.
  static const double xl = 24.0;

  /// Module icon tiles.
  static const double moduleTile = 20.0;

  /// Fully pill-shaped buttons and nav items.
  static const double pill = 9999.0;
}

class AppShadows {
  static const Color warmShadow = Color(0x14000000); // ~8% black

  static const List<BoxShadow> card = [BoxShadow(color: warmShadow, blurRadius: 16, offset: Offset(0, 4))];
  static const List<BoxShadow> button = [BoxShadow(color: warmShadow, blurRadius: 16, offset: Offset(0, 4))];
}

extension TextStyleContext on BuildContext {
  TextTheme get textStyles => Theme.of(this).textTheme;
}

extension ColorSchemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
}

class AppPrimaryCtaColors {
  final Color background;
  final Color foreground;

  const AppPrimaryCtaColors({required this.background, required this.foreground});

  static AppPrimaryCtaColors forSession({required bool isSessionActive}) => isSessionActive
      ? const AppPrimaryCtaColors(background: AppColorTokens.primaryCtaActiveBackground, foreground: AppColorTokens.primaryCtaActiveForeground)
      : const AppPrimaryCtaColors(background: AppColorTokens.primaryCtaIdleBackground, foreground: AppColorTokens.primaryCtaIdleForeground);
}

extension TextStyleExtensions on TextStyle {
  TextStyle get bold => copyWith(fontWeight: FontWeight.w700);
  TextStyle get semiBold => copyWith(fontWeight: FontWeight.w600);
  TextStyle get medium => copyWith(fontWeight: FontWeight.w500);
  TextStyle get normal => copyWith(fontWeight: FontWeight.w400);
  TextStyle get light => copyWith(fontWeight: FontWeight.w300);
  TextStyle withColor(Color color) => copyWith(color: color);
  TextStyle withSize(double size) => copyWith(fontSize: size);
}

/// Material 3 ColorScheme tokens (light mode only).
class AppColorTokens {
  // Brand / emphasis
  static const primary = Color(0xFF335C67);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFFCEE8EE);
  static const onPrimaryContainer = Color(0xFF001F25);

  // Primary CTA (module cards) colors
  // Idle/fresh state
  static const primaryCtaIdleBackground = Color(0xFFE8873A);
  static const primaryCtaIdleForeground = Color(0xFFFFFFFF);

  // Active session state
  static const primaryCtaActiveBackground = Color(0xFFF5C842);
  static const primaryCtaActiveForeground = Color(0xFF2D5F5D);

  // Legacy aliases (kept to avoid churn; prefer the Primary CTA tokens above)
  static const primaryButtonBackground = primaryCtaActiveBackground;
  static const primaryButtonForeground = primaryCtaActiveForeground;

  // Card decks info banner
  static const decksInfoBannerBackground = Color(0xFFF0EDE8);
  static const decksInfoBannerText = Color(0xFF555555);

  // Navigation active pill
  static const navActiveBackground = Color(0xFFF5C842);
  static const navActiveForeground = Color(0xFF2D5F5D);

  // Section header text
  static const sectionHeader = Color(0xFF2D5F5D);

  // Confetti / celebration palette
  static const confettiGold = Color(0xFFF5C842);
  static const confettiTeal = Color(0xFF2D5F5D);
  static const confettiOrange = Color(0xFFE8873A);
  static const confettiCream = Color(0xFFFDFAF4);
  static const confettiWhite = Color(0xFFFFFFFF);
  static const List<Color> confettiColors = [confettiGold, confettiTeal, confettiOrange, confettiCream, confettiWhite];

  static const secondary = Color(0xFFE09F3E);
  static const onSecondary = Color(0xFFFFFFFF);

  // AppBar badges / utility UI
  static const activeToolsBadgeBackground = Color(0xFF1A3D45);

  // Neutrals
  static const surface = Color(0xFFFDFAF4); // warm cream cards/containers
  static const background = Color(0xFFF5F0E8); // page background
  static const onSurface = Color(0xFF1C1C1E);
  static const onBackground = Color(0xFF1C1C1E);
  static const muted = Color(0xFF6B7280);

  static const divider = Color(0xFFE8E0D0);

  static const error = Color(0xFF9E2A2B);

  static const outline = divider;
  static const shadow = Color(0xFF000000);
}

/// User-defined app type scale.
///
/// Do not introduce other font sizes in UI code.
class AppTypeScale {
  static const double appBarTitle = 20.0;
  static const double moduleTitle = 22.0;
  static const double sectionHeader = 13.0;
  static const double body = 15.0;
  static const double muted = 12.0;
  static const double displayNumber = 48.0;
}

ThemeData get lightTheme {
  final scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColorTokens.primary,
    onPrimary: AppColorTokens.onPrimary,
    primaryContainer: AppColorTokens.primaryContainer,
    onPrimaryContainer: AppColorTokens.onPrimaryContainer,
    secondary: AppColorTokens.secondary,
    onSecondary: AppColorTokens.onSecondary,
    tertiary: AppColorTokens.secondary,
    onTertiary: AppColorTokens.onSecondary,
    error: AppColorTokens.error,
    onError: AppColorTokens.onPrimary,
    background: AppColorTokens.background,
    onBackground: AppColorTokens.onBackground,
    surface: AppColorTokens.surface,
    onSurface: AppColorTokens.onSurface,
    surfaceContainerHighest: AppColorTokens.primaryContainer,
    onSurfaceVariant: AppColorTokens.muted,
    outline: AppColorTokens.outline,
    shadow: AppColorTokens.shadow,
  );

  final textTheme = _buildTextTheme(scheme);
  final baseFontFamily = GoogleFonts.itim().fontFamily;

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    fontFamily: baseFontFamily,
    scaffoldBackgroundColor: scheme.background,
    dividerTheme: DividerThemeData(color: AppColorTokens.divider.withValues(alpha: 0.40), thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: textTheme.titleLarge,
      toolbarTextStyle: textTheme.titleLarge,
      iconTheme: IconThemeData(color: scheme.onPrimary),
    ),
    cardTheme: CardThemeData(
      elevation: 2,
      shadowColor: AppShadows.warmShadow,
      color: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        foregroundColor: AppColorTokens.primaryButtonForeground,
        backgroundColor: AppColorTokens.primaryButtonBackground,
        elevation: 2,
        shadowColor: AppShadows.warmShadow,
        textStyle: GoogleFonts.bubblegumSans(textStyle: textTheme.titleSmall?.copyWith(color: AppColorTokens.primaryButtonForeground)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.pill)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        elevation: 1,
        shadowColor: AppShadows.warmShadow,
        textStyle: GoogleFonts.bubblegumSans(textStyle: textTheme.titleSmall),
        side: BorderSide(color: scheme.primary, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.pill)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        textStyle: GoogleFonts.bubblegumSans(textStyle: textTheme.titleSmall),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.pill)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    ),
    textTheme: textTheme,
  );
}

TextTheme _buildTextTheme(ColorScheme scheme) {
  TextStyle style({required double size, required FontWeight weight, required Color color, double? letterSpacing}) {
    final base = TextStyle(fontSize: size, fontWeight: weight, color: color, letterSpacing: letterSpacing, height: 1.25);
    return GoogleFonts.itim(textStyle: base);
  }

  final appBarTitle = style(size: AppTypeScale.appBarTitle, weight: FontWeight.w600, color: scheme.onPrimary);
  final sectionHeader = style(size: AppTypeScale.sectionHeader, weight: FontWeight.w600, color: AppColorTokens.sectionHeader, letterSpacing: 1.2);
  final buttonLabel = style(size: 16.0, weight: FontWeight.w600, color: AppColorTokens.sectionHeader, letterSpacing: 0.2);
  final body = style(size: AppTypeScale.body, weight: FontWeight.w400, color: scheme.onSurface);
  final muted = style(size: AppTypeScale.muted, weight: FontWeight.w400, color: AppColorTokens.muted);
  final display = style(size: AppTypeScale.displayNumber, weight: FontWeight.w700, color: scheme.primary);

  return TextTheme(
    displayLarge: display,
    displayMedium: display,
    displaySmall: display,
    headlineLarge: appBarTitle,
    headlineMedium: appBarTitle,
    headlineSmall: appBarTitle,
    titleLarge: appBarTitle,
    titleMedium: sectionHeader,
    titleSmall: buttonLabel,
    labelLarge: sectionHeader,
    labelMedium: body,
    labelSmall: muted,
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: muted,
  );
}
