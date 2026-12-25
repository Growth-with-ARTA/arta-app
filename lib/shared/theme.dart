import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// The palette of docs/03-design-guidelines.md. Change both together.
///
/// Neutral on purpose: white is the only loud colour, so the one main action
/// and the numbers stand out. Colour always carries a meaning.
const artaColors = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFFFFFFF),
  onPrimary: Color(0xFF0A0A0B),
  primaryContainer: Color(0xFF2C2C2E),
  onPrimaryContainer: Color(0xFFFFFFFF),
  // Needs attention.
  secondary: Color(0xFFF2B84B),
  onSecondary: Color(0xFF2B1C00),
  secondaryContainer: Color(0xFF33270F),
  onSecondaryContainer: Color(0xFFFFE3AD),
  // Good news: growth, done, connected.
  tertiary: Color(0xFF6FD3A8),
  onTertiary: Color(0xFF03261D),
  tertiaryContainer: Color(0xFF153026),
  onTertiaryContainer: Color(0xFFB8F5E1),
  error: Color(0xFFFF9C9C),
  onError: Color(0xFF3B0A0A),
  errorContainer: Color(0xFF3A1717),
  onErrorContainer: Color(0xFFFFDAD6),
  surface: Color(0xFF000000),
  onSurface: Color(0xFFFFFFFF),
  onSurfaceVariant: Color(0xFFB4B4BA),
  surfaceContainerLowest: Color(0xFF000000),
  surfaceContainerLow: Color(0xFF0C0C0D),
  // Cards.
  surfaceContainer: Color(0xFF141416),
  // Fields, chips and rows on a card.
  surfaceContainerHigh: Color(0xFF1C1C1E),
  // Secondary buttons and pressed states.
  surfaceContainerHighest: Color(0xFF2C2C2E),
  outline: Color(0xFF8E8E93),
  outlineVariant: Color(0xFF2C2C2E),
);

/// The keyboard focus ring, the only use of blue.
const focusRing = Color(0xFF4B9BF5);

/// How bright the room behind the glass is at most.
const ambientLight = 0.15;

/// The film of a pane, from its brightest to its faintest corner.
const glassFill = (0.13, 0.045);
const glassFillSelected = (0.30, 0.14);

/// Under the film of a sheet, over the blurred screen behind it.
const sheetTint = Color(0x99141416);
const sheetBarrier = 0.5;
const sheetFill = (0.10, 0.03);

/// A film, so a chip shows on a card as well as on a sheet.
const chipFill = Color(0x17FFFFFF);

/// The side and gap that every screen shares.
const pagePadding = 16.0;
const gap = 12.0;

/// Smooth corners, like the cards of the reference.
OutlinedBorder smooth(double radius, {BorderSide side = BorderSide.none}) =>
    RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
      side: side,
    );

const _text = TextTheme(
  displaySmall: TextStyle(
    fontSize: 28,
    height: 1.12,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.6,
  ),
  headlineSmall: TextStyle(
    fontSize: 20,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  ),
  titleLarge: TextStyle(
    fontSize: 17,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  ),
  titleMedium: TextStyle(
    fontSize: 15,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
  ),
  bodyLarge: TextStyle(fontSize: 15, height: 1.4, letterSpacing: 0),
  bodyMedium: TextStyle(fontSize: 14, height: 1.45, letterSpacing: 0),
  bodySmall: TextStyle(fontSize: 12.5, height: 1.35, letterSpacing: 0),
  labelLarge: TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  ),
  labelMedium: TextStyle(
    fontSize: 12.5,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  ),
);

TextStyle _button(Color? color) =>
    TextStyle(fontFamily: 'Figtree', color: color).merge(_text.labelLarge);

const _fieldRim = FieldBorder(borderSide: BorderSide(color: Color(0x1FFFFFFF)));

