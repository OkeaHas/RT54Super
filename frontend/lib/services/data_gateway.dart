import 'dart:typed_data';

import '../data/dummy.dart';
import '../models/data_rows.dart';
import '../models/domain.dart';
import '../util/format.dart';
import 'app_session.dart';
import 'nhost_config.dart';
import 'rt54_repository.dart';

/// Gerbang data tunggal: layar memanggil kelas ini, kelas ini yang memutuskan
/// apakah jawabannya datang dari PostgreSQL/Hasura (Nhost) atau dari
/// `lib/data/dummy.dart`.
///
/// Aturan [live]:
///  * `kNhostEnabled == true` (lihat `nhost_config.dart`), DAN
///  * ada sesi login aktif ([AppSession]).
///
/// Selama salah satunya belum terpenuhi, jawaban datang dari data contoh —
/// supaya aplikasi tetap bisa dijalankan/dinilai tanpa koneksi, dan begitu
/// login berhasil seluruh layar otomatis berpindah ke data nyata tanpa
/// mengubah satu baris pun di layar.
abstract final class Rt54Data {
  static final Rt54Repository _repo = Rt54Repository();

  static bool get live => kNhostEnabled && AppSession.now.isSignedIn;

  static String get _uid => AppSession.now.uid!;

  // ─────────────────────────── pengumuman ───────────────────────────

  /// [batas] = jumlah terbaru yang diambil (layar beranda cukup 3).
  static Future<List<PengumumanRow>> pengumuman({int? batas}) async {
    if (!live) {
      final rows = [
        for (final a in AppDummy.announcements)
          PengumumanRow(
            id: a.$1,
            judul: a.$1,
            kategori: a.$2.toLowerCase(),
            preview: a.$3,
            waktu: a.$4,
            isi: a.$3,
          ),
      ];
      return batas == null ? rows : rows.take(batas).toList();
    }

    final data = await _repo.pengumumanSemua(batas: batas);
    return [
      for (final p in data)
        PengumumanRow(
          id: p.id,
          judul: p.judul,
          kategori: p.kategori,
          preview: _ringkas(p.isi),
          waktu: waktuRelatif(p.createdAt),
          isi: p.isi,
        ),
    ];
  }

  // ───────────────────────────── iuran ─────────────────────────────

  static Future<List<IuranRow>> iuranSaya() async {
    if (!live) return _iuranDummy(AppDummy.iuran);

    final rows = await _repo.iuranSaya(_uid);
    return [
      for (final r in rows)
        IuranRow(
          bulan: r.bulan,
          tahun: r.tahun,
          status: r.status,
          jumlah: r.jumlah,
        ),
    ];
  }

  /// Tunggakan = status selain `lunas`, terbaru di depan.
  static Future<List<IuranRow>> tunggakanSaya() async {
    if (!live) return _iuranDummy(AppDummy.tunggakan);

    final rows = await _repo.iuranSaya(_uid);
    return [
      for (final r in rows.where((r) => !r.lunas))
        IuranRow(
          bulan: r.bulan,
          tahun: r.tahun,
          status: r.status,
          jumlah: r.jumlah,
        ),
    ];
  }

  static List<IuranRow> _iuranDummy(List<(int, int, String, int)> src) => [
    for (final (bulan, tahun, status, jumlah) in src)
      IuranRow(
        bulan: bulan,
        tahun: tahun,
        status: status.toLowerCase(),
        jumlah: jumlah,
      ),
  ];

  // ───────────────────── daftar KK + kelola iuran ─────────────────────

