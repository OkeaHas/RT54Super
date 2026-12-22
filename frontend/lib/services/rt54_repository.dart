import 'dart:typed_data';

import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:nhost_storage_dart/nhost_storage_dart.dart';

import '../models/data_rows.dart';
import '../models/domain.dart';
import 'nhost_client.dart';

/// Kesalahan yang berasal dari backend Nhost/Hasura.
class RepoException implements Exception {
  RepoException(this.message);
  final String message;
  @override
  String toString() => 'RepoException: $message';
}

/// Satu pintu akses data RT 54 Super — seluruh query/mutasi Hasura ada di sini.
///
/// Dinamai `pt54_*` mengikuti konvensi Hasura: tabel tunggal/plural yang
/// didefinisikan di `nhost/schema.sql`.
class Rt54Repository {
  GraphQLClient get _gql => Nhost.instance.gql;

  Future<Map<String, dynamic>> _run(
    String document, {
    Map<String, dynamic> variables = const {},
  }) async {
    final result = await _gql.query(
      QueryOptions(
        document: gql(document),
        variables: variables,
        // Aplikasi ini selalu ingin data server; cache graphql_flutter hanya
        // menyimpan hasil sementara dan justru melempar CacheMissException
        // saat re-read gagal ("Round trip cache re-read failed").
        fetchPolicy: FetchPolicy.networkOnly,
        cacheRereadPolicy: CacheRereadPolicy.ignoreAll,
      ),
    );
    if (result.hasException) {
      throw RepoException(result.exception.toString());
    }
    return result.data ?? const {};
  }

  Future<Map<String, dynamic>> _mutate(
    String document, {
    Map<String, dynamic> variables = const {},
  }) async {
    final result = await _gql.mutate(
      MutationOptions(
        document: gql(document),
        variables: variables,
        fetchPolicy: FetchPolicy.networkOnly,
        cacheRereadPolicy: CacheRereadPolicy.ignoreAll,
      ),
    );
    if (result.hasException) {
      throw RepoException(result.exception.toString());
    }
    return result.data ?? const {};
  }

  // ─────────────────────────── warga ───────────────────────────

  static const _userFields =
      'id nama role nomor_rumah nomor_kk kontak kontak_darurat verified '
      'status_akun created_at';

  Future<UserProfile?> profilSaya(String uid) async {
    final data = await _run(
      'query ProfilSaya(\$id: uuid!) { warga_by_pk(id: \$id) { $_userFields } }',
      variables: {'id': uid},
    );
    final row = data['warga_by_pk'] as Map<String, dynamic>?;
    return row == null ? null : UserProfile.fromJson(row);
  }

