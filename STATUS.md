# RT 54 Super — STATUS (kamu di sini)

Terakhir diperbarui: 6 Des 2026. Baca file ini dulu kalau lupa sudah sampai mana.

## Apa ini

Aplikasi super admin RT 54 (Balikpapan) — tugas akhir **Teknologi Aplikasi
Bergerak**, semester 5, Universitas Mulia. Stack: **Flutter** (`frontend/`) +
**Nhost** (PostgreSQL + Hasura + Auth + Storage, folder `nhost/`).

Alamat repo: `D:\Project\GitHub\RT54Super`

## Kondisi git — PENTING

- Commit yang ada: **1** (`Initial commit`).
- `frontend/`, `nhost/`, `sketches/` masih **untracked**; PRD sudah diubah tapi
  belum di-commit. Artinya: seluruh pekerjaan UI + backend saat ini **belum
  tersimpan di git**. Satu `git clean` atau salah timpa = hilang.
- **Langkah 0 sebelum apa pun: commit.**

## Sudah selesai

| Bagian | Bukti |
|---|---|
| Tema & token desain (**IDDS / GovTech**) | `lib/theme/app_tokens.dart`, `app_theme.dart` |
| Wireframe 4 varian | `sketches/` |
| Widget bersama | `lib/widgets/` (6 widget) |
| Layar warga: Home, Iuran, Lapor, Info, Profil | `lib/screens/*.dart` |
| Layar pengurus: Home, Kelola Iuran, Kelola Laporan, Buat Pengumuman, Papan | `lib/screens/pengurus/*.dart` |
| Data contoh 1 file | `lib/data/dummy.dart` |
| Status tunggal 16 nilai | `lib/models/status_kind.dart` |
| Model domain PostgreSQL | `lib/models/domain.dart` |
| Skema database | `nhost/schema.sql` (8 tabel, 2 view, 2 trigger) |
| Data contoh demo | `nhost/seed.sql` |
| Lapisan klien Nhost | `lib/services/` (config, client, auth store, auth service, bootstrap, repository) |
| **Lapisan data live** | `lib/services/data_gateway.dart` (`Rt54Data`) + `app_session.dart` + `lib/models/data_rows.dart` + `lib/widgets/async_block.dart` |
| **Layar masuk/daftar** | `lib/screens/auth/masuk_screen.dart`, gerbang di `lib/app.dart` |
| **Ikon launcher** | `android/app/src/main/res/mipmap-*/` (22 berkas, adaptive + legacy), sumber di `frontend/assets/icon/` |
| Uji terverifikasi | `flutter analyze` bersih; `flutter test` 5/5; APK debug terbangun |
| Firebase dicabut total | tidak ada sisa paket/file/plugin |

## Sedang berjalan

**Backend sudah TERPASANG dan TERVERIFIKASI (6 Des 2026).** Metadata Hasura
dipasang lewat `python nhost/apply-metadata.py` — bukan klik manual:

```
Seluruh operasi diterima Hasura.
  tabel/view ter-track : 29
    - public.warga, iuran, kas_transaksi, laporan_lingkungan, pengumuman,
      jadwal_ronda, inventaris, peminjaman, v_saldo_kas, v_saldo_kas_bulanan
    - auth.users, roles, refresh_tokens, user_roles, user_providers, ...  (14)
    - storage.buckets, storage.files, storage.virus   ← milik Nhost, biarkan
  baris izin terpasang : 46
    pengurus: select=10, insert=7, update=8, delete=7
    user    : select=10, insert=3, update=1
```

`auth.*` juga butuh **relasi** (50 relasi) dan nama root field yang persis sama
dengan yang dipanggil dashboard Nhost — bukan nama bawaan Hasura:

| Yang dipakai dashboard | Bukan |
|---|---|
| `users`, `usersAggregate`, `usersByPk` | `users_aggregate` |
| `insertUsers`, `insertUsersOne` | `insert_users_one` |
| **`authRoles`** (tabel `auth.roles`) | `roles` |

Tiga schema, tiga alasan: `public.*` = data aplikasi; `storage.*` = Storage API
Nhost; `auth.*` = **sengaja** di-track supaya dashboard Nhost → Authentication
→ Users hidup, dengan `custom_column_names` camelCase (`displayName` dst.) yang
dibaca dashboard. Syaratnya satu: tidak boleh ada tabel `public` yang namanya
sama dengan tabel `auth` — karena itu profil warga bernama **`public.warga`**,
bukan `public.users`.

