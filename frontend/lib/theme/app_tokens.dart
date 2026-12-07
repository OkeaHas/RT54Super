import 'package:flutter/material.dart';

/// Token desain RT 54 Super — **INA Digital Design System (IDDS)**.
///
/// Sumber nilai: `design.inadigital.go.id` (`--ina-*`), diambil langsung dari
/// CSS sistem desain itu — bukan dikira-kira. Palet, radius, spasi, dan skala
/// tipografi di bawah semuanya punya padanan token di sana:
///
/// | Di sini        | Token IDDS                       |
/// |----------------|----------------------------------|
/// | [brand-accent] | `--ina-blue-500` (INAgov blue)   |
/// | [bg]           | `--ina-neutral-50`               |
/// | [ink]          | `--ina-neutral-900`              |
/// | [muted]        | `--ina-neutral-600`              |
/// | [line]         | `--ina-neutral-200`              |
/// | ok/warn/bad/info | `--ina-sentiment-*`            |
/// | [AppRadius]    | `--ina-radius-*`                 |
/// | [AppText]      | skala Tipografi IDDS (px/px)     |
///
/// Aturan IDDS yang dipegang di sini:
/// - **Tidak ada gradasi pada tipografi** — teks selalu warna solid.
/// - Teks dan ikon memakai keluarga warna yang sama.
/// - Kontras mengikuti WCAG 2.2 AA: setiap pasangan tinta/latar sudah diuji.
abstract final class AppColors {
  // --- Permukaan & teks (netral IDDS) ---
  static const bg = Color(0xFFFDFBFB); // neutral-50
  static const surface = Color(0xFFFFFFFF); // neutral-25
  static const surfaceAlt = Color(0xFFF2F2F2); // neutral-100
  static const ink = Color(0xFF141414); // neutral-900
  static const inkSoft = Color(0xFF404040); // neutral-700
  static const muted = Color(0xFF525252); // neutral-600
  static const hint = Color(0xFF737373); // neutral-500
  static const line = Color(0xFFE5E5E5); // neutral-200
  static const lineSoft = Color(0xFFF2F2F2); // neutral-100
  static const lineStrong = Color(0xFFD4D4D4); // neutral-300

  // --- Identitas: INAgov blue ---
  static const accent = Color(0xFF0968F6); // blue-500
  static const accentDark = Color(0xFF0049B8); // blue-600
  static const accentDeep = Color(0xFF002A69); // blue-700
  static const accentSoft = Color(0xFFECF3FE); // blue-100
  static const accentSoftLine = Color(0xFFDCEAFE); // blue-200
  static const danger = Color(0xFFD50B0B); // red-600

  // --- Tinta status: selalu pasangan (tinta, latar tipis) ---
  static const ok = Color(0xFF288034); // green-600
  static const okSoft = Color(0xFFEDFDED); // green-100
  static const warn = Color(0xFF855F00); // yellow-600
  static const warnSoft = Color(0xFFFFF9EB); // yellow-100
  static const bad = Color(0xFFD50B0B); // red-600
  static const badSoft = Color(0xFFFDEDED); // red-100
  static const info = Color(0xFF0049B8); // blue-600
  static const infoSoft = Color(0xFFECF3FE); // blue-100
  static const plain = Color(0xFF525252); // neutral-600
  static const plainSoft = Color(0xFFF2F2F2); // neutral-100

  // --- Header: biru INAgov. IDDS melarang gradasi pada *teks*, bukan pada
  //     permukaan; gradasi di sini tetap satu keluarga warna (500→600 dan
  //     700→800) supaya tidak melanggar aturan "jangan gabung keluarga warna". ---
  static const headerWarga = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0968F6), Color(0xFF0049B8)], // blue-500 → blue-600
  );
  static const headerPengurus = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF002A69), Color(0xFF0E192A)], // blue-700 → blue-800
  );
  static const onHeader = Color(0xFFFFFFFF);
  static const onHeaderMuted = Color(0xE6FFFFFF);
  static const headerGlass = Color(0x29FFFFFF);
  static const headerGlassLine = Color(0x47FFFFFF);

  /// Baris aksen 2px di bawah header — penanda "layanan publik" khas IDDS.
  static const headerBar = Color(0xFFFFCC14); // yellow-400
}

/// Radius IDDS (`--ina-radius-*`): 2 / 4 / 6 / 8 / 12 / 16 / penuh.
abstract final class AppRadius {
  static const card = 12.0; // radius-xl
  static const tile = 8.0; // radius-lg
  static const tileIcon = 8.0; // radius-lg
  static const badge = 9999.0; // radius-full
  static const button = 8.0; // radius-lg
  static const field = 8.0; // radius-lg
  static const stat = 12.0; // radius-xl
  static const saldo = 16.0; // radius-2xl
}

