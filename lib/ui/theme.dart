/// Дизайн-система и тема оформления в духе Linear:
/// строгая иерархия поверхностей, шрифт Inter, тонкие малоконтрастные границы,
/// компактная типографика, отсутствие лишних градиентов и теней, быстрые переходы <= 150ms.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Семантические токены палитры (тёмная тема — основная эталонная палитра).
@immutable
class LinearPalette extends ThemeExtension<LinearPalette> {
  const LinearPalette({
    required this.background,
    required this.surface,
    required this.elevatedSurface,
    required this.hoverSurface,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentSubtle,
    required this.borderSubtle,
    required this.borderStrong,
    required this.divider,
    required this.statusLive,
    required this.statusWarning,
    required this.statusDanger,
  });

  final Color background;
  final Color surface;
  final Color elevatedSurface;
  final Color hoverSurface;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color accentSubtle;
  final Color borderSubtle;
  final Color borderStrong;
  final Color divider;
  final Color statusLive;
  final Color statusWarning;
  final Color statusDanger;

  /// Основная тёмная палитра Linear-inspired.
  static const LinearPalette dark = LinearPalette(
    background: Color(0xFF08090A),
    surface: Color(0xFF151516),
    elevatedSurface: Color(0xFF1C1D1F),
    hoverSurface: Color(0xFF202124),
    textPrimary: Color(0xFFF7F8F8),
    textSecondary: Color(0xFF8A8F98),
    textTertiary: Color(0xFF5E636E),
    accent: Color(0xFF5E6AD2),
    accentSubtle: Color(0x245E6AD2),
    borderSubtle: Color(0xFF222326),
    borderStrong: Color(0xFF2E3035),
    divider: Color(0xFF1B1C1F),
    statusLive: Color(0xFF4CB782),
    statusWarning: Color(0xFFE5993E),
    statusDanger: Color(0xFFEB5757),
  );

  /// Чистая минималистичная светлая вариация (если выбрана в настройках).
  static const LinearPalette light = LinearPalette(
    background: Color(0xFFF7F8F9),
    surface: Color(0xFFFFFFFF),
    elevatedSurface: Color(0xFFF1F2F4),
    hoverSurface: Color(0xFFEBEDF0),
    textPrimary: Color(0xFF151516),
    textSecondary: Color(0xFF6B707B),
    textTertiary: Color(0xFF969BA6),
    accent: Color(0xFF5E6AD2),
    accentSubtle: Color(0x1A5E6AD2),
    borderSubtle: Color(0xFFE4E6EB),
    borderStrong: Color(0xFFD2D5DC),
    divider: Color(0xFFECEEF2),
    statusLive: Color(0xFF278F5B),
    statusWarning: Color(0xFFC87A19),
    statusDanger: Color(0xFFD63B3B),
  );

  static LinearPalette of(BuildContext context) {
    return Theme.of(context).extension<LinearPalette>() ?? dark;
  }

  @override
  LinearPalette copyWith({
    Color? background,
    Color? surface,
    Color? elevatedSurface,
    Color? hoverSurface,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? accent,
    Color? accentSubtle,
    Color? borderSubtle,
    Color? borderStrong,
    Color? divider,
    Color? statusLive,
    Color? statusWarning,
    Color? statusDanger,
  }) {
    return LinearPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      hoverSurface: hoverSurface ?? this.hoverSurface,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      accent: accent ?? this.accent,
      accentSubtle: accentSubtle ?? this.accentSubtle,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      divider: divider ?? this.divider,
      statusLive: statusLive ?? this.statusLive,
      statusWarning: statusWarning ?? this.statusWarning,
      statusDanger: statusDanger ?? this.statusDanger,
    );
  }

  @override
  LinearPalette lerp(ThemeExtension<LinearPalette>? other, double t) {
    if (other is! LinearPalette) return this;
    return LinearPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      hoverSurface: Color.lerp(hoverSurface, other.hoverSurface, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSubtle: Color.lerp(accentSubtle, other.accentSubtle, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      statusLive: Color.lerp(statusLive, other.statusLive, t)!,
      statusWarning: Color.lerp(statusWarning, other.statusWarning, t)!,
      statusDanger: Color.lerp(statusDanger, other.statusDanger, t)!,
    );
  }
}

/// Быстрые и плавные переходы между экранами (<= 140ms).
class LinearPageTransitionsBuilder extends PageTransitionsBuilder {
  const LinearPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.018, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

class AppTheme {
  AppTheme._();

  static const String fontFamily = 'Inter';
  static const Duration fastDuration = Duration(milliseconds: 120);

  /// Основные константы палитры для прямого доступа и тестов.
  static const Color backgroundDark = Color(0xFF08090A);
  static const Color surfaceDark = Color(0xFF151516);
  static const Color elevatedDark = Color(0xFF1C1D1F);
  static const Color textPrimaryDark = Color(0xFFF7F8F8);
  static const Color textSecondaryDark = Color(0xFF8A8F98);
  static const Color accent = Color(0xFF5E6AD2);

  static ThemeData light() => _build(Brightness.light, LinearPalette.light);
  static ThemeData dark() => _build(Brightness.dark, LinearPalette.dark);

