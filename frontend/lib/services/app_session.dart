import 'package:flutter/foundation.dart';

import '../models/data_rows.dart';
import '../models/domain.dart';
import 'auth_service.dart';
import 'rt54_repository.dart';

/// Sesi yang sedang berjalan — satu sumber kebenaran untuk uid, nama, dan
/// peran. Layar mendengarkan lewat [AppSession.state] (`ValueListenableBuilder`);
/// tidak ada layar yang menebak-nebak siapa yang sedang masuk.
class SessionState {
  const SessionState({
    this.uid,
    this.nama = '',
    this.nomorRumah = '',
    this.role = 'warga',
    this.statusAkun = 'aktif',
  });

  final String? uid;
  final String nama;
  final String nomorRumah;
  final String role;

  bool get isSignedIn => uid != null;
  bool get isPengurus => role == 'pengurus';

  /// `aktif` | `belum_aktif` | `diblokir`.
  ///
  /// Akun `belum_aktif` sudah boleh login (email + sandi benar) tetapi belum
  /// boleh memakai aplikasi: ia diarahkan ke layar Aktivasi kode undangan.
  final String statusAkun;
  bool get isAktif => statusAkun == 'aktif';
  bool get perluAktivasi => isSignedIn && !isAktif;

  static const kosong = SessionState();
}

abstract final class AppSession {
  /// Diubah hanya oleh [muatSesi] / [kosongkan].
  static final ValueNotifier<SessionState> state = ValueNotifier<SessionState>(
    SessionState.kosong,
  );

  static SessionState get now => state.value;

  static void kosongkan() => state.value = SessionState.kosong;
}

/// Tanda tangan keluar: putuskan sesi Nhost lalu kosongkan [AppSession].
Future<void> keluarSesi() async {
  try {
    await AuthService().keluar();
  } finally {
    AppSession.kosongkan();
  }
}

/// Tarik profil dari tabel `users` untuk sesi Nhost yang aktif, lalu isi
/// [AppSession]. Dipanggil sekali saat aplikasi start dan setiap kali
/// login/daftar berhasil.
///
/// Kalau baris `users` belum ada (trigger profil belum terpasang di project),
/// baris minimal dibuat di sini — supaya aplikasi tidak pernah mentok hanya
/// karena pendaftaran pertama belum punya profil.
Future<ProfilRow?> muatSesi() async {
  final auth = AuthService();
  final uid = auth.uid;
  if (uid == null) {
    AppSession.kosongkan();
    return null;
  }

  final repo = Rt54Repository();
  final profil = await repo.profilSaya(uid);

  if (profil == null) {
    final nama = auth.email?.split('@').first ?? 'Warga';
    await repo.simpanProfil(
      UserProfile(
        id: uid,
        nama: nama,
        role: auth.peranAplikasi,
        nomorRumah: '-',
      ),
    );
    AppSession.state.value = SessionState(
      uid: uid,
      nama: nama,
      nomorRumah: '-',
      role: auth.peranAplikasi,
      // Akun baru belum terhubung ke rumah mana pun; pengurus dikecualikan
      // supaya akun yang dibuat DEV di Console tidak terkunci di layar
      // aktivasi (ia tidak punya kode undangan milik siapa pun).
      statusAkun: auth.peranAplikasi == 'pengurus' ? 'aktif' : 'belum_aktif',
    );
    return ProfilRow(
      uid: uid,
      nama: nama,
      nomorRumah: '-',
      role: auth.peranAplikasi,
      statusAkun: auth.peranAplikasi == 'pengurus' ? 'aktif' : 'belum_aktif',
    );
  }

  AppSession.state.value = SessionState(
    uid: uid,
    nama: profil.nama,
    nomorRumah: profil.nomorRumah,
    role: profil.role,
    statusAkun: profil.isPengurus ? 'aktif' : profil.statusAkun,
  );

  return ProfilRow(
    uid: profil.id,
    nama: profil.nama,
    nomorRumah: profil.nomorRumah,
    role: profil.role,
    nomorKk: profil.nomorKk,
    kontak: profil.kontak,
    kontakDarurat: profil.kontakDarurat,
    statusAkun: profil.statusAkun,
  );
}
