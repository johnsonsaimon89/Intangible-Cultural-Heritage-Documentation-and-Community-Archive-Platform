import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

// ─── Theme Mode Provider ──────────────────────────────────────────────────────
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

class AppTheme {
  // ─── Light palette ────────────────────────────────────────────────────────
  static const _lightPrimary       = Color(0xFF4A3125);  // Deep Espresso Brown
  static const _lightOnPrimary     = Color(0xFFFFFFFF);  // White text on brown
  static const _lightPrimaryContainer = Color(0xFFEAE3DE); 
  static const _lightOnPrimaryContainer = Color(0xFF2E1E16); 

  static const _lightSecondary     = Color(0xFFD65A24);  // Premium Burnt Orange (Highlights)
  static const _lightOnSecondary   = Color(0xFFFFFFFF);  
  static const _lightSecondaryContainer = Color(0xFFF9E8E1); 
  static const _lightOnSecondaryContainer = Color(0xFF4A1C07);

  static const _lightTertiary      = Color(0xFF8A6552);  // Muted Mid-Brown
  static const _lightOnTertiary    = Color(0xFFFFFFFF);
  static const _lightTertiaryContainer  = Color(0xFFF2ECE9); 
  static const _lightOnTertiaryContainer = Color(0xFF3A251C);

  static const _lightSurface       = Color(0xFFFFFFFF);  // Pure White Background
  static const _lightOnSurface     = Color(0xFF2E1E16);  // Deep Brown Text
  static const _lightSurfaceContainerLow    = Color(0xFFFBF9F8); 
  static const _lightSurfaceContainerHighest= Color(0xFFF0EBE8);
  static const _lightOutline       = Color(0xFFB09C92);
  static const _lightOutlineVariant= Color(0xFFE0D8D4);
  static const _lightError         = Color(0xFFBA1A1A);

  // ─── Dark palette ─────────────────────────────────────────────────────────
  static const _darkPrimary        = Color(0xFFFFFFFF);  // Pure White items
  static const _darkOnPrimary      = Color(0xFF221612);  // Dark Brown text on White
  static const _darkPrimaryContainer = Color(0xFFE0E0E0); // Off-white container
  static const _darkOnPrimaryContainer = Color(0xFF1C110E);

  static const _darkSecondary      = Color(0xFFE8E8E8);  // Shade of white
  static const _darkOnSecondary    = Color(0xFF221612);
  static const _darkSecondaryContainer = Color(0xFF3D2A21); 
  static const _darkOnSecondaryContainer = Color(0xFFFFFFFF);

  static const _darkTertiary       = Color(0xFFCCCCCC);  // Deeper shade of white
  static const _darkOnTertiary     = Color(0xFF221612);
  static const _darkTertiaryContainer   = Color(0xFF33231B);
  static const _darkOnTertiaryContainer = Color(0xFFFFFFFF);

  static const _darkSurface        = Color(0xFF221612);  // Premium Dark Brown Background
  static const _darkOnSurface      = Color(0xFFFFFFFF);  // White text/items
  static const _darkSurfaceContainerLow    = Color(0xFF2C1D18); // Elevated cards
  static const _darkSurfaceContainerHighest= Color(0xFF382620); 
  static const _darkOutline        = Color(0xFF6B5348);
  static const _darkOutlineVariant = Color(0xFF453026);
  static const _darkError          = Color(0xFFFFB4AB);

  // ─── Typography ───────────────────────────────────────────────────────────
  static TextTheme _buildTextTheme(Color textColor) {
    final base = ThemeData.light().textTheme;
    return base.copyWith(
      displayLarge:  GoogleFonts.inter(textStyle: base.displayLarge,  color: textColor, fontWeight: FontWeight.w700),
      displayMedium: GoogleFonts.inter(textStyle: base.displayMedium, color: textColor, fontWeight: FontWeight.w700),
      displaySmall:  GoogleFonts.inter(textStyle: base.displaySmall,  color: textColor, fontWeight: FontWeight.w700),
      headlineLarge: GoogleFonts.inter(textStyle: base.headlineLarge, color: textColor, fontWeight: FontWeight.w700),
      headlineMedium:GoogleFonts.inter(textStyle: base.headlineMedium,color: textColor, fontWeight: FontWeight.w600),
      headlineSmall: GoogleFonts.inter(textStyle: base.headlineSmall, color: textColor, fontWeight: FontWeight.w600),
      titleLarge:    GoogleFonts.inter(textStyle: base.titleLarge,    color: textColor, fontWeight: FontWeight.w600),
      titleMedium:   GoogleFonts.inter(textStyle: base.titleMedium,   color: textColor, fontWeight: FontWeight.w600),
      titleSmall:    GoogleFonts.inter(textStyle: base.titleSmall,    color: textColor, fontWeight: FontWeight.w600),
      bodyLarge:     GoogleFonts.inter(textStyle: base.bodyLarge,  color: textColor),
      bodyMedium:    GoogleFonts.inter(textStyle: base.bodyMedium, color: textColor),
      bodySmall:     GoogleFonts.inter(textStyle: base.bodySmall,  color: textColor),
      labelLarge:    GoogleFonts.inter(textStyle: base.labelLarge,  color: textColor, fontWeight: FontWeight.w600),
      labelMedium:   GoogleFonts.inter(textStyle: base.labelMedium, color: textColor, fontWeight: FontWeight.w500),
      labelSmall:    GoogleFonts.inter(textStyle: base.labelSmall,  color: textColor, fontWeight: FontWeight.w500),
    );
  }

