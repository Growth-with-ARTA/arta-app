import 'package:flutter/material.dart';

/// The palette of docs/03-design-guidelines.md. Change both together.
const artaColors = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF5EEAC0),
  onPrimary: Color(0xFF03261D),
  primaryContainer: Color(0xFF0F3D33),
  onPrimaryContainer: Color(0xFFB8F5E1),
  secondary: Color(0xFFF2B84B),
  onSecondary: Color(0xFF2B1C00),
  secondaryContainer: Color(0xFF4A3408),
  onSecondaryContainer: Color(0xFFFFE3AD),
  tertiary: Color(0xFFA78BFA),
  onTertiary: Color(0xFF1E1047),
  tertiaryContainer: Color(0xFF33246B),
  onTertiaryContainer: Color(0xFFE4DCFF),
  error: Color(0xFFFF8A8A),
  onError: Color(0xFF3B0A0A),
  errorContainer: Color(0xFF5C1A1A),
  onErrorContainer: Color(0xFFFFDAD6),
  surface: Color(0xFF07080B),
  onSurface: Color(0xFFF4F6F8),
  onSurfaceVariant: Color(0xFFAEB7C3),
  surfaceContainerLowest: Color(0xFF000000),
  surfaceContainerLow: Color(0xFF0E1015),
  surfaceContainer: Color(0xFF13161C),
  surfaceContainerHigh: Color(0xFF191D24),
  surfaceContainerHighest: Color(0xFF20252E),
  outline: Color(0xFF7C8694),
  outlineVariant: Color(0xFF2C323C),
);

/// Extra accent, only for the background glow and charts.
const accentSky = Color(0xFF6CB6FF);

/// Opacity of the white fill and hairline of a glass surface.
const glassFill = 0.06;
const glassBorder = 0.10;

ThemeData artaTheme() => ThemeData(
  colorScheme: artaColors,
  scaffoldBackgroundColor: artaColors.surface,
  // Bundled (SIL OFL, assets/fonts/OFL.txt), so web never fetches it.
  fontFamily: 'Figtree',
  // Touch targets stay at 48 dp on desktop too.
  materialTapTargetSize: MaterialTapTargetSize.padded,
  visualDensity: VisualDensity.standard,
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 52),
      backgroundColor: artaColors.onSurface,
      foregroundColor: artaColors.surface,
      shape: const StadiumBorder(),
      textStyle: const TextStyle(
        fontFamily: 'Figtree',
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: artaColors.surfaceContainerHighest,
    contentTextStyle: TextStyle(
      fontFamily: 'Figtree',
      color: artaColors.onSurface,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  ),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: Colors.white.withValues(alpha: glassFill),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    // Server messages can be longer than one line.
    errorMaxLines: 3,
  ),
);