  /// Daftar KK beserta status iuran pada bulan [bulan]/[tahun].
  /// Baris yang belum pernah tercatat dianggap `belum`.
  static Future<List<KkRow>> daftarKk({int? bulan, int? tahun}) async {
    if (!live) {
      return [
        for (final (kode, nama, rumah, status) in AppDummy.kekk)
          KkRow(
            userId: 'dummy-$kode',
            kode: kode,
            nama: nama,
            nomorRumah: '$rumah',
            status: status.toLowerCase(),
          ),
      ];
    }

    final now = DateTime.now();
    final b = bulan ?? now.month;
    final t = tahun ?? now.year;

    final warga = await _repo.semuaWarga();
    final iuran = await _repo.iuranBulan(tahun: t, bulan: b);
    final status = {for (final i in iuran) i.userId: i.status};

    return [
      for (final w in warga.where((w) => !w.isPengurus))
        KkRow(
          userId: w.id,
          kode: w.nomorKk ?? _kodePendek(w.id),
          nama: w.nama,
          nomorRumah: w.nomorRumah,
          status: status[w.id] ?? 'belum',
        ),
    ];
  }

  /// Catat pembayaran satu KK untuk satu bulan (upsert di sisi Postgres).
  static Future<void> tandaiLunas({
    required String userId,
    required int bulan,
    required int tahun,
    int jumlah = 50000,
  }) async {
    if (!live) return;
    await _repo.tandaiLunas(
      userId: userId,
      bulan: bulan,
      tahun: tahun,
      dicatatOleh: _uid,
      jumlah: jumlah,
    );
  }

  // ──────────────────────────── laporan ────────────────────────────

  static Future<List<LaporanRow>> laporanSaya() async {
    if (!live) return _laporanDummy(AppDummy.laporanSaya, pengurus: false);

    final rows = await _repo.laporanSaya(_uid);
    return [for (final l in rows) _laporanRow(l, _namaPelapor(l.userId))];
  }

  static Future<List<LaporanRow>> laporanSemua() async {
    if (!live) return _laporanDummy(AppDummy.laporanSemua, pengurus: true);

    final rows = await _repo.laporanSemua();
    final nama = await _petaNama();
    return [for (final l in rows) _laporanRow(l, nama[l.userId] ?? 'Warga')];
  }

  static Future<void> kirimLaporan({
    required String kategori,
    required String deskripsi,
    String? lokasi,
    String? fotoId,
  }) async {
    if (!live) return;
    await _repo.tambahLaporan(
      userId: _uid,
      kategori: kategori,
      deskripsi: deskripsi,
      lokasi: lokasi,
      foto: fotoId,
    );
  }

  /// Hanya pengurus — izinnya dijaga Hasura, bukan sekadar UI.
  static Future<void> ubahStatusLaporan({
    required String id,
    required String status,
    String? catatan,
  }) async {
    if (!live) return;
    await _repo.ubahStatusLaporan(
      id: id,
      status: status,
      catatanPengurus: catatan,
    );
  }

  /// Catat pemasukan kas RT selain iuran (hanya pengurus).
  static Future<void> catatPemasukan({
    required String kategori,
    required int jumlah,
    String? keterangan,
  }) async {
    if (!live) return;
    await _repo.catatKas(
      tipe: 'masuk',
      kategori: kategori,
      jumlah: jumlah,
      dicatatOleh: _uid,
      keterangan: keterangan,
    );
  }

  /// Catat pengeluaran kas — hanya pengurus yang punya izin insert di Hasura.
  /// Saldo tidak diubah langsung; ia turunan riwayat (`v_saldo_kas`).
  static Future<void> catatPengeluaran({
    required String kategori,
    required int jumlah,
    String? keterangan,
  }) async {
    if (!live) return;
    await _repo.catatKas(
      tipe: 'keluar',
      kategori: kategori,
      jumlah: jumlah,
      dicatatOleh: _uid,
      keterangan: keterangan,
    );
  }

  static Future<void> buatPengumuman({
    required String judul,
    required String isi,
    required String kategori,
  }) async {
    if (!live) return;
    await _repo.buatPengumuman(
      judul: judul,
      isi: isi,
      kategori: kategori,
      dibuatOleh: _uid,
    );
  }

