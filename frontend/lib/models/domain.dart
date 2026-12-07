/// Model domain RT 54 Super — dipetakan langsung dari baris PostgreSQL/Hasura.
///
/// Nama field mengikuti kolom `snake_case` di database supaya `fromJson`
/// cukup `json['kolom']` tanpa lapisan mapping tambahan.
library;

T _pick<T>(Map<String, dynamic> json, String key, T fallback) {
  final v = json[key];
  if (v == null) return fallback;
  return v as T;
}

DateTime? _date(Map<String, dynamic> json, String key) {
  final v = json[key];
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

// ─────────────────────────────────────────────────────────────
// users
// ─────────────────────────────────────────────────────────────

class UserProfile {
  const UserProfile({
    required this.id,
    required this.nama,
    required this.role,
    required this.nomorRumah,
    this.nomorKk,
    this.kontak,
    this.kontakDarurat,
    this.verified = false,
    this.statusAkun = 'aktif',
    this.createdAt,
  });

  /// PK = uid Nhost (auth.users.id).
  final String id;
  final String nama;

  /// `warga` | `pengurus` — sinkron dengan Hasura role.
  final String role;
  final String nomorRumah;
  final String? nomorKk;
  final String? kontak;
  final String? kontakDarurat;
  final bool verified;

  /// `aktif` | `belum_aktif` | `diblokir` (lihat migrasi 03).
  ///
  /// Akun yang baru mendaftar mulai dari `belum_aktif`; ia baru boleh masuk
  /// ke beranda setelah aktivasi kode undangan berhasil.
  final String statusAkun;
  final DateTime? createdAt;

  bool get isPengurus => role == 'pengurus';
  bool get isAktif => statusAkun == 'aktif';

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: _pick(json, 'id', ''),
    nama: _pick(json, 'nama', ''),
    role: _pick(json, 'role', 'warga'),
    nomorRumah: _pick(json, 'nomor_rumah', ''),
    nomorKk: json['nomor_kk'] as String?,
    kontak: json['kontak'] as String?,
    kontakDarurat: json['kontak_darurat'] as String?,
    verified: _pick(json, 'verified', false),
    statusAkun: _pick(json, 'status_akun', 'aktif'),
    createdAt: _date(json, 'created_at'),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'role': role,
    'nomor_rumah': nomorRumah,
    'nomor_kk': nomorKk,
    'kontak': kontak,
    'kontak_darurat': kontakDarurat,
    'verified': verified,
    'status_akun': statusAkun,
  };
}

// ─────────────────────────────────────────────────────────────
// iuran
// ─────────────────────────────────────────────────────────────

class Iuran {
  const Iuran({
    required this.id,
    required this.userId,
    required this.bulan,
    required this.tahun,
    required this.status,
    this.tanggalBayar,
    this.jumlah = 50000,
    this.dicatatOleh,
  });

  final String id;
  final String userId;
  final int bulan;
  final int tahun;

  /// `lunas` | `belum` | `menunggak`.
  final String status;
  final DateTime? tanggalBayar;
  final int jumlah;
  final String? dicatatOleh;

  bool get lunas => status == 'lunas';

  factory Iuran.fromJson(Map<String, dynamic> json) => Iuran(
    id: _pick(json, 'id', ''),
    userId: _pick(json, 'user_id', ''),
    bulan: _pick(json, 'bulan', 1),
    tahun: _pick(json, 'tahun', 2026),
    status: _pick(json, 'status', 'belum'),
    tanggalBayar: _date(json, 'tanggal_bayar'),
    jumlah: _pick(json, 'jumlah', 50000),
    dicatatOleh: json['dicatat_oleh'] as String?,
  );
}

// ─────────────────────────────────────────────────────────────
// kas_transaksi
// ─────────────────────────────────────────────────────────────

class KasTransaksi {
  const KasTransaksi({
    required this.id,
    required this.tipe,
    required this.kategori,
    required this.jumlah,
    this.keterangan,
    this.buktiFoto,
    this.tanggal,
    this.dicatatOleh,
  });

  final String id;

  /// `masuk` | `keluar`.
  final String tipe;
  final String kategori;
  final int jumlah;
  final String? keterangan;
  final String? buktiFoto;
  final DateTime? tanggal;
  final String? dicatatOleh;

  bool get isMasuk => tipe == 'masuk';

  factory KasTransaksi.fromJson(Map<String, dynamic> json) => KasTransaksi(
    id: _pick(json, 'id', ''),
    tipe: _pick(json, 'tipe', 'masuk'),
    kategori: _pick(json, 'kategori', 'iuran'),
    jumlah: _pick(json, 'jumlah', 0),
    keterangan: json['keterangan'] as String?,
    buktiFoto: json['bukti_foto'] as String?,
    tanggal: _date(json, 'tanggal'),
    dicatatOleh: json['dicatat_oleh'] as String?,
  );
}

// ─────────────────────────────────────────────────────────────
// laporan_lingkungan
// ─────────────────────────────────────────────────────────────

