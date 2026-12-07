import 'package:nhost_dart/nhost_dart.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan sesi Nhost (refresh token) lewat `shared_preferences`.
///
/// Hanya token sesi yang disimpan di sini — data finansial/iuran tidak pernah
/// ikut tersimpan lokal, sesuai keputusan desain PRD.
class SharedPrefsAuthStore extends AuthStore {
  SharedPrefsAuthStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) => _prefs.setString(key, value);

  @override
  Future<void> removeItem(String key) => _prefs.remove(key);
}