Dashboard Auth → Users **sudah pulih** (2026-12-06): `users`,
`usersAggregate`, `users { roles { id role } }`, dan `authRoles` semuanya
keluar. Kalau suatu saat galat `field 'x' not found` muncul lagi, jangan tebak:
jalankan `python nhost/apply-metadata.py --cek` — ia mencetak kolom nyata tiap
tabel `auth`, tipe + root field terpasang, dan semua relasi.

Semua itu dipasang idempoten: skrip membaca metadata dulu, membuang operasi
yang sudah identik, lalu mengirim per kelompok kecil supaya tidak kena
`504 Gateway Time-out` dari nginx Nhost.

**Jahitan layar ↔ database juga sudah terpasang.** Semua layar membaca lewat
satu pintu `lib/services/data_gateway.dart` (`Rt54Data`):

- `Rt54Data.live` = `kNhostEnabled` **dan** ada sesi login.
- Ada sesi → data dari PostgreSQL/Hasura. Belum ada → data contoh, tanpa jaringan.
- `flutter analyze`: **No issues found**. `flutter test`: **6/6 lolos**.

Sisa pekerjaan: **verifikasi di HP** (`flutter run` oleh user) — bukan kode,
bukan metadata. Kalau layar memunculkan pesan gagal, baca pesannya: ia
diterjemahkan `pesanRamah()` dan menunjuk bab yang tepat di
`nhost/hasura-permissions.md`.

## Perbaikan galat runtime (07 Dec 2026)

Dua galat yang muncul saat uji di HP:

| Gejala | Sebab | Perbaikan |
|---|---|---|
| `CacheMissException(Round trip cache re-read failed ...)` pada `query KeluargaSaya` → layar "Gagal memuat data" | cache `graphql_flutter`, bukan server. Query yang sama dijawab normal untuk `user` dan `pengurus` | `fetchPolicy: networkOnly` + `cacheRereadPolicy: ignoreAll` di `_run`/`_mutate` (`rt54_repository.dart`) — sekali di gerbang, bukan per layar |
| `FlutterError (setState() callback argument returned a Future)` pada `_AsyncBlockState<KeluargaRow?>` | `setState(() => _future = widget.future())` — callback panah mengembalikan Future | ditulis ulang jadi blok `{ _future = widget.future(); }` (`widgets/async_block.dart`) |

Uji regresi `test/async_block_test.dart`: gagal→"Coba lagi"→berhasil, tanpa
exception. Sudah dibuktikan menangkap bug (versi panah → test MERAH, versi blok →
HIJAU), `flutter analyze` bersih.

## Belum dikerjakan

1. **Uji di HP** — `flutter run` (user). Belum pernah dijalankan setelah wiring.
2. **Izin `delete` storage.files** — sengaja tidak diberikan; aplikasi tidak
   pernah menghapus berkas, jadi jangan ditambah tanpa kebutuhan.
3. **`theme_preview_screen.dart`** — 231 baris, 4 tombol mati, tak dirujuk dari
   mana pun. Kandidat dihapus.

Sudah selesai 07 Dec 2026: akun pengurus (`Default Role` + `warga.role`),
jadwal ronda, inventaris & peminjaman, kartu "Rumah saya", form anggota KK,
**dan tombol-tombol mati #1–#5** — rinciannya di bagian **Fase UAS** di bawah.

### Tombol mati: nol (07 Dec 2026)

`grep -rn "onPressed: () {}\|onTap: () {}" lib` sekarang hanya menyisakan
`theme_preview_screen.dart` — layar mati yang tidak dirujuk. Semua tombol di
alur warga dan pengurus sudah punya tujuan.

## Fitur #1–#5: tombol hidup (07 Dec 2026)

| # | Dulu mati | Sekarang |
|---|---|---|
| 1 | 4 tile **Aksi Cepat** di Beranda | `HomeScreen.onPilihTab` → pindah tab; `Ronda`/`Pinjam Barang` buka layar |
| 2 | pengumuman tak bisa dibuka | `screens/pengumuman_screen.dart` (`PengumumanScreen` + `PengumumanDetailScreen`) |
| 3 | "Simpan transaksi" pengeluaran kosong | `Rt54Data.catatPengeluaran` → `insert kas_transaksi` (pengurus) |
| 4 | "Simpan catatan" tindak lanjut kosong | lembar `_SheetTindakLanjut`: pilih status + catatan, satu simpan |
| 5 | lampirkan foto tak ada pemilih berkas | `image_picker` + `unggahBukti` → `foto_id` masuk laporan |