  static LaporanRow _laporanRow(Laporan l, String pelapor) => LaporanRow(
    id: l.id,
    judul: l.deskripsi.isEmpty ? l.kategori : l.deskripsi,
    pelapor: pelapor,
    kode: '#L-${_kodePendek(l.id)}',
    status: l.status,
    waktu: waktuRelatif(l.createdAt),
    deskripsi: l.deskripsi,
    lokasi: l.lokasi,
    catatanPengurus: l.catatanPengurus,
  );

  /// Data contoh punya bentuk berbeda antara daftar warga dan daftar pengurus.
  static List<LaporanRow> _laporanDummy(
    List<Object> src, {
    required bool pengurus,
  }) {
    final rows = <LaporanRow>[];
    for (final raw in src) {
      if (pengurus) {
        final r = raw as (String, String, String, String, String);
        rows.add(
          LaporanRow(
            id: r.$3,
            judul: r.$1,
            pelapor: r.$2,
            kode: r.$3,
            status: r.$4.toLowerCase(),
            waktu: r.$5,
          ),
        );
      } else {
        final r = raw as (String, String, String, String);
        rows.add(
          LaporanRow(
            id: r.$2,
            judul: r.$1,
            pelapor: AppDummy.nama,
            kode: r.$2,
            status: r.$3.toLowerCase(),
            waktu: r.$4,
          ),
        );
      }
    }
    return rows;
  }

  static String _namaPelapor(String uid) =>
      uid == _uid ? AppSession.now.nama : 'Warga';

  static Future<Map<String, String>> _petaNama() async {
    try {
      final warga = await _repo.semuaWarga();
      return {for (final w in warga) w.id: w.nama};
    } catch (_) {
      return const {};
    }
  }

  // ───────────────────────────── kas ─────────────────────────────

  static Future<RingkasanKas> ringkasan() async {
    if (!live) {
      final (masuk, keluar, saldo) = AppDummy.ringkasan;
      return RingkasanKas(masuk: masuk, keluar: keluar, saldo: saldo);
    }

    var masuk = 0;
    var keluar = 0;
    for (final r in await _repo.kasSemua()) {
      if (r.isMasuk) {
        masuk += r.jumlah;
      } else {
        keluar += r.jumlah;
      }
    }
    return RingkasanKas(masuk: masuk, keluar: keluar, saldo: masuk - keluar);
  }

  static Future<List<KasRow>> kas() async {
    if (!live) {
      return [
        KasRow(
          id: 'dummy-1',
          kategori: 'iuran',
          keterangan: 'Iuran September 2026 (contoh)',
          jumlah: 1850000,
          masuk: true,
          waktu: '1 bulan lalu',
        ),
        KasRow(
          id: 'dummy-2',
          kategori: 'operasional',
          keterangan: 'Perbaikan lampu jalan (contoh)',
          jumlah: 620000,
          masuk: false,
          waktu: '3 minggu lalu',
        ),
      ];
    }

    return [
      for (final r in await _repo.kasSemua())
        KasRow(
          id: r.id,
          kategori: r.kategori,
          keterangan: r.keterangan ?? r.kategori,
          jumlah: r.jumlah,
          masuk: r.isMasuk,
          waktu: waktuRelatif(r.tanggal),
        ),
    ];
  }

  // ───────────────────────────── profil ─────────────────────────────

  static Future<ProfilRow> profil() async {
    if (!live) {
      return const ProfilRow(
        uid: 'dummy',
        nama: AppDummy.nama,
        nomorRumah: AppDummy.rumah,
        role: 'warga',
      );
    }

    final p = await _repo.profilSaya(_uid);
    final s = AppSession.now;
    return ProfilRow(
      uid: _uid,
      nama: p?.nama ?? s.nama,
      nomorRumah: p?.nomorRumah ?? s.nomorRumah,
      role: p?.role ?? s.role,
      nomorKk: p?.nomorKk,
      kontak: p?.kontak,
      kontakDarurat: p?.kontakDarurat,
    );
  }

