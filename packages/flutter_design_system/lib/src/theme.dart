import 'package:flutter/material.dart';

import 'tokens.g.dart';

/// Font families are addressed through this package so consumers get them.
abstract final class JobyFonts {
  static const String body = 'packages/joby_design_system/Poppins';
  static const String display = 'packages/joby_design_system/BrunoAceSC';
}

/// Light theme only: the mobile app has no dark theme.
///
/// Sizes are logical pixels. The mobile app scales with `flutter_screenutil`;
/// wider screens must not.
abstract final class JobyTheme {
  static TextStyle _display(double size, {Color color = JobyColors.textStrong}) =>
      TextStyle(
        fontFamily: JobyFonts.display,
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: color,
      );

  static TextStyle _body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = JobyColors.textPrimary,
  }) => TextStyle(
    fontFamily: JobyFonts.body,
    fontSize: size,
    fontWeight: weight,
    color: color,
  );

  static OutlineInputBorder _inputBorder([BorderSide side = BorderSide.none]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(JobyRadius.control),
        borderSide: side,
      );

  static RoundedRectangleBorder _rounded(double radius) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));

  static ThemeData get light {
    final colorScheme =
        ColorScheme.fromSeed(seedColor: JobyColors.primary).copyWith(
          primary: JobyColors.primary,
          onPrimary: JobyColors.onPrimary,
          error: JobyColors.error,
          surface: JobyColors.surface,
          onSurface: JobyColors.textPrimary,
          onSurfaceVariant: JobyColors.textSecondary,
          outline: JobyColors.borderStrong,
          outlineVariant: JobyColors.border,
          surfaceTint: Colors.transparent,
        );

    final primaryButton = FilledButton.styleFrom(
      backgroundColor: JobyColors.primary,
      foregroundColor: JobyColors.onPrimary,
      minimumSize: const Size(64, JobySize.buttonHeight),
      elevation: 0,
      shape: _rounded(JobyRadius.control),
      textStyle: _body(JobyFontSize.title, weight: FontWeight.bold),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: JobyFonts.body,
      scaffoldBackgroundColor: JobyColors.surface,
      textTheme: TextTheme(
        headlineSmall: _display(JobyFontSize.display),
        titleLarge: _display(JobyFontSize.appBar),
        titleMedium: _body(JobyFontSize.title, weight: FontWeight.bold),
        bodyLarge: _body(JobyFontSize.title),
        bodyMedium: _body(JobyFontSize.body),
        bodySmall: _body(JobyFontSize.caption, color: JobyColors.textSecondary),
        labelLarge: _body(JobyFontSize.body, weight: FontWeight.w600),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: JobyColors.surface,
        foregroundColor: JobyColors.textStrong,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: _display(JobyFontSize.appBar),
      ),
      filledButtonTheme: FilledButtonThemeData(style: primaryButton),
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButton),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: JobyColors.surface,
          foregroundColor: JobyColors.textStrong,
          minimumSize: const Size(64, JobySize.buttonHeight),
          side: const BorderSide(color: JobyColors.borderStrong),
          shape: _rounded(JobyRadius.control),
          textStyle: _display(JobyFontSize.button),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: JobyColors.primary,
          shape: _rounded(JobyRadius.buttonSmall),
          textStyle: _body(JobyFontSize.body, weight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: JobyColors.inputFill,
        hintStyle: _body(JobyFontSize.body, color: JobyColors.inputHint),
        prefixIconColor: JobyColors.iconMuted,
        suffixIconColor: JobyColors.iconMuted,
        border: _inputBorder(),
        enabledBorder: _inputBorder(),
        disabledBorder: _inputBorder(),
        focusedBorder: _inputBorder(
          const BorderSide(color: JobyColors.primary, width: 1.5),
        ),
        errorBorder: _inputBorder(
          const BorderSide(color: JobyColors.danger, width: 1.5),
        ),
        focusedErrorBorder: _inputBorder(
          const BorderSide(color: JobyColors.dangerAccent, width: 2),
        ),
      ),
      cardTheme: CardThemeData(
        color: JobyColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JobyRadius.card),
          side: const BorderSide(color: JobyColors.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: JobyColors.surface,
        shape: _rounded(JobyRadius.dialog),
        titleTextStyle: _display(
          JobyFontSize.appBar,
          color: JobyColors.textPrimary,
        ),
        contentTextStyle: _body(
          JobyFontSize.body,
          color: JobyColors.textSecondary,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: JobyColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(JobyRadius.sheet),
          ),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: JobyColors.primary,
        linearTrackColor: JobyColors.muted,
      ),
      dividerTheme: const DividerThemeData(color: JobyColors.border),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: JobyColors.primary,
        indicatorColor: JobyColors.navIndicator,
        indicatorShape: const CircleBorder(),
        selectedIconTheme: const IconThemeData(color: JobyColors.onPrimary),
        unselectedIconTheme: const IconThemeData(color: JobyColors.onPrimary),
        selectedLabelTextStyle: _display(
          JobyFontSize.nav,
          color: JobyColors.onPrimary,
        ),
        unselectedLabelTextStyle: _display(
          JobyFontSize.nav,
          color: JobyColors.onPrimary,
        ).copyWith(fontWeight: FontWeight.normal),
      ),
    );
  }

  /// Destructive confirmation, as in the mobile logout dialog.
  static ButtonStyle get destructiveButton => FilledButton.styleFrom(
    backgroundColor: JobyColors.danger,
    foregroundColor: JobyColors.onPrimary,
    elevation: 0,
    shape: _rounded(JobyRadius.buttonSmall),
  );
}