### Aksi Cepat sekarang punya tujuan

| Tile | Tujuan |
|---|---|
| Lapor Masalah | tab Lapor (2) |
| Iuran Saya | tab Iuran (1) |
| Pengumuman | tab Info (3) |
| Kas RT | tab Iuran (1) |
| Jadwal Ronda | `RondaScreen` |
| Pinjam Barang | `InventarisScreen` |

Tile "Kerja Bakti" diganti "Kas RT" karena belum ada modul kerja bakti —
lebih jujur daripada tombol yang tak ke mana-mana.

### Izin Storage (foto laporan)

`storage.files` di project ini **tidak** memakai snake_case di level GraphQL:
API-nya camelCase (`bucketId`, `uploadedByUserId`, `mimeType`, `isUploaded`)
sementara permission Hasura tetap snake_case (`bucket_id`, …). Salah satu sisi
salah nama → `does not exist` / `field not found`.

| Role | insert | select | update |
|---|---|---|---|
| `user` | `set uploaded_by_user_id = X-Hasura-User-Id`, `check bucket_id = 'default'` | hanya baris miliknya | kolom upload saja |
| `pengurus` | sama | semua berkas bucket `default` | kolom upload saja |

Uji: `insertFile` sebagai warga → `uploadedByUserId` terisi otomatis, warga lain
melihat nol baris, pengurus melihat semua. Baris uji sudah dihapus
(`storage.files` = 0).

## Fase UAS: ronda, inventaris, rumah saya, anggota KK (07 Dec 2026)

Empat fitur yang tadinya "tabel ada, layar belum" sekarang hidup dan sudah
diuji lewat API dengan JWT peran asli.

| Fitur | Berkas | Pintu masuk |
|---|---|---|
| Jadwal ronda + tandai hadir | `screens/ronda_screen.dart` | Profil warga & Papan pengurus |
| Inventaris + ajukan pinjam + setujui/tolak | `screens/inventaris_screen.dart` | Profil warga & Papan pengurus |
| Kartu "Rumah saya" + daftar anggota KK | `screens/profil_screen.dart` | tab Profil |
| Form tambah anggota (NIK istri/anak) | `screens/pengurus/data_rumah_screen.dart` (`_tambahAnggota`) | Data Rumah → tombol **+ Anggota** |

### Kenapa ada view `v_jadwal_ronda`

Izin `select` role `user` pada `public.warga` dibatasi ke barisnya sendiri
(`filter {id: {_eq: X-Hasura-User-Id}}`), jadi warga **tidak bisa** membaca nama
petugas ronda lain lewat relasi. Solusinya view `public.v_jadwal_ronda`
(`jadwal_ronda` ⨝ `warga`, kolom `nama_petugas` + `nomor_rumah`) yang di-track
di Hasura dengan izin `select` untuk `user` dan `pengurus`. Tabel aslinya tetap
tertutup. Dibuat lewat `run_sql` + `pg_track_table` + `pg_create_select_permission`.

### Hasil uji izin (admin secret + header peran)

| Uji | Hasil |
|---|---|
| warga ajukan pinjam | `status = menunggu` (kolom `status` tidak dikirim — default DB) |
| warga kirim `user_id` orang lain | ditolak: `check constraint of an insert/update permission has failed` |
| warga lihat `peminjaman` | hanya barisnya sendiri |
| warga coba ubah status | `update_peminjaman_by_pk` tidak ada untuk role `user` |
| pengurus setujui pinjam | `status = disetujui` |
| pengurus lihat pemohon | `WARGA RT54 · A-07` ikut terbaca |
| pengurus tandai hadir | `status_hadir = hadir` |
| warga coba tandai hadir | ditolak (tidak ada izin update) |

Data uji sudah dihapus lagi; `peminjaman` kosong dan `status_hadir` kembali
`null`. `flutter analyze`: **No issues found.**

### Aturan yang dipegang di kode

- `Rt54Data` tetap satu-satunya gerbang data (`live` → Nhost, `!live` → data
  contoh), jadi layar baru tetap bisa dinilai tanpa jaringan.
- `ajukanPeminjaman` **tidak mengirim** `status` — kolom itu di luar izin insert
  role `user`, nilai `menunggu` datang dari default PostgreSQL.
- Tanggal dikirim `yyyy-MM-dd` (`_tgl`) karena kolomnya `date`, bukan timestamp.
- Penanda hadir memakai chip lokal (_HadirChip): teks selalu ada, warna hanya
  pendukung — aturan yang sama dengan `StatusChip`.