  // ─── Light Theme ──────────────────────────────────────────────────────────
  static ThemeData get light => _buildTheme(ColorScheme(
    brightness: Brightness.light,
    primary:              _lightPrimary,
    onPrimary:            _lightOnPrimary,
    primaryContainer:     _lightPrimaryContainer,
    onPrimaryContainer:   _lightOnPrimaryContainer,
    secondary:            _lightSecondary,
    onSecondary:          _lightOnSecondary,
    secondaryContainer:   _lightSecondaryContainer,
    onSecondaryContainer: _lightOnSecondaryContainer,
    tertiary:             _lightTertiary,
    onTertiary:           _lightOnTertiary,
    tertiaryContainer:    _lightTertiaryContainer,
    onTertiaryContainer:  _lightOnTertiaryContainer,
    error:                _lightError,
    onError:              Colors.white,
    surface:              _lightSurface,
    onSurface:            _lightOnSurface,
    surfaceContainerLow:  _lightSurfaceContainerLow,
    surfaceContainerHighest: _lightSurfaceContainerHighest,
    outline:              _lightOutline,
    outlineVariant:       _lightOutlineVariant,
  ));

  // ─── Dark Theme ───────────────────────────────────────────────────────────
  static ThemeData get dark => _buildTheme(ColorScheme(
    brightness: Brightness.dark,
    primary:              _darkPrimary,
    onPrimary:            _darkOnPrimary,
    primaryContainer:     _darkPrimaryContainer,
    onPrimaryContainer:   _darkOnPrimaryContainer,
    secondary:            _darkSecondary,
    onSecondary:          _darkOnSecondary,
    secondaryContainer:   _darkSecondaryContainer,
    onSecondaryContainer: _darkOnSecondaryContainer,
    tertiary:             _darkTertiary,
    onTertiary:           _darkOnTertiary,
    tertiaryContainer:    _darkTertiaryContainer,
    onTertiaryContainer:  _darkOnTertiaryContainer,
    error:                _darkError,
    onError:              const Color(0xFF690005),
    surface:              _darkSurface,
    onSurface:            _darkOnSurface,
    surfaceContainerLow:  _darkSurfaceContainerLow,
    surfaceContainerHighest: _darkSurfaceContainerHighest,
    outline:              _darkOutline,
    outlineVariant:       _darkOutlineVariant,
  ));

  // ─── Shared builder ───────────────────────────────────────────────────────
  static ThemeData _buildTheme(ColorScheme scheme) {
    final isLight = scheme.brightness == Brightness.light;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: _buildTextTheme(scheme.onSurface),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isLight ? scheme.surface : scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: scheme.onPrimaryContainer);
          }
          return IconThemeData(color: scheme.onSurface.withOpacity(0.6));
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return GoogleFonts.workSans(fontSize: 11, fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurface.withOpacity(0.6),
          );
        }),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isLight ? scheme.surface : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant.withOpacity(0.3), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        hintStyle: TextStyle(color: scheme.onSurface.withOpacity(0.4)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outlineVariant, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: GoogleFonts.workSans(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.primary, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primaryContainer,
        labelStyle: GoogleFonts.workSans(fontSize: 12, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide(color: scheme.outlineVariant, width: 1),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withOpacity(0.5),
        thickness: 1,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? scheme.primary : scheme.outline),
        trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? scheme.primaryContainer : scheme.surfaceContainerHighest),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        elevation: 8,
      ),
    );
  }
}
