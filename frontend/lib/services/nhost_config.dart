import 'package:flutter/foundation.dart';

/// Gerbang Nhost — SATU-SATUNYA titik yang memutuskan mode berjalan.
///
/// Alur:
/// 1. Buat project di https://app.nhost.io → dapatkan `subdomain` + `region`
///    (contoh dari URL app: `https://<subdomain>.region.nhost.run`).
/// 2. Isi `kSubdomain` & `kRegion` di bawah.
/// 3. Balik `kNhostEnabled` jadi `true`.
///
/// Selama masih `false`, seluruh service tetap terkompilasi & ter-analyze,
/// tapi runtime memakai [AppMode.dummy] — data dari `lib/data/dummy.dart`,
/// tanpa koneksi jaringan sama sekali.
const bool kNhostEnabled = true;

/// Subdomain project Nhost (tanpa `.nhost.run`).
const String kSubdomain = 'wyjrvxvmldgiijzsfvdb';

/// Region Nhost, mis. `ap-southeast-1` (Singapore) untuk Indonesia.
const String kRegion = 'ap-southeast-1';

enum AppMode { dummy, nhost }

extension AppModeX on AppMode {
  bool get isNhost => this == AppMode.nhost;

  String get label => isNhost ? 'Nhost live' : 'Data contoh';
}

/// Debug helper.
void debugLogMode(AppMode mode) {
  debugPrint('[RT54] mode: ${mode.label}');
}