  static ThemeData _build(Brightness brightness, LinearPalette p) {
    final isDark = brightness == Brightness.dark;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: const Color(0xFFF7F8F8),
      primaryContainer: p.accentSubtle,
      onPrimaryContainer: p.textPrimary,
      secondary: p.textSecondary,
      onSecondary: p.background,
      secondaryContainer: p.elevatedSurface,
      onSecondaryContainer: p.textPrimary,
      tertiary: p.statusLive,
      onTertiary: p.background,
      error: p.statusDanger,
      onError: const Color(0xFFF7F8F8),
      errorContainer: p.statusDanger.withValues(alpha: 0.14),
      onErrorContainer: p.statusDanger,
      surface: p.surface,
      onSurface: p.textPrimary,
      surfaceContainerHighest: p.elevatedSurface,
      onSurfaceVariant: p.textSecondary,
      outline: p.textTertiary,
      outlineVariant: p.borderSubtle,
      shadow: Colors.transparent,
      scrim: Colors.black.withValues(alpha: isDark ? 0.68 : 0.36),
    );

    final textTheme = _buildTextTheme(p);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.surface,
      dividerColor: p.divider,
      splashFactory: NoSplash.splashFactory,
      highlightColor: p.hoverSurface.withValues(alpha: 0.55),
      hoverColor: p.hoverSurface.withValues(alpha: 0.55),
      textTheme: textTheme,
      extensions: [p],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: LinearPageTransitionsBuilder(),
          TargetPlatform.iOS: LinearPageTransitionsBuilder(),
          TargetPlatform.linux: LinearPageTransitionsBuilder(),
          TargetPlatform.macOS: LinearPageTransitionsBuilder(),
          TargetPlatform.windows: LinearPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 48,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.25,
          color: p.textPrimary,
        ),
        iconTheme: IconThemeData(color: p.textSecondary, size: 17),
        actionsIconTheme: IconThemeData(color: p.textSecondary, size: 17),
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        shape: Border(bottom: BorderSide(color: p.divider, width: 1)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shadowColor: Colors.transparent,
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: p.borderSubtle, width: 1),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      dividerTheme: DividerThemeData(
        color: p.divider,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        dense: true,
        minVerticalPadding: 8,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        iconColor: p.textSecondary,
        textColor: p.textPrimary,
        titleTextStyle: textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w500,
          color: p.textPrimary,
        ),
        subtitleTextStyle: textTheme.bodySmall?.copyWith(
          color: p.textSecondary,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(32, 32)),
          fixedSize: const WidgetStatePropertyAll(Size(32, 32)),
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
          iconSize: const WidgetStatePropertyAll(16),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return p.textTertiary;
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed)) {
              return p.textPrimary;
            }
            return p.textSecondary;
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered)) {
              return p.elevatedSurface;
            }
            return Colors.transparent;
          }),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          animationDuration: fastDuration,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return p.elevatedSurface;
            }
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered)) {
              return const Color(0xFF6B77E0);
            }
            return p.accent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return p.textTertiary;
            return const Color(0xFFF7F8F8);
          }),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelLarge?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          minimumSize: const WidgetStatePropertyAll(Size(0, 34)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          animationDuration: fastDuration,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered)) {
              return p.elevatedSurface;
            }
            return p.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return p.textTertiary;
            return p.textPrimary;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed)) {
              return BorderSide(color: p.borderStrong, width: 1);
            }
            return BorderSide(color: p.borderSubtle, width: 1);
          }),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelLarge?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          ),
          minimumSize: const WidgetStatePropertyAll(Size(0, 34)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          animationDuration: fastDuration,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return p.textTertiary;
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed)) {
              return p.textPrimary;
            }
            return p.textSecondary;
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed)) {
              return p.elevatedSurface;
            }
            return Colors.transparent;
          }),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelMedium?.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          ),
          minimumSize: const WidgetStatePropertyAll(Size(0, 30)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          animationDuration: fastDuration,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: p.surface,
        hintStyle: textTheme.bodyMedium?.copyWith(color: p.textTertiary),
        prefixIconColor: p.textSecondary,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: p.borderSubtle, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: p.borderSubtle, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: p.accent, width: 1),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.elevatedSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: p.borderStrong, width: 1),
        ),
        textStyle: textTheme.bodyMedium?.copyWith(color: p.textPrimary),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: p.borderStrong, width: 1),
        ),
        titleTextStyle: textTheme.titleMedium?.copyWith(
          color: p.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: p.textSecondary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBackgroundColor: p.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          side: BorderSide(color: p.borderStrong, width: 1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.elevatedSurface,
        side: BorderSide(color: p.borderSubtle, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        labelStyle: textTheme.labelSmall?.copyWith(color: p.textSecondary),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: p.elevatedSurface,
        contentTextStyle: textTheme.bodySmall?.copyWith(color: p.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: p.borderStrong, width: 1),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.elevatedSurface,
      ),
    );
  }

  static TextTheme _buildTextTheme(LinearPalette p) {
    return TextTheme(
      headlineMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        height: 1.25,
        color: p.textPrimary,
      ),
      headlineSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        height: 1.3,
        color: p.textPrimary,
      ),
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
        height: 1.32,
        color: p.textPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.18,
        height: 1.35,
        color: p.textPrimary,
      ),
      titleSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        height: 1.35,
        color: p.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.12,
        height: 1.4,
        color: p.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.08,
        height: 1.4,
        color: p.textPrimary,
      ),
      bodySmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.04,
        height: 1.38,
        color: p.textSecondary,
      ),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.05,
        height: 1.3,
        color: p.textPrimary,
      ),
      labelMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.02,
        height: 1.3,
        color: p.textSecondary,
      ),
      labelSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.0,
        height: 1.25,
        color: p.textSecondary,
      ),
    );
  }
}
