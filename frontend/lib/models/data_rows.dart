/// Baris siap-tampil (view model) — bentuk yang diminta layar, bukan bentuk
/// tabel. Lapisan [Rt54Data] yang menerjemahkan baris PostgreSQL/Hasura
/// (atau data contoh) ke bentuk ini, supaya layar tidak pernah tahu
/// dari mana datanya berasal.
library;

/// Ringkasan kas: saldo SELALU Σ masuk − Σ keluar (PRD §6.2),
/// tidak pernah diisi manual.
class RingkasanKas {
  const RingkasanKas({
    required this.masuk,
    required this.keluar,
    required this.saldo,
  });

  final int masuk;
  final int keluar;
  final int saldo;
}

/// Satu baris pengumuman.
class PengumumanRow {
  const PengumumanRow({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.preview,
    required this.waktu,
    this.isi = '',
  });

  final String id;
  final String judul;

  /// Nilai mentah kolom `kategori` — `penting` | `umum`.
  final String kategori;
  final String preview;
  final String waktu;

  /// Isi lengkap untuk layar detail; [preview] hanya cuplikan satu baris.
  final String isi;
}

/// Satu bulan iuran milik seseorang.
class IuranRow {
  const IuranRow({
    required this.bulan,
    required this.tahun,
    required this.status,
    required this.jumlah,
  });

  final int bulan;
  final int tahun;

  /// `lunas` | `belum` | `menunggak`.
  final String status;
  final int jumlah;
}

/// Satu KK di daftar kelola iuran pengurus.
class KkRow {
  const KkRow({
    required this.userId,
    required this.kode,
    required this.nama,
    required this.nomorRumah,
    required this.status,
  });

  /// uid Nhost — dipakai saat pengurus menandai lunas.
  final String userId;
  final String kode;
  final String nama;
  final String nomorRumah;
  final String status;
}

/// Satu laporan lingkungan — dipakai layar warga maupun pengurus.
class LaporanRow {
  const LaporanRow({
    required this.id,
    required this.judul,
    required this.pelapor,
    required this.kode,
    required this.status,
    required this.waktu,
    this.deskripsi = '',
    this.lokasi,
    this.catatanPengurus,
  });

  final String id;
  final String judul;
  final String pelapor;

  /// Nomor tampil, mis. `#L-8F2`.
  final String kode;

  /// `dilaporkan` | `diproses` | `selesai`.
  final String status;
  final String waktu;
  final String deskripsi;
  final String? lokasi;
  final String? catatanPengurus;
}

/// Satu baris buku kas.
class KasRow {
  const KasRow({
    required this.id,
    required this.kategori,
    required this.keterangan,
    required this.jumlah,
    required this.masuk,
    required this.waktu,
  });

  final String id;
  final String kategori;
  final String keterangan;
  final int jumlah;
  final bool masuk;
  final String waktu;
}

/// Profil pengguna yang sedang masuk.
class ProfilRow {
  const ProfilRow({
    required this.uid,
    required this.nama,
    required this.nomorRumah,
    required this.role,
    this.nomorKk,
    this.kontak,
    this.kontakDarurat,
    this.statusAkun = 'aktif',
  });

  final String uid;
  final String nama;
  final String nomorRumah;

  /// `warga` | `pengurus`.
  final String role;
  final String? nomorKk;
  final String? kontak;
  final String? kontakDarurat;

  /// `aktif` | `belum_aktif` | `diblokir`.
  final String statusAkun;

  bool get isPengurus => role == 'pengurus';
}

// ─────────────────────── onboarding: rumah & aktivasi ───────────────────────

/// Satu rumah/KK di layar **Data Rumah** milik pengurus.
class RumahRow {
  const RumahRow({
    required this.id,
    required this.nomorRumah,
    required this.namaKepala,
    required this.kode,
    required this.jumlahAnggota,
    required this.jumlahAktif,
    this.nomorKk,
    this.kodeKedaluwarsa,
  });

  final String id;
  final String nomorRumah;
  final String namaKepala;

  /// Kode undangan bentuk `ABCD-EFGH` — dibagikan lewat WA.
  final String kode;