  /// Simpan perubahan profil warga.
  ///
  /// `role` dan `verified` tidak ikut dikirim: keduanya bukan hak warga dan
  /// izin Hasura menolaknya — nilai lama dipakai ulang supaya baris tidak
  /// kehilangan peran. Di mode data contoh tidak ada yang disimpan (tidak ada
  /// jaringan); layar memberi tahu pemakainya.
  static Future<void> simpanProfil({
    required String nama,
    required String nomorRumah,
    String? nomorKk,
    String? kontak,
    String? kontakDarurat,
  }) async {
    if (!live) return;

    final lama = await _repo.profilSaya(_uid);
    await _repo.simpanProfil(
      UserProfile(
        id: _uid,
        nama: nama,
        role: lama?.role ?? AppSession.now.role,
        nomorRumah: nomorRumah,
        nomorKk: _kosongJadiNull(nomorKk),
        kontak: _kosongJadiNull(kontak),
        kontakDarurat: _kosongJadiNull(kontakDarurat),
        verified: lama?.verified ?? true,
      ),
    );

    // Sesi ikut diperbarui supaya sapaan di header berubah tanpa login ulang.
    AppSession.state.value = SessionState(
      uid: _uid,
      nama: nama,
      nomorRumah: nomorRumah,
      role: AppSession.now.role,
    );
  }

  static String? _kosongJadiNull(String? nilai) {
    final t = (nilai ?? '').trim();
    return t.isEmpty ? null : t;
  }

  // ──────────────────────────── storage ────────────────────────────

  /// Unggah foto bukti ke Nhost Storage, balikkan id berkasnya.
  /// Di mode data contoh, unggahan dilewati (tidak ada jaringan).
  static Future<String?> unggahBukti({
    required Uint8List bytes,
    required String namaFile,
  }) async {
    if (!live) return null;
    return _repo.unggahBukti(bytes: bytes, namaFile: namaFile);
  }

  // ──────────────────────────── utilitas ────────────────────────────

  static String _ringkas(String isi, {int maks = 70}) {
    final satuBaris = isi.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (satuBaris.length <= maks) return satuBaris;
    return '${satuBaris.substring(0, maks).trimRight()}…';
  }

  static String _kodePendek(String id) =>
      id.replaceAll('-', '').substring(0, 3).toUpperCase();

  // ───────────────────── onboarding: rumah & aktivasi ─────────────────────

  /// Ajukan aktivasi memakai kode undangan rumah.
  ///
  /// Penilaian (kode ada? kedaluwarsa? NIK 16 angka? NIK sudah dipakai akun
  /// lain?) dilakukan trigger `public.proses_klaim()` di PostgreSQL, jadi
  /// jawaban gagal pun datang sebagai **data** (`status` + `pesan`), bukan
  /// lemparan galat — aplikasi tinggal menampilkan pesannya.
  static Future<HasilAktivasi> aktivasi({
    required String kode,
    required String nama,
    required String nik,
  }) async {
    if (!live) {
      return const HasilAktivasi(
        status: 'aktif',
        pesan: 'Mode data contoh — aktivasi dianggap berhasil.',
      );
    }
    return _repo.ajukanAktivasi(kode: kode, nama: nama, nik: nik);
  }

  /// Rumah (KK) milik warga yang sedang masuk.
  /// `null` bila akunnya belum aktif atau belum tertaut ke rumah mana pun.
  static Future<KeluargaRow?> rumahSaya() async {
    if (!live || !AppSession.now.isAktif) return null;
    return _repo.keluargaSaya(_uid);
  }