## Keputusan yang sudah dikunci (jangan diulang debatnya)

- Tema: **INA Digital Design System (IDDS / GovTech)** — warna & radius dari token
  resmi `design.inadigital.go.id` (`--ina-*`), huruf **Inter** lewat `google_fonts`.
  Struktur layar tetap warisan Variant D; yang diganti hanya lapisan token. Tanda
  khas yang dipakai: baris aksen kuning 2px pada header, AppBar ber-garis rambut
  (tanpa bayangan), chip status pill, target sentuh 48dp.
- Backend: **Nhost**, bukan Firebase. Region `ap-southeast-1` (Singapore).
- Saldo kas = **turunan** dari `kas_transaksi`, bukan angka input.
- Iuran unik per `(user_id, bulan, tahun)` → catat bayar pakai **upsert**.
- Nama constraint kontrak: `iuran_user_bulan_tahun_key`, `warga_pkey`.
- Token sesi di `shared_preferences`; **data finansial tidak pernah** disimpan lokal.
- `flutter run` / `flutter test` dijalankan user; assistant hanya `flutter analyze`.

### Onboarding 3 peran — keputusan 2026-12-07

Rancangan lengkap: **[`ONBOARDING-WARGA.md`](ONBOARDING-WARGA.md)**. Yang mengikat:

- Warga **tidak mendaftar sendiri** — aktivasi sekali pakai **kode undangan per KK**,
  sesudahnya login email + kata sandi.
- **KK = induk, NIK = individu.** Tabel baru `keluarga` + `anggota`; `public.warga`
  tetap akun dan menempel ke satu `anggota` (1 akun = 1 NIK). Anak <13 tahun tanpa akun.
- **Iuran pindah kunci ke `keluarga_id`** (+ `dibayar_oleh`); `user_id` tetap sebagai
  pencatat. Tidak ada lagi tagihan dobel antar anggota satu rumah.
- Aktivasi: warga daftar mandiri → akun `belum_aktif` → aktif setelah kode
  undangan + NIK tervalidasi. Jalur validasinya **belum final** (A: Nhost Function
  butuh repo GitHub · C: trigger PostgreSQL, tanpa syarat tambahan) — lihat
  `ONBOARDING-WARGA.md` §7.
- **Migrasi 02 siap**: `nhost/migrasi-02-keluarga.sql` (idempoten) — `keluarga`,
  `anggota`, `warga.anggota_id/keluarga_id/status_akun`, `iuran.keluarga_id` +
  `dibayar_oleh`, backfill 3 akun jadi kepala keluarga + kode undangan.
  **Belum dijalankan** (user yang paste); kunci lama `iuran_user_bulan_tahun_key`
  sengaja belum dilepas sampai frontend diubah.
- DEV tidak butuh layar di aplikasi — kerjanya di Nhost Console.


## Langkah berikutnya (urut)

1. `git add -A && git commit` — amankan kerja (backend sudah utuh, jangan
   sampai hilang).
2. **Cek dashboard** Nhost → Authentication → Users — **sudah pulih**
   (2026-12-06). Daftar user, roles, dan halaman edit tampil lagi.
3. `flutter run` di HP → daftar akun warga pertama → cek beranda, iuran, kas.
4. Naikkan satu akun jadi pengurus — **dua tempat, harus sama**:
   - Nhost dashboard → Authentication → Users → akun itu → Edit →
     Default Role `pengurus`, Allowed Roles tambah `pengurus`.
   - SQL Editor: `update public.warga set role='pengurus' where id='<uid>';`
   Tanpa langkah ini JWT tetap `user` dan layar pengurus ditolak Hasura.
5. Di fitur: bucket Storage, layar ronda & peminjaman, lampiran foto laporan.

Sudah selesai (jangan diulang): migrasi rename `users`→`warga`,
`--track-auth` (16 tabel `auth`, camelCase), dan `apply-metadata.py`
(29 ter-track, 46 izin).

## Onboarding & aktivasi (07 Dec 2026)

Kode ada; **migrasi database belum dijalankan di project** — urutannya:

```
1. nhost/migrasi-02-keluarga.sql      (keluarga + anggota + trigger kode undangan)
2. nhost/migrasi-03-aktivasi.sql      (tabel klaim + trigger validasi kode/NIK)
3. python nhost/apply-metadata.py     (relasi + izin baru; butuh admin secret)
4. Hasura → Data → track keluarga, anggota, klaim
5. Auth → Roles: pastikan `pengurus` terdaftar
6. Auth → AUTH_EMAIL_SIGNIN_EMAIL_VERIFIED_REQUIRED = false
7. uninstall APK lama → flutter run
```