  /// Jumlah orang terdaftar di KK ini (termasuk yang belum punya akun).
  final int jumlahAnggota;

  /// Jumlah akun yang sudah aktif di rumah ini.
  final int jumlahAktif;
  final String? nomorKk;
  final DateTime? kodeKedaluwarsa;

  bool get punyaKode => kode.trim().isNotEmpty;

  /// Kode kedaluwarsa → pengurus perlu menerbitkan yang baru.
  bool get kodeBasi {
    final batas = kodeKedaluwarsa;
    return batas != null && batas.isBefore(DateTime.now());
  }

  bool get adaYangAktif => jumlahAktif > 0;
}

/// Satu orang (NIK) di dalam satu KK.
class AnggotaRow {
  const AnggotaRow({
    required this.id,
    required this.nama,
    required this.hubungan,
    this.nik,
    this.punyaAkun = false,
  });

  final String id;
  final String nama;

  /// `kepala` | `istri` | `anak` | `lain`.
  final String hubungan;
  final String? nik;

  /// Sudah menautkan akun aplikasi ke NIK ini.
  final bool punyaAkun;

  /// NIK disamarkan di layar: hanya 4 angka terakhir yang tampak.
  String get nikSamar {
    final n = (nik ?? '').trim();
    if (n.length < 5) return '—';
    return '${'•' * (n.length - 4)}${n.substring(n.length - 4)}';
  }

  String get labelHubungan => switch (hubungan) {
    'kepala' => 'Kepala keluarga',
    'istri' => 'Istri',
    'anak' => 'Anak',
    _ => 'Anggota lain',
  };
}

/// Rumah milik warga yang sedang masuk (`keluarga` + daftar `anggota`).
class KeluargaRow {
  const KeluargaRow({required this.rumah, required this.anggota});

  final RumahRow rumah;
  final List<AnggotaRow> anggota;
}

/// Jawaban server atas satu percobaan aktivasi — dibaca dari baris
/// `public.klaim` yang dinilai trigger `public.proses_klaim()`.
class HasilAktivasi {
  const HasilAktivasi({required this.status, required this.pesan});

  /// `menunggu` | `aktif` | `gagal`.
  final String status;
  final String pesan;

  bool get berhasil => status == 'aktif';
  bool get gagal => status == 'gagal';
  bool get masihMenunggu => status == 'menunggu';

  factory HasilAktivasi.fromJson(Map<String, dynamic> json) => HasilAktivasi(
    status: (json['status'] ?? 'menunggu').toString(),
    pesan: (json['pesan'] ?? '').toString(),
  );
}

// ───────────────────── fase UAS: ronda & inventaris ─────────────────────

/// Satu shift ronda siap tampil.
class RondaRow {
  const RondaRow({
    required this.id,
    required this.tanggal,
    required this.shift,
    required this.namaPetugas,
    required this.nomorRumah,
    this.statusHadir,
  });

  final String id;
  final String tanggal;

  /// `pagi` | `sore` | `malam`.
  final String shift;
  final String namaPetugas;
  final String nomorRumah;

  /// `hadir` | `izin` | `alpha` | `null`.
  final String? statusHadir;

  bool get sudahDitandai => (statusHadir ?? '').trim().isNotEmpty;
}

/// Satu barang inventaris RT.
class BarangRow {
  const BarangRow({
    required this.id,
    required this.nama,
    required this.jumlah,
    required this.status,
  });

  final String id;
  final String nama;
  final int jumlah;

  /// `tersedia` | `dipinjam`.
  final String status;

  bool get tersedia => status == 'tersedia';
}

/// Satu permintaan pinjam barang.
class PinjamRow {
  const PinjamRow({
    required this.id,
    required this.barang,
    required this.pemohon,
    required this.status,
    this.mulai,
    this.selesai,
  });

  final String id;
  final String barang;
  final String pemohon;

  /// `menunggu` | `disetujui` | `ditolak` | `selesai`.
  final String status;
  final String? mulai;
  final String? selesai;

  bool get menunggu => status == 'menunggu';
}