  /// Daftar rumah untuk layar **Data Rumah** (pengurus).
  static Future<List<RumahRow>> daftarRumah() async {
    if (!live) {
      return [
        for (final (kode, nama, rumah, _) in AppDummy.kekk)
          RumahRow(
            id: 'dummy-$kode',
            nomorRumah: '$rumah',
            namaKepala: nama,
            kode: kode,
            jumlahAnggota: 2,
            jumlahAktif: 1,
          ),
      ];
    }
    return _repo.rumahSemua();
  }

  /// Daftarkan satu rumah baru; kode undangannya terbit otomatis di database.
  static Future<void> tambahRumah({
    required String nomorRumah,
    required String namaKepala,
    String? nomorKk,
  }) async {
    if (!live) return;
    await _repo.tambahRumah(
      nomorRumah: nomorRumah,
      namaKepala: namaKepala,
      nomorKk: _kosongJadiNull(nomorKk),
    );
  }

  /// Ubah data rumah (nomor rumah, nama kepala, nomor KK) — hanya pengurus.
  static Future<void> ubahRumah({
    required String id,
    required String nomorRumah,
    required String namaKepala,
    String? nomorKk,
  }) async {
    if (!live) return;
    await _repo.ubahRumah(
      id: id,
      nomorRumah: nomorRumah,
      namaKepala: namaKepala,
      nomorKk: _kosongJadiNull(nomorKk),
    );
  }

  /// Terbitkan kode undangan baru untuk satu rumah (kode lama langsung mati).
  static Future<void> kodeBaru(String keluargaId) async {
    if (!live) return;
    await _repo.terbitkanKodeBaru(keluargaId);
  }

  /// Hapus satu rumah (KK) dari daftar — hanya pengurus.
  static Future<void> hapusRumah(String keluargaId) async {
    if (!live) return;
    await _repo.hapusRumah(keluargaId);
  }

  /// Tambah satu orang (NIK) ke sebuah KK saat melengkapi data dari buku RT.
  static Future<void> tambahAnggota({
    required String keluargaId,
    required String nama,
    String? nik,
    String hubungan = 'lain',
  }) async {
    if (!live) return;
    await _repo.tambahAnggota(
      keluargaId: keluargaId,
      nama: nama,
      nik: _kosongJadiNull(nik),
      hubungan: hubungan,
    );
  }

  // ───────────────── fase UAS: jadwal ronda & inventaris ─────────────────

  static const _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// `Sen, 07 Des 2026` — bentuk yang dipakai kartu jadwal.
  static String tanggalPendek(DateTime? d) {
    if (d == null) return '—';
    return '${_hari[d.weekday - 1]}, ${d.day.toString().padLeft(2, '0')} '
        '${_bulan[d.month - 1]} ${d.year}';
  }

  /// Jadwal ronda seluruh RT. Warga melihat semua shift (nama petugas ikut),
  /// penanda hadir hanya bisa diubah pengurus.
  static Future<List<RondaRow>> jadwalRonda() async {
    if (!live) {
      return [
        for (final (tgl, shift, nama, rumah, hadir) in AppDummy.ronda)
          RondaRow(
            id: 'dummy-$tgl-$shift',
            tanggal: tgl,
            shift: shift,
            namaPetugas: nama,
            nomorRumah: rumah,
            statusHadir: hadir,
          ),
      ];
    }
    final rows = await _repo.jadwalRonda();
    return [
      for (final r in rows)
        RondaRow(
          id: r.id,
          tanggal: tanggalPendek(r.tanggal),
          shift: r.shift,
          namaPetugas: r.namaPetugas.isEmpty ? 'Petugas' : r.namaPetugas,
          nomorRumah: r.nomorRumah,
          statusHadir: r.statusHadir,
        ),
    ];
  }

  static Future<void> tandaiHadir({
    required String id,
    required String status,
  }) async {
    if (!live) return;
    await _repo.tandaiHadir(id: id, status: status);
  }

  static Future<List<Map<String, String>>> daftarPetugas() async {
    if (!live) {
      return [
        for (final (kode, nama, rumah, _) in AppDummy.kekk)
          {'id': 'dummy-$kode', 'nama': nama, 'rumah': '$rumah'},
      ];
    }
    return _repo.daftarPetugas();
  }