  Future<List<UserProfile>> semuaWarga() async {
    final data = await _run(
      'query SemuaWarga { warga(order_by: {nomor_rumah: asc}) { $_userFields } }',
    );
    return (data['warga'] as List)
        .map((e) => UserProfile.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Simpan profil warga.
  ///
  /// `role` dan `verified` SENGAJA tidak dikirim: keduanya bukan hak warga.
  /// Izin Hasura pun menolaknya (`warga_insert_input` untuk role `user` tidak
  /// punya kedua kolom itu), jadi mengirimnya hanya bikin mutasi gagal.
  Future<void> simpanProfil(UserProfile profil) async {
    await _mutate(
      'mutation SimpanProfil(\$obj: warga_insert_input!) {'
      ' insert_warga_one(object: \$obj, on_conflict: {constraint: warga_pkey,'
      ' update_columns: [nama, nomor_rumah, nomor_kk, kontak, kontak_darurat]})'
      ' { id } }',
      variables: {
        'obj': {
          'id': profil.id,
          'nama': profil.nama,
          'nomor_rumah': profil.nomorRumah,
          'nomor_kk': profil.nomorKk,
          'kontak': profil.kontak,
          'kontak_darurat': profil.kontakDarurat,
        },
      },
    );
  }

  // ─────────────────────────── iuran ───────────────────────────

  static const _iuranFields =
      'id user_id bulan tahun status tanggal_bayar jumlah dicatat_oleh';

  Future<List<Iuran>> iuranSaya(String uid) async {
    final data = await _run(
      'query IuranSaya(\$uid: uuid!) {'
      ' iuran(where: {user_id: {_eq: \$uid}},'
      ' order_by: [{tahun: desc}, {bulan: desc}]) { $_iuranFields } }',
      variables: {'uid': uid},
    );
    return _mapIuran(data);
  }

  Future<List<Iuran>> iuranBulan({
    required int tahun,
    required int bulan,
  }) async {
    final data = await _run(
      'query IuranBulan(\$tahun: Int!, \$bulan: Int!) {'
      ' iuran(where: {tahun: {_eq: \$tahun}, bulan: {_eq: \$bulan}})'
      ' { $_iuranFields } }',
      variables: {'tahun': tahun, 'bulan': bulan},
    );
    return _mapIuran(data);
  }

  List<Iuran> _mapIuran(Map<String, dynamic> data) => (data['iuran'] as List)
      .map((e) => Iuran.fromJson(e as Map<String, dynamic>))
      .toList();

  /// Catat pembayaran — upsert lewat constraint unik (user_id, bulan, tahun).
  Future<void> tandaiLunas({
    required String userId,
    required int bulan,
    required int tahun,
    required String dicatatOleh,
    int jumlah = 50000,
  }) async {
    await _mutate(
      'mutation TandaiLunas(\$obj: iuran_insert_input!) {'
      ' insert_iuran_one(object: \$obj, on_conflict: {'
      ' constraint: iuran_user_bulan_tahun_key,'
      ' update_columns: [status, tanggal_bayar, dicatat_oleh, jumlah]})'
      ' { id status } }',
      variables: {
        'obj': {
          'user_id': userId,
          'bulan': bulan,
          'tahun': tahun,
          'status': 'lunas',
          'jumlah': jumlah,
          'dicatat_oleh': dicatatOleh,
          'tanggal_bayar': DateTime.now().toUtc().toIso8601String(),
        },
      },
    );
  }

  // ──────────────────────── kas_transaksi ──────────────────────

  static const _kasFields =
      'id tipe kategori jumlah keterangan bukti_foto tanggal dicatat_oleh';

  Future<List<KasTransaksi>> kasSemua() async {
    final data = await _run(
      'query KasSemua { kas_transaksi(order_by: {tanggal: desc}) { $_kasFields } }',
    );
    return (data['kas_transaksi'] as List)
        .map((e) => KasTransaksi.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Saldo = Σ masuk − Σ keluar. Tidak pernah diinput manual (PRD §6.2).
  Future<int> saldo() async {
    final data = await _run('query Saldo { kas_transaksi { tipe jumlah } }');
    var saldo = 0;
    for (final row in (data['kas_transaksi'] as List)) {
      final t = KasTransaksi.fromJson(row as Map<String, dynamic>);
      saldo += t.isMasuk ? t.jumlah : -t.jumlah;
    }
    return saldo;
  }

  Future<void> catatKas({
    required String tipe,
    required String kategori,
    required int jumlah,
    required String dicatatOleh,
    String? keterangan,
    String? buktiFoto,
  }) async {
    await _mutate(
      'mutation CatatKas(\$obj: kas_transaksi_insert_input!) {'
      ' insert_kas_transaksi_one(object: \$obj) { id } }',
      variables: {
        'obj': {
          'tipe': tipe,
          'kategori': kategori,
          'jumlah': jumlah,
          'keterangan': keterangan,
          'bukti_foto': buktiFoto,
          'dicatat_oleh': dicatatOleh,
        },
      },
    );
  }

  // ───────────────────── laporan_lingkungan ────────────────────

  static const _laporanFields =
      'id user_id kategori deskripsi foto lokasi status catatan_pengurus'
      ' created_at updated_at';

  Future<List<Laporan>> laporanSemua() async {
    final data = await _run(
      'query LaporanSemua { laporan_lingkungan(order_by: {created_at: desc})'
      ' { $_laporanFields } }',
    );
    return (data['laporan_lingkungan'] as List)
        .map((e) => Laporan.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Laporan>> laporanSaya(String uid) async {
    final data = await _run(
      'query LaporanSaya(\$uid: uuid!) { laporan_lingkungan('
      'where: {user_id: {_eq: \$uid}}, order_by: {created_at: desc})'
      ' { $_laporanFields } }',
      variables: {'uid': uid},
    );
    return (data['laporan_lingkungan'] as List)
        .map((e) => Laporan.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> tambahLaporan({
    required String userId,
    required String kategori,
    required String deskripsi,
    String? foto,
    String? lokasi,
  }) async {
    await _mutate(
      'mutation TambahLaporan(\$obj: laporan_lingkungan_insert_input!) {'
      ' insert_laporan_lingkungan_one(object: \$obj) { id } }',
      variables: {
        'obj': {
          'user_id': userId,
          'kategori': kategori,
          'deskripsi': deskripsi,
          'foto': foto,
          'lokasi': lokasi,
          'status': 'dilaporkan',
        },
      },
    );
  }

  /// Hanya pengurus (dijaga izin Hasura, bukan sekadar UI).
  /// `updated_at` diisi trigger Postgres, tidak dikirim dari klien.
  Future<void> ubahStatusLaporan({
    required String id,
    required String status,
    String? catatanPengurus,
  }) async {
    await _mutate(
      'mutation UbahStatus(\$id: uuid!, \$status: String!, \$catatan: String) {'
      ' update_laporan_lingkungan_by_pk(pk_columns: {id: \$id},'
      ' _set: {status: \$status, catatan_pengurus: \$catatan}) { id status } }',
      variables: {'id': id, 'status': status, 'catatan': catatanPengurus},
    );
  }

  // ───────────────────────── pengumuman ────────────────────────

  static const _pengumumanFields =
      'id judul isi kategori dibuat_oleh created_at';

  Future<List<Pengumuman>> pengumumanSemua({int? batas}) async {
    final limit = batas == null ? '' : ', limit: $batas';
    final data = await _run(
      'query PengumumanSemua { pengumuman(order_by: {created_at: desc}$limit)'
      ' { $_pengumumanFields } }',
    );
    return (data['pengumuman'] as List)
        .map((e) => Pengumuman.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> buatPengumuman({
    required String judul,
    required String isi,
    required String kategori,
    required String dibuatOleh,
  }) async {
    await _mutate(
      'mutation BuatPengumuman(\$obj: pengumuman_insert_input!) {'
      ' insert_pengumuman_one(object: \$obj) { id } }',
      variables: {
        'obj': {
          'judul': judul,
          'isi': isi,
          'kategori': kategori,
          'dibuat_oleh': dibuatOleh,
        },
      },
    );
  }

  // ────────────────────── onboarding: rumah & aktivasi ──────────────────────

  static const _anggotaFields = 'id nama nik hubungan akun_user_id';

  /// Ajukan aktivasi satu akun: menulis satu baris ke `public.klaim`.
  ///
  /// Yang menilai kode & NIK adalah trigger `public.proses_klaim()` di
  /// PostgreSQL — jadi jawabannya SELALU berupa baris, tidak pernah galat
  /// mentah. Layar membaca `status` + `pesan` dari balasan ini.
  ///
  /// `user_id` sengaja tidak dikirim: Hasura mengisinya dari JWT
  /// (lihat `SET_IZIN` di `nhost/apply-metadata.py`).
  Future<HasilAktivasi> ajukanAktivasi({
    required String kode,
    required String nama,
    required String nik,
  }) async {
    final data = await _mutate(
      'mutation AjukanAktivasi(\$obj: klaim_insert_input!) {'
      ' insert_klaim_one(object: \$obj) { id status pesan } }',
      variables: {
        'obj': {'kode': kode, 'nama': nama, 'nik': nik},
      },
    );
    return HasilAktivasi.fromJson(
      data['insert_klaim_one'] as Map<String, dynamic>? ?? const {},
    );
  }

  /// Percobaan aktivasi terakhir milik pengguna ini.
  /// Izin Hasura sudah membatasinya ke baris sendiri, jadi tidak perlu filter.
  Future<HasilAktivasi?> aktivasiTerakhir() async {
    final data = await _run(
      'query AktivasiTerakhir { klaim(order_by: {created_at: desc}, limit: 1)'
      ' { status pesan } }',
    );
    final rows = data['klaim'] as List;
    if (rows.isEmpty) return null;
    return HasilAktivasi.fromJson(rows.first as Map<String, dynamic>);
  }

  /// Rumah (KK) milik satu warga — kartu "Rumah saya" di layar profil.
  ///
  /// Izin `user` hanya membuka `keluarga`/`anggota` untuk akun yang sudah
  /// `aktif`, jadi sebelum aktivasi jawabannya `null` (bukan galat).
  Future<KeluargaRow?> keluargaSaya(String uid) async {
    final data = await _run(
      'query KeluargaSaya(\$id: uuid!) { warga_by_pk(id: \$id) {'
      ' keluarga { id nomor_rumah nomor_kk nama_kepala kode_undangan'
      ' kode_kedaluwarsa'
      '  anggota(order_by: {created_at: asc}) { $_anggotaFields } } } }',
      variables: {'id': uid},
    );
    final row = data['warga_by_pk'] as Map<String, dynamic>?;
    final k = row?['keluarga'] as Map<String, dynamic>?;
    if (k == null) return null;
    return _keluargaDari(k);
  }

  /// Semua rumah — layar **Data Rumah** milik pengurus.
  Future<List<RumahRow>> rumahSemua() async {
    final data = await _run(
      'query RumahSemua { keluarga(order_by: {nomor_rumah: asc}) {'
      ' id nomor_rumah nomor_kk nama_kepala kode_undangan kode_kedaluwarsa'
      ' anggota { id }'
      ' warga { id status_akun } } }',
    );
    return [
      for (final k in (data['keluarga'] as List))
        _rumahDari(k as Map<String, dynamic>),
    ];
  }

  /// Daftarkan satu rumah baru. Kode undangan diterbitkan trigger Postgres
  /// (`public.isi_kode_undangan()`), jadi tidak dikirim dari sini.
  Future<void> tambahRumah({
    required String nomorRumah,
    required String namaKepala,
    String? nomorKk,
  }) async {
    await _mutate(
      'mutation TambahRumah(\$obj: keluarga_insert_input!) {'
      ' insert_keluarga_one(object: \$obj) { id kode_undangan } }',
      variables: {
        'obj': {
          'nomor_rumah': nomorRumah,
          'nama_kepala': namaKepala,
          'nomor_kk': nomorKk,
        },
      },
    );
  }

  /// Ubah data rumah (nomor rumah, nama kepala, nomor KK) — hanya pengurus.
  Future<void> ubahRumah({
    required String id,
    required String nomorRumah,
    required String namaKepala,
    String? nomorKk,
  }) async {
    await _mutate(
      'mutation UbahRumah(\$id: uuid!, \$set: keluarga_set_input!) {'
      ' update_keluarga_by_pk(pk_columns: {id: \$id}, _set: \$set) { id } }',
      variables: {
        'id': id,
        'set': {
          'nomor_rumah': nomorRumah,
          'nama_kepala': namaKepala,
          'nomor_kk': nomorKk,
        },
      },
    );
  }

  /// Terbitkan kode undangan baru untuk satu rumah (kode lama langsung mati).
  /// Kolom di-set NULL dan trigger database yang mengisinya.
  Future<void> terbitkanKodeBaru(String keluargaId) async {
    await _mutate(
      'mutation KodeBaru(\$id: uuid!) {'
      ' update_keluarga_by_pk(pk_columns: {id: \$id},'
      ' _set: {kode_undangan: null, kode_kedaluwarsa: null})'
      ' { id kode_undangan kode_kedaluwarsa } }',
      variables: {'id': keluargaId},
    );
  }

  /// Hapus satu rumah (KK) dari daftar — hanya pengurus yang punya izin delete.
  Future<void> hapusRumah(String keluargaId) async {
    await _mutate(
      'mutation HapusRumah(\$id: uuid!) {'
      ' delete_keluarga_by_pk(id: \$id) { id } }',
      variables: {'id': keluargaId},
    );
  }

  /// Tambahkan satu orang (NIK) ke sebuah KK — dipakai pengurus saat
  /// melengkapi data keluarga dari buku RT.
  Future<void> tambahAnggota({
    required String keluargaId,
    required String nama,
    String? nik,
    String hubungan = 'lain',
  }) async {
    await _mutate(
      'mutation TambahAnggota(\$obj: anggota_insert_input!) {'
      ' insert_anggota_one(object: \$obj) { id } }',
      variables: {
        'obj': {
          'keluarga_id': keluargaId,
          'nama': nama,
          'nik': nik,
          'hubungan': hubungan,
        },
      },
    );
  }

  // ─────────────────── fase UAS: ronda & inventaris ───────────────────

  /// Jadwal ronda seluruh RT (view `v_jadwal_ronda` menyertakan nama petugas).
  Future<List<JadwalRonda>> jadwalRonda({int batas = 90}) async {
    final data = await _run(
      'query Ronda(\$n: Int!) { v_jadwal_ronda('
      'order_by: [{tanggal: asc}, {shift: asc}], limit: \$n) {'
      ' id tanggal shift status_hadir user_id nama_petugas nomor_rumah } }',
      variables: {'n': batas},
    );
    return [
      for (final r in (data['v_jadwal_ronda'] as List))
        JadwalRonda.fromJson(r as Map<String, dynamic>),
    ];
  }

  /// Tandai kehadiran satu shift — hanya pengurus yang punya izin update.
  Future<void> tandaiHadir({required String id, required String status}) async {
    await _mutate(
      'mutation Hadir(\$id: uuid!, \$s: String) {'
      ' update_jadwal_ronda_by_pk(pk_columns: {id: \$id},'
      ' _set: {status_hadir: \$s}) { id status_hadir } }',
      variables: {'id': id, 's': status},
    );
  }

  /// Daftar warga untuk pilihan petugas (hanya pengurus yang punya izin select semua).
  Future<List<Map<String, String>>> daftarPetugas() async {
    final data = await _run(
      'query DaftarPetugas { warga(order_by: [{nomor_rumah: asc}, {nama: asc}]) {'
      ' id nama nomor_rumah } }',
    );
    return [
      for (final w in (data['warga'] as List))
        {
          'id': (w['id'] ?? '').toString(),
          'nama': (w['nama'] ?? '').toString(),
          'rumah': (w['nomor_rumah'] ?? '').toString(),
        },
    ];
  }

  /// Ubah jadwal ronda (tanggal, shift, petugas) — hanya pengurus.
  Future<void> ubahJadwalRonda({
    required String id,
    required DateTime tanggal,
    required String shift,
    required String userId,
  }) async {
    await _mutate(
      'mutation UbahRonda(\$id: uuid!, \$set: jadwal_ronda_set_input!) {'
      ' update_jadwal_ronda_by_pk(pk_columns: {id: \$id}, _set: \$set) { id } }',
      variables: {
        'id': id,
        'set': {
          'tanggal': _tgl(tanggal),
          'shift': shift,
          'user_id': userId,
        },
      },
    );
  }

  /// Hapus satu jadwal ronda — hanya pengurus.
  Future<void> hapusJadwalRonda(String id) async {
    await _mutate(
      'mutation HapusRonda(\$id: uuid!) {'
      ' delete_jadwal_ronda_by_pk(id: \$id) { id } }',
      variables: {'id': id},
    );
  }

  /// Tambah satu shift jadwal ronda — hanya pengurus yang punya izin insert.
  Future<void> tambahJadwalRonda({
    required DateTime tanggal,
    required String shift,
    required String userId,
  }) async {
    await _mutate(
      'mutation TambahRonda(\$obj: jadwal_ronda_insert_input!) {'
      ' insert_jadwal_ronda_one(object: \$obj) { id } }',
      variables: {
        'obj': {
          'tanggal': _tgl(tanggal),
          'shift': shift,
          'user_id': userId,
        },
      },
    );
  }

  Future<List<Inventaris>> inventarisSemua() async {
    final data = await _run(
      'query Barang { inventaris(order_by: [{nama_barang: asc}])'
      ' { id nama_barang jumlah status_ketersediaan } }',
    );
    return [
      for (final b in (data['inventaris'] as List))
        Inventaris.fromJson(b as Map<String, dynamic>),
    ];
  }

  /// Permintaan pinjam milik akun ini (izin `user` sudah membatasi barisnya).
  Future<List<Peminjaman>> peminjamanSaya() async {
    final data = await _run(
      'query PinjamSaya { peminjaman(order_by: {tanggal_mulai: desc}) {'
      ' id inventaris_id user_id tanggal_mulai tanggal_selesai status'
      ' barang { nama_barang } } }',
    );
    return [
      for (final p in (data['peminjaman'] as List))
        Peminjaman.fromJson(p as Map<String, dynamic>),
    ];
  }

  /// Semua permintaan pinjam — layar pengurus.
  Future<List<Peminjaman>> peminjamanSemua() async {
    final data = await _run(
      'query PinjamSemua { peminjaman(order_by: {tanggal_mulai: desc}) {'
      ' id inventaris_id user_id tanggal_mulai tanggal_selesai status'
      ' barang { nama_barang } pemohon { nama nomor_rumah } } }',
    );
    return [
      for (final p in (data['peminjaman'] as List))
        Peminjaman.fromJson(p as Map<String, dynamic>),
    ];
  }

  /// Ajukan pinjam. `user_id` sengaja dikirim dari sesi karena izin insert
  /// memaksa `check {user_id: X-Hasura-User-Id}`; `status` **tidak** dikirim
  /// (kolom itu di luar izin) sehingga memakai nilai bawaan `menunggu`.
  Future<void> ajukanPeminjaman({
    required String uid,
    required String inventarisId,
    required DateTime mulai,
    required DateTime selesai,
  }) async {
    await _mutate(
      'mutation AjukanPinjam(\$obj: peminjaman_insert_input!) {'
      ' insert_peminjaman_one(object: \$obj) { id status } }',
      variables: {
        'obj': {
          'inventaris_id': inventarisId,
          'user_id': uid,
          'tanggal_mulai': _tgl(mulai),
          'tanggal_selesai': _tgl(selesai),
        },
      },
    );
  }

  /// Setujui / tolak / tandai selesai — pengurus saja.
  Future<void> ubahStatusPeminjaman({
    required String id,
    required String status,
  }) async {
    await _mutate(
      'mutation StatusPinjam(\$id: uuid!, \$s: String!) {'
      ' update_peminjaman_by_pk(pk_columns: {id: \$id},'
      ' _set: {status: \$s}) { id status } }',
      variables: {'id': id, 's': status},
    );
  }

  static String _tgl(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  RumahRow _rumahDari(Map<String, dynamic> k) {
    final anggota = (k['anggota'] as List?) ?? const [];
    final akun = (k['warga'] as List?) ?? const [];
    return RumahRow(
      id: _teks(k, 'id'),
      nomorRumah: _teks(k, 'nomor_rumah'),
      namaKepala: _teks(k, 'nama_kepala'),
      kode: _teks(k, 'kode_undangan'),
      nomorKk: k['nomor_kk'] as String?,
      kodeKedaluwarsa: DateTime.tryParse('${k['kode_kedaluwarsa']}'),
      jumlahAnggota: anggota.length,
      jumlahAktif: akun
          .where((w) => (w as Map)['status_akun'] == 'aktif')
          .length,
    );
  }

  KeluargaRow _keluargaDari(Map<String, dynamic> k) => KeluargaRow(
    rumah: _rumahDari(k),
    anggota: [
      for (final a in (k['anggota'] as List? ?? const []))
        AnggotaRow(
          id: _teks(a as Map<String, dynamic>, 'id'),
          nama: _teks(a, 'nama'),
          hubungan: _teks(a, 'hubungan', 'lain'),
          nik: a['nik'] as String?,
          punyaAkun: a['akun_user_id'] != null,
        ),
    ],
  );

  /// Ambil teks dari JSON dengan nilai cadangan — Hasura bisa mengembalikan
  /// `null` untuk kolom yang belum diisi.
  String _teks(Map<String, dynamic> json, String key, [String cadangan = '']) {
    final v = json[key];
    return v == null ? cadangan : v.toString();
  }

  // ─────────────────────────── storage ─────────────────────────

  /// Unggah bukti (kas/laporan) → balikannya file id Nhost Storage.
  Future<String?> unggahBukti({
    required Uint8List bytes,
    required String namaFile,
    String bucket = 'default',
  }) async {
    final files = await Nhost.instance.storage.uploadFiles(
      files: [FileData(bytes, filename: namaFile)],
      bucketId: bucket,
    );
    if (files.isEmpty) return null;
    return files.first.id;
  }
}