ThemeData artaTheme() {
  const c = artaColors;
  return ThemeData(
    colorScheme: c,
    // Ambient paints the room behind every screen.
    scaffoldBackgroundColor: Colors.transparent,
    // Bundled (SIL OFL, assets/fonts/OFL.txt), so web never fetches it.
    fontFamily: 'Figtree',
    textTheme: _text,
    // Touch targets stay at 48 dp on desktop too.
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.white.withValues(alpha: 0.04),
    hoverColor: Colors.white.withValues(alpha: 0.03),
    focusColor: Colors.white.withValues(alpha: 0.10),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const FadeForwardsPageTransitionsBuilder(
            backgroundColor: Colors.transparent,
          ),
      },
    ),
    filledButtonTheme: FilledButtonThemeData(
      style:
          FilledButton.styleFrom(
            minimumSize: const Size(48, 54),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            backgroundColor: c.primary,
            foregroundColor: c.onPrimary,
            disabledBackgroundColor: c.surfaceContainerHighest,
            disabledForegroundColor: c.onSurfaceVariant,
            shape: const StadiumBorder(),
            textStyle: _button(null),
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? const BorderSide(
                      color: focusRing,
                      width: 2,
                      strokeAlign: BorderSide.strokeAlignOutside,
                    )
                  : null,
            ),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: c.onSurface,
        textStyle: _button(null),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.onSurface,
      linearTrackColor: c.surfaceContainerHighest,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.surfaceContainerHighest,
      actionTextColor: c.onSurface,
      contentTextStyle: TextStyle(
        fontFamily: 'Figtree',
        color: c.onSurface,
      ).merge(_text.bodyMedium),
      shape: smooth(
        18,
        side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
      ),
      elevation: 0,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.onSurface,
      selectionColor: focusRing.withValues(alpha: 0.4),
      selectionHandleColor: c.onSurface,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.black.withValues(alpha: 0.28),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      labelStyle: TextStyle(color: c.onSurfaceVariant),
      floatingLabelStyle: TextStyle(color: c.onSurfaceVariant),
      border: _fieldRim,
      enabledBorder: _fieldRim,
      disabledBorder: _fieldRim,
      focusedBorder: const FieldBorder(
        borderSide: BorderSide(color: focusRing, width: 1.5),
      ),
      errorBorder: FieldBorder(borderSide: BorderSide(color: c.error)),
      focusedErrorBorder: FieldBorder(
        borderSide: BorderSide(color: c.error, width: 1.5),
      ),
      // Server messages can be longer than one line.
      errorMaxLines: 3,
    ),
  );
}

/// A ring around the whole field, with the label inside it instead of cutting
/// through the line.
class FieldBorder extends InputBorder {
  const FieldBorder({super.borderSide = BorderSide.none});

  static const _radius = BorderRadius.all(Radius.circular(16));

  @override
  bool get isOutline => false;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  FieldBorder copyWith({BorderSide? borderSide}) =>
      FieldBorder(borderSide: borderSide ?? this.borderSide);

  @override
  FieldBorder scale(double t) => FieldBorder(borderSide: borderSide.scale(t));

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is FieldBorder
      ? FieldBorder(borderSide: _lerp(a.borderSide, borderSide, t))
      : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is FieldBorder
      ? FieldBorder(borderSide: _lerp(borderSide, b.borderSide, t))
      : super.lerpTo(b, t);

  static BorderSide _lerp(BorderSide a, BorderSide b, double t) => BorderSide(
    color: Color.lerp(
      a.style == BorderStyle.none ? b.color.withValues(alpha: 0) : a.color,
      b.style == BorderStyle.none ? a.color.withValues(alpha: 0) : b.color,
      t,
    )!,
    width: lerpDouble(a.width, b.width, t)!,
  );

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRSuperellipse(_radius.toRSuperellipse(rect));

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) {
    if (borderSide.style == BorderStyle.none || borderSide.width == 0) return;
    canvas.drawRSuperellipse(
      _radius.toRSuperellipse(rect).deflate(borderSide.width / 2),
      borderSide.toPaint(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FieldBorder && other.borderSide == borderSide;

  @override
  int get hashCode => borderSide.hashCode;
}