  static Future<void> ubahJadwalRonda({
    required String id,
    required DateTime tanggal,
    required String shift,
    required String userId,
  }) async {
    if (!live) return;
    await _repo.ubahJadwalRonda(
      id: id,
      tanggal: tanggal,
      shift: shift,
      userId: userId,
    );
  }

  static Future<void> hapusJadwalRonda(String id) async {
    if (!live) return;
    await _repo.hapusJadwalRonda(id);
  }

  static Future<void> tambahJadwalRonda({
    required DateTime tanggal,
    required String shift,
    required String userId,
  }) async {
    if (!live) return;
    await _repo.tambahJadwalRonda(
      tanggal: tanggal,
      shift: shift,
      userId: userId,
    );
  }

  /// Barang inventaris RT + status ketersediaannya.
  static Future<List<BarangRow>> inventaris() async {
    if (!live) {
      return [
        for (final (nama, jumlah, status) in AppDummy.barang)
          BarangRow(
            id: 'dummy-$nama',
            nama: nama,
            jumlah: jumlah,
            status: status,
          ),
      ];
    }
    final rows = await _repo.inventarisSemua();
    return [
      for (final b in rows)
        BarangRow(
          id: b.id,
          nama: b.namaBarang,
          jumlah: b.jumlah,
          status: b.statusKetersediaan,
        ),
    ];
  }

  /// Permintaan pinjam milik akun ini.
  static Future<List<PinjamRow>> peminjamanSaya() async {
    if (!live) return _pinjamDummy(AppDummy.pinjamSaya);
    final rows = await _repo.peminjamanSaya();
    return [for (final p in rows) _pinjamDari(p)];
  }

  /// Semua permintaan pinjam — layar pengurus.
  static Future<List<PinjamRow>> peminjamanSemua() async {
    if (!live) return _pinjamDummy(AppDummy.pinjamSemua);
    final rows = await _repo.peminjamanSemua();
    return [for (final p in rows) _pinjamDari(p)];
  }

  static PinjamRow _pinjamDari(Peminjaman p) => PinjamRow(
    id: p.id,
    barang: p.namaBarang.isEmpty ? 'Barang RT' : p.namaBarang,
    pemohon: [
      if (p.namaPemohon.isNotEmpty) p.namaPemohon,
      if (p.nomorRumah.isNotEmpty) p.nomorRumah,
    ].join(' · '),
    status: p.status,
    mulai: tanggalPendek(p.tanggalMulai),
    selesai: tanggalPendek(p.tanggalSelesai),
  );

  static List<PinjamRow> _pinjamDummy(
    List<(String, String, String, String)> src,
  ) => [
    for (final (id, barang, pemohon, status) in src)
      PinjamRow(id: id, barang: barang, pemohon: pemohon, status: status),
  ];

  /// Ajukan pinjam barang. Tanggal `selesai` tidak boleh sebelum `mulai` —
  /// dijaga di layar, bukan di sini.
  static Future<void> ajukanPinjam({
    required String inventarisId,
    required DateTime mulai,
    required DateTime selesai,
  }) async {
    if (!live) return;
    await _repo.ajukanPeminjaman(
      uid: _uid,
      inventarisId: inventarisId,
      mulai: mulai,
      selesai: selesai,
    );
  }

  static Future<void> ubahStatusPinjam({
    required String id,
    required String status,
  }) async {
    if (!live) return;
    await _repo.ubahStatusPeminjaman(id: id, status: status);
  }

  /// Nama pengguna yang sedang masuk, untuk sapaan di header.
  static String sapaanNama() => live ? AppSession.now.nama : AppDummy.nama;

  static String nomorRumah() =>
      live ? AppSession.now.nomorRumah : AppDummy.rumah;
}
