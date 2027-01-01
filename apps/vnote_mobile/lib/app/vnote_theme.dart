// SPDX-License-Identifier: LGPL-3.0-only
import 'package:flutter/material.dart';

/// Semantic color tokens mapped from `design-system/vnote-mobile/tokens.json`.
@immutable
class VNoteSemanticColors extends ThemeExtension<VNoteSemanticColors> {
  const VNoteSemanticColors({
    required this.canvas,
    required this.card,
    required this.muted,
    required this.mutedForeground,
    required this.border,
    required this.controlBorder,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.destructive,
    required this.onDestructive,
    required this.borderWidth,
  });

  final Color canvas;
  final Color card;
  final Color muted;
  final Color mutedForeground;
  final Color border;
  final Color controlBorder;
  final Color accent;
  final Color onAccent;
  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color destructive;
  final Color onDestructive;
  final double borderWidth;

  static const warmPaper = VNoteSemanticColors(
    canvas: Color(0xFFFBF8F3),
    card: Color(0xFFFFFDF9),
    muted: Color(0xFFF2ECE1),
    mutedForeground: Color(0xFF575046),
    border: Color(0xFFE5DDD0),
    controlBorder: Color(0xFF7D7466),
    accent: Color(0xFF1D4ED8),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF047857),
    onSuccess: Color(0xFFFFFFFF),
    warning: Color(0xFFB45309),
    onWarning: Color(0xFFFFFFFF),
    destructive: Color(0xFFDC2626),
    onDestructive: Color(0xFFFFFFFF),
    borderWidth: 1.0,
  );

  static const light = VNoteSemanticColors(
    canvas: Color(0xFFF8FAFC),
    card: Color(0xFFFFFFFF),
    muted: Color(0xFFEAEFF3),
    mutedForeground: Color(0xFF475569),
    border: Color(0xFFE2E8F0),
    controlBorder: Color(0xFF77869B),
    accent: Color(0xFF2563EB),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF047857),
    onSuccess: Color(0xFFFFFFFF),
    warning: Color(0xFFB45309),
    onWarning: Color(0xFFFFFFFF),
    destructive: Color(0xFFDC2626),
    onDestructive: Color(0xFFFFFFFF),
    borderWidth: 1.0,
  );

  static const dark = VNoteSemanticColors(
    canvas: Color(0xFF0F172A),
    card: Color(0xFF1E293B),
    muted: Color(0xFF273449),
    mutedForeground: Color(0xFFCBD5E1),
    border: Color(0xFF334155),
    controlBorder: Color(0xFF718198),
    accent: Color(0xFF60A5FA),
    onAccent: Color(0xFF0F172A),
    success: Color(0xFF34D399),
    onSuccess: Color(0xFF0F172A),
    warning: Color(0xFFFBBF24),
    onWarning: Color(0xFF0F172A),
    destructive: Color(0xFFF87171),
    onDestructive: Color(0xFF0F172A),
    borderWidth: 1.0,
  );

  static const highContrastLight = VNoteSemanticColors(
    canvas: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    muted: Color(0xFFEAEFF3),
    mutedForeground: Color(0xFF0F172A),
    border: Color(0xFF0F172A),
    controlBorder: Color(0xFF0F172A),
    accent: Color(0xFF003EB8),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF047857),
    onSuccess: Color(0xFFFFFFFF),
    warning: Color(0xFFB45309),
    onWarning: Color(0xFFFFFFFF),
    destructive: Color(0xFFDC2626),
    onDestructive: Color(0xFFFFFFFF),
    borderWidth: 1.5,
  );

  static const highContrastDark = VNoteSemanticColors(
    canvas: Color(0xFF000000),
    card: Color(0xFF000000),
    muted: Color(0xFF1E293B),
    mutedForeground: Color(0xFFFFFFFF),
    border: Color(0xFFE2E8F0),
    controlBorder: Color(0xFFE2E8F0),
    accent: Color(0xFF93C5FD),
    onAccent: Color(0xFF000000),
    success: Color(0xFF34D399),
    onSuccess: Color(0xFF000000),
    warning: Color(0xFFFBBF24),
    onWarning: Color(0xFF000000),
    destructive: Color(0xFFF87171),
    onDestructive: Color(0xFF000000),
    borderWidth: 1.5,
  );

  static VNoteSemanticColors of(BuildContext context) {
    final ext = Theme.of(context).extension<VNoteSemanticColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  VNoteSemanticColors copyWith({
    Color? canvas,
    Color? card,
    Color? muted,
    Color? mutedForeground,
    Color? border,
    Color? controlBorder,
    Color? accent,
    Color? onAccent,
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
    Color? destructive,
    Color? onDestructive,
    double? borderWidth,
  }) => VNoteSemanticColors(
    canvas: canvas ?? this.canvas,
    card: card ?? this.card,
    muted: muted ?? this.muted,
    mutedForeground: mutedForeground ?? this.mutedForeground,
    border: border ?? this.border,
    controlBorder: controlBorder ?? this.controlBorder,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    success: success ?? this.success,
    onSuccess: onSuccess ?? this.onSuccess,
    warning: warning ?? this.warning,
    onWarning: onWarning ?? this.onWarning,
    destructive: destructive ?? this.destructive,
    onDestructive: onDestructive ?? this.onDestructive,
    borderWidth: borderWidth ?? this.borderWidth,
  );

  @override
  VNoteSemanticColors lerp(covariant ThemeExtension<VNoteSemanticColors>? other, double t) {
    if (other is! VNoteSemanticColors) return this;
    return VNoteSemanticColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      card: Color.lerp(card, other.card, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      mutedForeground: Color.lerp(mutedForeground, other.mutedForeground, t)!,
      border: Color.lerp(border, other.border, t)!,
      controlBorder: Color.lerp(controlBorder, other.controlBorder, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      destructive: Color.lerp(destructive, other.destructive, t)!,
      onDestructive: Color.lerp(onDestructive, other.onDestructive, t)!,
      borderWidth: t < 0.5 ? borderWidth : other.borderWidth,
    );
  }
}

/// Appearance settings combining brightness mode and explicit high-contrast toggle.
@immutable
class VNoteAppearance {
  const VNoteAppearance({
    this.themeMode = ThemeMode.system,
    this.highContrast = false,
    this.warmPaper = false,
  });

  final ThemeMode themeMode;
  final bool highContrast;
  final bool warmPaper;

  bool isDark(BuildContext context) => switch (themeMode) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system => MediaQuery.platformBrightnessOf(context) == Brightness.dark,
  };

  bool isHighContrast(BuildContext context) =>
      highContrast || MediaQuery.highContrastOf(context);

  VNoteAppearance copyWith({
    ThemeMode? themeMode,
    bool? highContrast,
    bool? warmPaper,
  }) => VNoteAppearance(
    themeMode: themeMode ?? this.themeMode,
    highContrast: highContrast ?? this.highContrast,
    warmPaper: warmPaper ?? this.warmPaper,
  );

  @override
  bool operator ==(Object other) =>
      other is VNoteAppearance &&
      other.themeMode == themeMode &&
      other.highContrast == highContrast &&
      other.warmPaper == warmPaper;

  @override
  int get hashCode => Object.hash(themeMode, highContrast, warmPaper);
}