| Bagian | Keadaan |
|---|---|
| `screens/auth/aktivasi_screen.dart` | jadi (kode + nama + NIK → `public.klaim`) |
| `app.dart` gerbang aktivasi | jadi (akun `belum_aktif` → layar Aktivasi; pengurus dikecualikan) |
| `screens/pengurus/data_rumah_screen.dart` | jadi (daftar rumah, salin kode, kode baru, tambah rumah) |
| `apply-metadata.py` | jadi — 153 operasi, 63 izin, 9 relasi baru (klaim/keluarga/anggota) |
| Layar lengkapi anggota (NIK istri/anak) | belum — masih lewat Console |
| Kartu "Rumah saya" di Profil warga | belum — `Rt54Data.rumahSaya()` sudah siap dipakai |

### Jebakan izin yang sudah diperbaiki (07 Dec 2026)

Izin `select` warga jangan pernah dipotong **per kolom**. Layar Profil meminta
`nomor_kk`/`kontak`/`kontak_darurat` milik pemiliknya sendiri, jadi pemotongan
kolom membuat Hasura menolak seluruh query untuk role warga:

```
field 'nomor_kk' not found in type: 'warga'
```

Gejalanya menipu: **pengurus aman, warga gagal** (pengurus punya izin penuh).
Yang benar: kolom `*`, rahasianya dijaga lewat **filter baris**
`{id: {_eq: X-Hasura-User-Id}}`.

### Audit runtime izin role warga (07 Dec 2026, lewat REST GraphQL + JWT warga asli)

Token role `user` didapat dari `POST /v1/signin/email-password`, lalu tiap query
aplikasi dijalankan apa adanya. Hasil:

| Query aplikasi | Hasil |
|---|---|
| `warga_by_pk` (Profil) | OK |
| `iuran` (IuranSaya) | OK |
| `laporan_lingkungan` (LaporanSaya) | OK |
| `pengumuman` | OK — 3 baris |
| `kas_transaksi` (KasSemua/Saldo) | OK — 28 baris |
| `warga_by_pk { keluarga { anggota } }` (KeluargaSaya) | OK |
| `klaim` (layar Aktivasi) | OK — `insert` kode palsu = `gagal`, kode asli = `aktif` (07 Dec 2026) |
| `warga` (roster) | OK — 1 baris → izin select = **filter baris** (bukan kolom, bukan `*` tanpa filter) |

Kesimpulan: satu-satunya yang tersisa sebelum warga bisa dipakai = **tabel
`klaim` belum ada** → jalankan `nhost/migrasi-03-aktivasi.sql`, lalu track
`klaim`, lalu `apply-metadata.py` ulang.

Catatan: `emailVerificationRequired = false` sudah diset 07 Dec 2026 —
sebelumnya `POST /v1/signin/email-password` menjawab `401 unverified-user`,
artinya **warga baru tidak bisa masuk sama sekali** meski kode undangannya benar.

Catatan analisis terakhir: `flutter analyze` → **No issues found!**

## Aktivasi warga HIDUP — dan tiga jebakan yang diperbaiki (07 Dec 2026)

Semua langkah dijalankan langsung ke project `wyjrvxvmldgiijzsfvdb` lewat
API (`/v2/query` run_sql + `/v1/metadata`), bukan lewat Console, lalu diuji
ulang dengan JWT warga asli. Tiga akar masalah yang ketemu:

1. **`apply-metadata.py` tidak mengirim kunci `check`** pada izin insert/update.
   Hasura project ini menolaknya: `Error when parsing command
   create_insert_permission`. Karena skrip mengirim satu `bulk`, satu perintah
   rusak membuat perintah lain di batch itu ikut dilaporkan gagal — dan izin
   role `user` untuk `klaim`, `anggota`, `iuran` **tidak pernah terpasang**
   walaupun skripnya tampak "sukses". Perbaikan: `check` selalu dikirim
   (`{}` bila izinnya tidak dibatasi baris). Setelah dijalankan ulang:
   **63 izin terpasang, 0 gagal** (user: select 13, insert 4, update 2).