class Laporan {
  const Laporan({
    required this.id,
    required this.userId,
    required this.kategori,
    required this.deskripsi,
    required this.status,
    this.foto,
    this.lokasi,
    this.catatanPengurus,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String kategori;
  final String deskripsi;

  /// `dilaporkan` | `diproses` | `selesai`.
  final String status;
  final String? foto;
  final String? lokasi;
  final String? catatanPengurus;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Laporan.fromJson(Map<String, dynamic> json) => Laporan(
    id: _pick(json, 'id', ''),
    userId: _pick(json, 'user_id', ''),
    kategori: _pick(json, 'kategori', 'umum'),
    deskripsi: _pick(json, 'deskripsi', ''),
    status: _pick(json, 'status', 'dilaporkan'),
    foto: json['foto'] as String?,
    lokasi: json['lokasi'] as String?,
    catatanPengurus: json['catatan_pengurus'] as String?,
    createdAt: _date(json, 'created_at'),
    updatedAt: _date(json, 'updated_at'),
  );
}

// ─────────────────────────────────────────────────────────────
// pengumuman
// ─────────────────────────────────────────────────────────────

class Pengumuman {
  const Pengumuman({
    required this.id,
    required this.judul,
    required this.isi,
    required this.kategori,
    this.dibuatOleh,
    this.createdAt,
  });

  final String id;
  final String judul;
  final String isi;

  /// `penting` | `umum`.
  final String kategori;
  final String? dibuatOleh;
  final DateTime? createdAt;

  factory Pengumuman.fromJson(Map<String, dynamic> json) => Pengumuman(
    id: _pick(json, 'id', ''),
    judul: _pick(json, 'judul', ''),
    isi: _pick(json, 'isi', ''),
    kategori: _pick(json, 'kategori', 'umum'),
    dibuatOleh: json['dibuat_oleh'] as String?,
    createdAt: _date(json, 'created_at'),
  );
}

// ─────────────────────────────────────────────────────────────
// Fase UAS — jadwal_ronda, inventaris, peminjaman
// ─────────────────────────────────────────────────────────────

class JadwalRonda {
  const JadwalRonda({
    required this.id,
    required this.userId,
    required this.tanggal,
    required this.shift,
    this.statusHadir,
    this.namaPetugas = '',
    this.nomorRumah = '',
    this.dibuatOleh,
  });

  final String id;
  final String userId;
  final DateTime? tanggal;
  final String shift;
  final String? statusHadir;

  /// Nama petugas datang dari view `v_jadwal_ronda` — warga tidak punya izin
  /// membaca baris `warga` milik orang lain, jadi nama disatukan di server.
  final String namaPetugas;
  final String nomorRumah;
  final String? dibuatOleh;

  /// `hadir` | `izin` | `alpha` | `null` (belum ditandai).
  bool get sudahDitandai => (statusHadir ?? '').trim().isNotEmpty;

  factory JadwalRonda.fromJson(Map<String, dynamic> json) => JadwalRonda(
    id: _pick(json, 'id', ''),
    userId: _pick(json, 'user_id', ''),
    tanggal: _date(json, 'tanggal'),
    shift: _pick(json, 'shift', 'malam'),
    statusHadir: json['status_hadir'] as String?,
    namaPetugas: _pick(json, 'nama_petugas', ''),
    nomorRumah: _pick(json, 'nomor_rumah', ''),
    dibuatOleh: json['dibuat_oleh'] as String?,
  );
}

class Inventaris {
  const Inventaris({
    required this.id,
    required this.namaBarang,
    required this.statusKetersediaan,
    this.jumlah = 1,
  });

  final String id;
  final String namaBarang;
  final int jumlah;

  /// `tersedia` | `dipinjam`.
  final String statusKetersediaan;

  bool get tersedia => statusKetersediaan == 'tersedia';

  factory Inventaris.fromJson(Map<String, dynamic> json) => Inventaris(
    id: _pick(json, 'id', ''),
    namaBarang: _pick(json, 'nama_barang', ''),
    statusKetersediaan: _pick(json, 'status_ketersediaan', 'tersedia'),
    jumlah: json['jumlah'] is int
        ? json['jumlah'] as int
        : int.tryParse('${json['jumlah'] ?? 1}') ?? 1,
  );
}

class Peminjaman {
  const Peminjaman({
    required this.id,
    required this.inventarisId,
    required this.userId,
    this.tanggalMulai,
    this.tanggalSelesai,
    required this.status,
    this.namaBarang = '',
    this.namaPemohon = '',
    this.nomorRumah = '',
  });

  final String id;
  final String inventarisId;
  final String userId;
  final DateTime? tanggalMulai;
  final DateTime? tanggalSelesai;

  /// `menunggu` | `disetujui` | `ditolak` | `selesai`.
  final String status;
  final String namaBarang;
  final String namaPemohon;
  final String nomorRumah;

  factory Peminjaman.fromJson(Map<String, dynamic> json) {
    final barang = json['barang'] as Map<String, dynamic>?;
    final pemohon = json['pemohon'] as Map<String, dynamic>?;
    return Peminjaman(
      id: _pick(json, 'id', ''),
      inventarisId: _pick(json, 'inventaris_id', ''),
      userId: _pick(json, 'user_id', ''),
      tanggalMulai: _date(json, 'tanggal_mulai'),
      tanggalSelesai: _date(json, 'tanggal_selesai'),
      status: _pick(json, 'status', 'menunggu'),
      namaBarang: barang == null ? '' : _pick(barang, 'nama_barang', ''),
      namaPemohon: pemohon == null ? '' : _pick(pemohon, 'nama', ''),
      nomorRumah: pemohon == null ? '' : _pick(pemohon, 'nomor_rumah', ''),
    );
  }
}