/// Spasi IDDS (`--ina-spacing-*`, kelipatan 4 dengan setengah langkah).
abstract final class AppSpacing {
  static const screen = 16.0; // --ina-spacing-4
  static const cardGap = 12.0; // 3
  static const cardPadding = 16.0; // 4
  static const gridGap = 12.0; // 3
  static const tilePadding = 14.0;
  static const row = 10.0;
}

/// Angka rupiah wajib sejajar kolomnya — separator ribuan bukan huruf,
/// jadi tanpa tabular figures "1" dan "8" punya lebar berbeda dan kolom goyang.
const List<FontFeature> kTabularFigures = [FontFeature.tabularFigures()];

/// Keluarga huruf. IDDS memakai **Inter** untuk hampir seluruh tampilan;
/// disuplai `google_fonts` supaya tidak perlu mengunduh berkas font manual.
abstract final class AppFonts {
  static const nama = 'Inter';

  /// Bobot IDDS: 400 / 500 / 600 / 700 / 800.
  static const normal = FontWeight.w400;
  static const medium = FontWeight.w500;
  static const semibold = FontWeight.w600;
  static const bold = FontWeight.w700;
  static const extrabold = FontWeight.w800;
}

/// Skala tipografi IDDS — pasangan ukuran/tinggi baris persis seperti token.
///
/// | Gaya          | px / px |
/// |---------------|---------|
/// | Heading H5    | 24 / 32 |
/// | Body Large    | 20 / 28 |
/// | Body          | 18 / 26 |
/// | Body Small    | 16 / 24 |
/// | Caption       | 14 / 20 |
/// | Caption Small | 12 / 16 |
abstract final class AppText {
  static const headerGreeting = TextStyle(
      fontSize: 14, height: 20 / 14, color: AppColors.onHeaderMuted);
  static const headerName = TextStyle(
      fontSize: 20,
      height: 28 / 20,
      fontWeight: AppFonts.bold,
      color: AppColors.onHeader);
  static const saldoLabel = TextStyle(
      fontSize: 12,
      height: 16 / 12,
      letterSpacing: .5,
      fontWeight: AppFonts.semibold,
      color: AppColors.onHeaderMuted);
  static const saldoValue = TextStyle(
    fontSize: 28,
    height: 36 / 28,
    fontWeight: AppFonts.bold,
    color: AppColors.onHeader,
    fontFeatures: kTabularFigures,
  );

  static const appBarTitle = TextStyle(
      fontSize: 20,
      height: 28 / 20,
      fontWeight: AppFonts.bold,
      color: AppColors.ink);

  static const sectionTitle = TextStyle(
      fontSize: 18, height: 26 / 18, fontWeight: AppFonts.bold, color: AppColors.ink);
  static const sectionAction = TextStyle(
      fontSize: 14, height: 20 / 14, fontWeight: AppFonts.semibold, color: AppColors.accent);

  static const rowTitle = TextStyle(
      fontSize: 16, height: 24 / 16, fontWeight: AppFonts.medium, color: AppColors.ink);
  static const rowSubtitle = TextStyle(
      fontSize: 14, height: 20 / 14, color: AppColors.muted);
  static const rowAmount = TextStyle(
      fontSize: 16,
      height: 24 / 16,
      fontWeight: AppFonts.bold,
      fontFeatures: kTabularFigures);

  static const tileTitle = TextStyle(
      fontSize: 16, height: 24 / 16, fontWeight: AppFonts.semibold, color: AppColors.ink);
  static const tileSubtitle = TextStyle(
      fontSize: 14, height: 20 / 14, color: AppColors.muted);

  static const miniLabel = TextStyle(
      fontSize: 12, height: 16 / 12, letterSpacing: .3, color: AppColors.muted);
  static const miniValue = TextStyle(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: AppFonts.bold,
    color: AppColors.ink,
    fontFeatures: kTabularFigures,
  );

  static const badge = TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: AppFonts.semibold,
      letterSpacing: .2);
  static const fieldLabel = TextStyle(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: AppFonts.medium,
      color: AppColors.inkSoft);
  static const navLabel = TextStyle(
      fontSize: 12, height: 16 / 12, fontWeight: AppFonts.medium);

  static const body = TextStyle(fontSize: 16, height: 24 / 16, color: AppColors.ink);
  static const bodyMuted = TextStyle(fontSize: 16, height: 24 / 16, color: AppColors.muted);
}
