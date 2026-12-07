import 'dart:async';

import 'package:nhost_dart/nhost_dart.dart';

import 'nhost_client.dart';

/// Pembungkus tipis di atas `NhostAuthClient` — nama method sengaja
/// dibuat Indonesia-friendly supaya layar tidak perlu tahu istilah Nhost.
class AuthService {
  NhostAuthClient get _auth => Nhost.instance.auth;

  User? get user => _auth.currentUser;
  String? get uid => _auth.currentUser?.id;
  String? get email => _auth.currentUser?.email;
  bool get isSignedIn => _auth.currentUser != null;

  /// Role Hasura = `user` (bawaan Nhost) | `pengurus`.
  ///
  /// Pembedaan warga/pengurus untuk aplikasi disimpan di kolom `users.role`,
  /// sedangkan yang menentukan izin di Hasura adalah role JWT. Karena itu
  /// pendaftaran memakai role dasar `user`; seorang pengurus dinaikkan
  /// lewat Console (Allowed Roles + Default Role = pengurus).
  String get defaultRole => _auth.currentUser?.defaultRole ?? 'user';

  /// Role aplikasi (`users.role`): `warga` | `pengurus`.
  String get peranAplikasi => defaultRole == 'pengurus' ? 'pengurus' : 'warga';

  Future<User?> masuk({required String email, required String password}) async {
    final res = await _auth.signInEmailPassword(email: email, password: password);
    return res.user;
  }

  Future<User?> daftar({
    required String email,
    required String password,
    String? nama,
  }) async {
    final res = await _auth.signUp(
      email: email,
      password: password,
      displayName: nama,
      defaultRole: 'user',
      roles: const ['user'],
      metadata: {
        'nama': nama,
      },
    );
    return res.user;
  }

  Future<void> keluar() => _auth.signOut();

  Future<void> kirimVerifikasiEmail(String email) =>
      _auth.sendVerificationEmail(email: email);

  /// Stream status login — `true` saat ada sesi aktif.
  Stream<bool> get statusStream {
    final controller = StreamController<bool>.broadcast();
    final unsubscribe = _auth.addAuthStateChangedCallback(
      (_) => controller.add(isSignedIn),
    );
    controller.onCancel = () {
      unsubscribe();
      controller.close();
    };
    controller.add(isSignedIn);
    return controller.stream;
  }
}
