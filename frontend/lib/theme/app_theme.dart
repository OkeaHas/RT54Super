import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_tokens.dart';

/// Terapkan keluarga huruf IDDS (**Inter**) pada sebuah gaya teks.
///
/// IDDS memakai Inter untuk hampir seluruh tampilan; `google_fonts` yang
/// menyediakannya, jadi tidak ada berkas font yang perlu diunduh manual.
TextStyle _f(TextStyle s) => GoogleFonts.inter(textStyle: s);

/// ThemeData tunggal untuk seluruh aplikasi.
///
/// Semua warna diambil dari [AppColors] — tidak ada nilai heksadesimal lepas
/// di luar file token, supaya perubahan tema cukup satu tempat. Nilai-nilainya
/// adalah token INA Digital Design System; lihat `app_tokens.dart`.
ThemeData buildRt54Theme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.accent).copyWith(
    primary: AppColors.accent,
    onPrimary: Colors.white,
    primaryContainer: AppColors.accentSoft,
    onPrimaryContainer: AppColors.accentDeep,
    secondary: AppColors.accentDark,
    onSecondary: Colors.white,
    error: AppColors.bad,
    onError: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.hint,
    outlineVariant: AppColors.line,
    surfaceContainerHighest: AppColors.surfaceAlt,
  );

  const border = OutlineInputBorder(
    borderSide: BorderSide(color: AppColors.line),
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.field)),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppFonts.nama,
    scaffoldBackgroundColor: AppColors.bg,
    dividerTheme: const DividerThemeData(
        color: AppColors.lineSoft, thickness: 1, space: 1),
    iconTheme: const IconThemeData(color: AppColors.muted, size: 22),
    splashFactory: InkRipple.splashFactory,

    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: _f(AppText.appBarTitle),
      iconTheme: const IconThemeData(color: AppColors.ink, size: 22),
      shape: const Border(bottom: BorderSide(color: AppColors.line)),
    ),

    textTheme: TextTheme(
      titleLarge: _f(AppText.headerName),
      titleMedium: _f(AppText.tileTitle),
      titleSmall: _f(AppText.sectionTitle),
      bodyLarge: _f(AppText.body),
      bodyMedium: _f(AppText.rowTitle),
      bodySmall: _f(AppText.rowSubtitle),
      labelLarge: _f(AppText.sectionAction),
      labelSmall: _f(AppText.fieldLabel),
    ).apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),

    cardTheme: const CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
        side: BorderSide(color: AppColors.line),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: _f(AppText.bodyMuted.copyWith(color: AppColors.hint)),
      labelStyle: _f(AppText.fieldLabel),
      floatingLabelStyle: _f(AppText.fieldLabel.copyWith(color: AppColors.accent)),
      border: border,
      enabledBorder: border,
      focusedBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.accent, width: 2),
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.field)),
      ),
      errorBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.bad),
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.field)),
      ),
    ),

    // Minimal 48px — target sentuh IDDS/WCAG 2.2 AA.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button)),
        textStyle: _f(const TextStyle(
            fontSize: 16, height: 24 / 16, fontWeight: AppFonts.semibold)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.accent,
        minimumSize: const Size.fromHeight(48),
        side: const BorderSide(color: AppColors.accent, width: 1.5),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button)),
        textStyle: _f(const TextStyle(
            fontSize: 16, height: 24 / 16, fontWeight: AppFonts.semibold)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accent,
        textStyle: _f(AppText.sectionAction),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    ),

    chipTheme: const ChipThemeData(
      backgroundColor: AppColors.surfaceAlt,
      side: BorderSide(color: AppColors.line),
      shape: StadiumBorder(),
      labelStyle: AppText.badge,
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    ),

    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: _f(const TextStyle(fontSize: 14, color: Colors.white)),
      behavior: SnackBarBehavior.floating,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.saldo))),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card))),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.accent),
    listTileTheme: const ListTileThemeData(
        iconColor: AppColors.muted, textColor: AppColors.ink),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColors.accent,
      unselectedLabelColor: AppColors.muted,
      indicatorColor: AppColors.accent,
    ),
  );
}
