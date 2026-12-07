import 'package:flutter/widgets.dart';

/// Satu tombol peran opsional di layar Profil (warga) / Akun (pengurus).
///
/// Dipakai hanya saat tombolnya memang masuk akal:
///  * mode data contoh → menukar peran untuk keperluan demo,
///  * pengurus yang sedang melihat tampilan warga → kembali ke tampilan
///    pengurus.
///
/// Warga biasa tidak pernah melihat tombol ini, dan di mode Nhost menukar
/// tampilan **tidak pernah** mengeluarkan sesi — hak akses tetap ditentukan
/// izin Hasura di server.
typedef AksiPeran = ({String label, VoidCallback aksi});