ThemeData buildVNoteTheme(
  Brightness brightness, {
  bool highContrast = false,
  bool warmPaper = false,
}) {
  final isDark = brightness == Brightness.dark;
  final tokens = switch ((isDark, highContrast, warmPaper)) {
    (false, false, true) => VNoteSemanticColors.warmPaper,
    (false, false, false) => VNoteSemanticColors.light,
    (true, false, _) => VNoteSemanticColors.dark,
    (false, true, _) => VNoteSemanticColors.highContrastLight,
    (true, true, _) => VNoteSemanticColors.highContrastDark,
  };
  final onCanvas = isDark
      ? (highContrast ? const Color(0xFFFFFFFF) : const Color(0xFFF8FAFC))
      : (highContrast ? const Color(0xFF000000) : const Color(0xFF1E293B));
  final errorContainer = isDark
      ? const Color(0xFF450A0A)
      : const Color(0xFFFEE2E2);
  final onErrorContainer = isDark
      ? const Color(0xFFFECACA)
      : const Color(0xFF7F1D1D);
  final secondary = isDark
      ? const Color(0xFF94A3B8)
      : const Color(0xFF475569);
  final onSecondary = isDark
      ? const Color(0xFF0F172A)
      : const Color(0xFFFFFFFF);

  final scheme = ColorScheme(
    brightness: brightness,
    primary: tokens.accent,
    onPrimary: tokens.onAccent,
    primaryContainer: isDark ? const Color(0xFF1E3A5F) : const Color(0xFFDBEAFE),
    onPrimaryContainer: isDark ? const Color(0xFFDBEAFE) : const Color(0xFF1E3A8A),
    secondary: secondary,
    onSecondary: onSecondary,
    secondaryContainer: tokens.muted,
    onSecondaryContainer: onCanvas,
    tertiary: tokens.success,
    onTertiary: tokens.onSuccess,
    error: tokens.destructive,
    onError: tokens.onDestructive,
    errorContainer: errorContainer,
    onErrorContainer: onErrorContainer,
    surface: tokens.canvas,
    onSurface: onCanvas,
    surfaceContainerLowest: tokens.card,
    surfaceContainerLow: tokens.card,
    surfaceContainer: tokens.muted,
    surfaceContainerHigh: tokens.muted,
    surfaceContainerHighest: tokens.muted,
    onSurfaceVariant: tokens.mutedForeground,
    outline: tokens.controlBorder,
    outlineVariant: tokens.border,
    shadow: const Color(0x1A000000),
    scrim: const Color(0x80000000),
    inverseSurface: onCanvas,
    onInverseSurface: tokens.canvas,
    inversePrimary: tokens.accent,
  );

  final bw = tokens.borderWidth;
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: tokens.controlBorder, width: bw),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: tokens.canvas,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    extensions: [tokens],
    appBarTheme: AppBarTheme(
      backgroundColor: tokens.canvas,
      foregroundColor: onCanvas,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: tokens.border, width: bw)),
    ),
    cardTheme: CardThemeData(
      color: tokens.card,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tokens.border, width: bw),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: tokens.card,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: tokens.controlBorder,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        side: BorderSide(color: tokens.border, width: bw),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: tokens.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tokens.border, width: bw),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: tokens.border,
      thickness: bw,
      space: bw,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tokens.card,
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.accent, width: bw + 0.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.destructive, width: bw),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.destructive, width: bw + 0.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        side: WidgetStatePropertyAll(
          BorderSide(color: tokens.controlBorder, width: bw),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.accent;
          return tokens.card;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.onAccent;
          return onCanvas;
        }),
        iconColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.onAccent;
          return onCanvas;
        }),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    ),
    iconButtonTheme: const IconButtonThemeData(
      style: ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(48, 48))),
    ),
    textButtonTheme: const TextButtonThemeData(
      style: ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(48, 48))),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        side: WidgetStatePropertyAll(
          BorderSide(color: tokens.controlBorder, width: bw),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: tokens.muted,
      side: BorderSide(color: tokens.controlBorder, width: bw),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );
}
