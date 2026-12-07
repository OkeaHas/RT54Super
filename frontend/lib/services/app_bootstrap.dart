import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_store.dart';
import 'nhost_client.dart';
import 'nhost_config.dart';

/// Inisialisasi runtime.
///
/// Mengembalikan [AppMode] yang menentukan apakah aplikasi menarik data dari
/// Nhost atau tetap memakai `lib/data/dummy.dart`.
Future<AppMode> bootstrapApp() async {
  if (!kNhostEnabled) return AppMode.dummy;

  try {
    final prefs = await SharedPreferences.getInstance();
    Nhost.init(SharedPrefsAuthStore(prefs));

    // Coba pulihkan sesi dari token tersimpan; gagal = belum pernah login.
    try {
      await Nhost.instance.auth.signInWithStoredCredentials();
    } catch (_) {
      // tidak ada sesi tersimpan — bukan error fatal.
    }

    return AppMode.nhost;
  } catch (e, st) {
    debugPrint('[RT54] gagal init Nhost, jatuh ke mode dummy: $e');
    debugPrint('$st');
    return AppMode.dummy;
  }
}