2. **Backfill di `migrasi-02-keluarga.sql` menyapu SEMUA baris `public.warga`**
   — bukan hanya tiga akun lama. Setiap kali migrasi 02 dijalankan ulang,
   akun warga baru langsung diset `status_akun='aktif'` + diberi keluarga dan
   anggota palsu, sehingga alur aktivasi (migrasi 03) tidak pernah tercapai.
   Perbaikan: backfill hanya menyentuh akun yang sudah punya `nomor_rumah`
   atau `nomor_kk`. Data yang terlanjur dibuat sudah dibersihkan.

3. **Trigger kode undangan belum terpasang.** Fungsi `isi_kode_undangan`
   tidak ada di database, sehingga `keluarga.kode_undangan` tetap `NULL` dan
   warga tidak punya kode untuk dimasukkan. Setelah
   `migrasi-02-keluarga.sql` dijalankan, `trg_keluarga_kode_ins` +
   `trg_keluarga_kode_upd` aktif dan kode terbit otomatis (90 hari).

Hasil uji akhir (JWT warga asli, akun uji + rumah uji `UJI-01`):

| Uji | Hasil |
|---|---|
| kode acak `ZZZZ-ZZZZ` | `status=gagal` + pesan "Kode undangan tidak dikenali…" |
| kode asli `R679-6UU3` | `status=aktif` + pesan "Akun aktif. Kamu terhubung ke rumah UJI-01." |
| `warga_by_pk` sesudahnya | `status_akun=aktif`, `nomor_rumah=UJI-01`, `keluarga{anggota}` terisi |
| riwayat `klaim` di server | dua baris tersimpan (gagal + aktif) |

Catatan diagnosa yang mudah menipu: `tgrelid::regclass::text` mengembalikan
`klaim` (tanpa skema, mengikuti `search_path`) — jadi jangan membandingkannya
dengan `'public.klaim'`. Pakai `tgrelid = 'public.klaim'::regclass`.
Kalau salah, trigger yang ADA akan terlihat seperti tidak ada (sempat
menyebabkan diagnosa palsu "trigger hilang").

### Keadaan data setelah bersih-bersih (07 Dec 2026)

Rumah uji `UJI-01`, seluruh baris `klaim`, dan tiga akun uji
(`uji.rga.*`, `uji2.*`, `Uji Warga`) sudah dihapus. Tinggal tiga akun resmi —
dua pengurus (DEV untuk cek dua sisi dashboard, KELAPA RT54 untuk dashboard
admin) dan satu warga (WARGA RT54, rumah A-07) sebagai jalan masuk sisi warga:

| Akun | Peran app | auth `default_role` | Rumah | Kode KK |
|---|---|---|---|---|
| `dev@rt54.id` | pengurus | pengurus | R-00 | `4XVK-6XAJ` |
| `kelapa@rt54.id` | pengurus | pengurus | R-01 | `HWDC-8F88` |
| `warga@rt54.id` | warga | user | A-07 | `U3PG-3XVM` |

Seluruh akun `aktif` + `email_verified = true`. Kode undangan itu NYATA: kalau
seorang warga mendaftar sendiri dari HP, ia tinggal memasukkan kode rumahnya.

⚠️ **Ganti dua kredensial sesi 07 Dec 2026:** nilai `HASURA_GRAPHQL_ADMIN_SECRET`
yang dipakai saat sesi ini hanya 5 karakter dan sempat tercetak di log terminal;
sandi Console Nhost yang diserahkan lewat chat juga ikut terekam — keduanya
harus diganti di Nhost (Settings → Secrets / akun Console). Skrip tetap jalan
karena membacanya dari `.secrets`.

## Peta berkas penting

```
frontend/lib/services/nhost_config.dart   ← satu flag: dummy atau live (+ subdomain)
frontend/lib/services/data_gateway.dart   ← SATU PINTU data untuk semua layar
frontend/lib/services/app_session.dart    ← sesi berjalan (uid, nama, peran)
frontend/lib/services/nhost_client.dart   ← singleton Nhost + GraphQL
frontend/lib/services/rt54_repository.dart ← semua query/mutasi
frontend/lib/services/auth_service.dart   ← masuk() / daftar()
frontend/lib/widgets/async_block.dart     ← memuat / gagal / berhasil
frontend/lib/models/domain.dart           ← model ↔ baris PostgreSQL
frontend/lib/models/data_rows.dart        ← baris siap-tampil
frontend/lib/data/dummy.dart              ← data contoh (dipakai bila belum login)
nhost/README.md                           ← panduan nyalakan backend
nhost/hasura-permissions.md               ← checklist izin Hasura
nhost/schema.sql                          ← skema database
nhost/seed.sql                            ← data contoh demo
```
