# Onboarding & Peran — RT 54 Super

Dokumen keputusan. Ditulis sebelum warga masuk, supaya skema database tidak
diganti dua kali. Status: **KEPUTUSAN TERKUNCI** — empat pilihan di §11 sudah ditetapkan pemilik
produk; sisanya usulan yang menunggu diperiksa saat dijalankan.

---

## 1. Tiga "dashboard" itu satu aplikasi

Bukan tiga aplikasi, bukan tiga build APK. Satu APK, satu database, satu
backend — yang berbeda hanya **permukaan** yang terbuka untuk tiap peran.
Peran datang dari JWT (`Hasura role`), bukan dari pilihan di dalam aplikasi.

| Peran | Auth role | Yang dilihat | Akunnya dibuat oleh |
|---|---|---|---|
| **DEV** | `pengurus` (untuk uji) | Tampilan pengurus + **Nhost Console** (SQL, Auth, Storage, metadata) | dev sendiri |
| **KETUA RT / PENGURUS** | `pengurus` | 4 tab kerja: kelola iuran, kelola laporan, buat pengumuman, kas + data KK | DEV (manual di dashboard) |
| **WARGA** | `user` | 5 tab: beranda, iuran, lapor, info, profil | Kode undangan dari pengurus |

Konsekuensi penting: **DEV tidak perlu layar di aplikasi.** Pekerjaan dev harian
(tambah pengurus, lihat error, ubah data) sudah punya UI di Nhost Console. Bikin
"dashboard dev" di dalam APK = kerja tambahan tanpa nilai — kecuali nanti dev
ingin alat bantu sendiri, dan itu terpisah.

Yang **berbeda antar peran** sebaiknya hanya: daftar menu, hak tulis, dan warna
header. Jangan cabangkan kode layar — izin Hasura yang menegakkan batas, UI
hanya menyembunyikan.

---

## 2. Jawaban singkat: warga **login**, bukan daftar bebas

**Tidak ada pendaftaran terbuka.** Alasannya bukan kemalasan, tiga hal nyata:

1. **Data RT bersifat privat.** Kas, iuran, laporan, nomor rumah + kontak +
   nomor KK setiap keluarga. Pendaftaran bebas = siapa pun yang tahu URL bisa
   bikin akun, dan begitu ada satu izin `select` yang bocor, seluruh daftar
   warga terbuka.
2. **Kamu sudah punya datanya.** Ketua RT memang sudah pegang daftar KK. Jadi
   mendaftar-ulang dari nol itu kerja yang tidak perlu — cukup **aktivasi**.
3. **Kesalahan identitas merusak iuran.** Kalau warga mendaftar sendiri lalu
   menulis "rumah A-07" padahal itu rumah orang, tagihan iuran menempel ke
   orang yang salah. Aktivasi dari data pengurus menutup celah itu.

Jadi alurnya: **aktivasi sekali (pakai kode undangan) → login selamanya.**

---

## 3. Model data: KK itu induk, NIK itu anak

Ini inti pertanyaanmu dan sudah benar secara administratif: **KK = keluarga
(satu nomor KK, satu rumah), NIK = orang.** Maka anak dan istri secara data
memang "milik" sebuah KK.

Tabel hari ini (`public.warga`) adalah **akun aplikasi** — punya `role`,
`nomor_rumah`, `nomor_kk` sebagai teks bebas. Itu cukup untuk demo, tapi tidak
cukup untuk tiga hal: (a) satu KK banyak orang, (b) peran anggota dalam keluarga,
(c) validasi NIK. Usulan tambah **dua tabel**, `warga` tetap sebagai akun:

```
keluarga (KK / rumah)
  id uuid pk
  nomor_kk text unique            -- induk
  nomor_rumah text unique
  nama_kepala text
  kode_undangan text unique       -- dibagikan ke keluarga ini
  kode_kedaluwarsa timestamptz
  created_at

anggota (orang / NIK)
  id uuid pk
  keluarga_id uuid -> keluarga.id
  nik text unique                 -- 16 digit, unik nasional
  nama text
  hubungan text                   -- kepala | istri | anak | lain
  tanggal_lahir date
  akun_user_id uuid null -> warga.id   -- terisi saat orang ini aktivasi
  created_at
```

`public.warga` (akun) ditambah: `anggota_id uuid null -> anggota.id`,
`keluarga_id uuid null -> keluarga.id`, `status_akun text` (`belum_aktif` |
`aktif` | `diblokir`).

**Satu akun = satu NIK.** Satu KK boleh punya banyak akun; kepala keluarga tidak
"meminjamkan" akunnya ke anak. NIK unik itu yang mencegah: satu orang dua akun,
atau orang luar memakai NIK orang lain.

---

## 4. Alur warga (5 langkah, tanpa perlu baca panduan)

1. **Pengurus menyiapkan KK.** Layar/tabel `keluarga` diisi dari daftar yang
   sudah ada (input manual atau tempel dari Excel). Sistem membuat kode undangan
   untuk **tiap KK**.
2. **Kode dibagikan.** Lewat grup WhatsApp RT atau kertas yang ditempel di
   pos ronda. Bunyinya seperti ini: *"Kode aktivasi RT 54 untuk rumah A-07:
   `K7M2-9QX4`. Buka aplikasi, pilih Aktivasi akun."*
3. **Warga aktivasi.** Buka aplikasi → **Aktivasi akun** → masukkan kode →
   pilih nama dirinya dari daftar anggota KK itu (atau tulis NIK) → isi email +
   kata sandi.
4. **Sistem memverifikasi di server** (bukan di HP): kode ada dan belum
   kedaluwarsa → NIK ada di KK itu → NIK belum pernah diklaim → akun dibuat dan
   langsung tersambung ke KK-nya.
5. **Selesai.** Berikutnya cukup **login**: email + kata sandi. Tidak ada lagi
   istilah kode undangan di layar.

### Siapa mengerjakan apa

| Pekerjaan | Kapan | Siapa |
|---|---|---|
| Isi daftar rumah/KK dari buku (30–40 baris) | sekali, di awal | pengurus |
| Bagikan kode ke tiap rumah (grup WA / kertas di pos ronda) | sekali, di awal | pengurus |
| Aktivasi akun + isi NIK sendiri | saat warga mau pakai | **warga** |
| Verifikasi NIK (opsional, sekaligus di layar daftar) | menyusul | pengurus |
| Rumah baru / pindahan: tambah 1 baris KK → kode baru terbit | jarang | pengurus |

Prinsipnya: **pemilik data yang mengisi datanya sendiri.** NIK diketik warga
saat aktivasi (dia paling tahu NIK-nya), bukan diketik ulang pengurus dari buku.
Pengurus hanya perlu **daftar rumah + nama kepala keluarga** — segitu saja sudah
cukup untuk menerbitkan kode undangan otomatis. Yang diinput pengurus = yang
hanya dia tahu (rumah ini milik siapa); yang diinput warga = yang hanya dia tahu
(NIK sendiri, email, kata sandi).

Perbandingan dengan "pengurus menyetujui tiap akun" (jalur B): pengurus harus
**memasukkan daftar KK dan** menekan setujui untuk tiap warga yang mendaftar —
kerja dua kali, hasil sama. Jenis pekerjaan ganda inilah yang membuat aplikasi RT
ditinggalkan; pengurus merasa aplikasinya menambah kerja, bukan mengurangi.

Aturan kode undangan:

- satu kode per KK, **sekali pakai per NIK** (bukan sekali pakai total — satu KK
  punya beberapa orang);
- kedaluwarsa (mis. 30 hari), bisa di-generate ulang oleh pengurus kalau bocor;
- salah kode 5× dari satu perangkat → tunda sebentar (menghentikan tebak-tebak).

---

## 5. Iuran: per KK atau per orang? ✓ **DISETUJUI: per KK**

Praktik RT umumnya iuran **per rumah/KK**, bukan per kepala. Tapi aplikasi
sekarang menyimpan iuran per akun (`iuran.user_id`).

| | Per KK (usulan) | Per orang |
|---|---|---|
| Tagihan | satu per rumah, semua anggota lihat angka sama | tiap orang punya tagihan sendiri |
| Kalau anak sudah punya akun | ikut melihat tagihan rumah, tanpa tagihan terpisah | RT menagih anak → tidak realistis |
| Perubahan | `iuran` ganti kunci ke `keluarga_id`, catat `dibayar_oleh` (anggota) | tidak berubah |
| Risiko | migrasi data kecil (7 akun, 30 baris) | data dobel antar anggota keluarga |

Rekomendasiku: **per KK**, dengan kolom tambahan siapa yang membayar. Kalau kamu
pilih per orang, tolong bilang sekarang — ini satu-satunya keputusan yang
mengubah data yang sudah kamu jalankan.

---

## 6. Privasi NIK & nomor KK (ada aturannya)

NIK + nomor KK itu data pribadi yang dilindungi UU PDP. Aturan yang kuusulkan:

- **Pengurus**: boleh lihat lengkap (memang kerjanya).
- **Warga**: hanya data keluarganya sendiri. Yang bukan haknya → kosong, bukan
  pesan galat.
- **Di tampilan**, NIK selalu **dimask**: `3174••••••••1234`. NIK lengkap hanya
  muncul saat memang perlu (mengisi formulir), dan itu pun hanya milik sendiri.
- **Di log/percakapan**: tidak pernah. Termasuk di sini — jangan kirim NIK ke
  chat.

---

## 7. Sisi teknis

Poin jujurnya: **pembuatan akun setelah validasi kode tidak bisa dikerjakan
hanya oleh izin Hasura.** Hasura bisa membatasi per baris dan per kolom, tapi
tidak bisa menjalankan logika "cek kode cocok lalu buat user Auth".

Tiga jalur. **A perlu satu langkah di luar aplikasi; C tidak** (temuan
2026-12-07: Nhost mendeploy Function hanya dari **repo GitHub yang terhubung**,
dan repo RT54Super belum punya remote sama sekali).

**Jalur A — Nhost Function + Hasura Action.**
Fungsi Node `aktivasi(kode, nik, email, password)` → validasi kode & NIK → buat
user lewat Auth admin API → tandai klaim. Aplikasi memanggil Action, bukan tabel.

- Syarat tambahan: repo **GitHub** (bikin privat — isinya skema & riwayat), remote
  ditambahkan, project Nhost dihubungkan ke repo itu, isi `nhost.toml` +
  `functions/`, lalu push.
- Belum siap di mesin ini: `git remote -v` kosong dan Nhost CLI belum terpasang
  (`nhost: command not found`) — keduanya urusanmu, bukan sesuatu yang kupasang sendiri.
- Perkiraan: ~2 jam kerja + 1 langkah dashboard Nhost.

**Jalur C — klaim lewat trigger PostgreSQL (tanpa Function, tanpa GitHub).**
Warga daftar mandiri (email + kata sandi) → akun `belum_aktif`. Di aplikasi ia
memasukkan **kode undangan + NIK**, yang dikirim sebagai satu baris ke tabel
`klaim`; sebuah **trigger `before insert`** (`security definer`) yang memvalidasi
di server: kode ada & belum kedaluwarsa → NIK ada di KK itu → NIK belum diklaim →
barulah `warga.anggota_id/keluarga_id` diisi dan `status_akun` jadi `aktif`.
Izin Hasura yang dibutuhkan cuma "boleh insert ke `klaim`" — logikanya di
database, bukan di HP, dan tidak ada rahasia admin yang ditaruh di aplikasi.

- Nol instalasi, nol repo, hari ini bisa dikerjakan.
- Kekurangan: logika bisnis hidup di plpgsql (lebih sulit di-debug) dan tidak
  bisa memanggil layanan luar (mis. kirim WhatsApp).

**Jalur B — pengurus menyetujui (cadangan paling sederhana).**
Warga daftar mandiri → akun `belum_aktif` → pengurus menautkan ke KK + memilih
NIK dari tab Akun. Nol server, tapi pengurus mengurus satu per satu.

**Rekomendasiku setelah tahu biaya A: jalur C.** Hasil akhir untuk warga
identik dengan A (kode undangan → akun aktif), tapi tidak menambah syarat repo
GitHub tepat seminggu sebelum rilis. A tetap terbuka nanti kalau perlu kirim
notifikasi otomatis.

**Yang wajib apa pun jalurnya:** izin `select` untuk role `user` di semua tabel
kas/iuran/warga **wajib bergantung** pada status aktif + keluarga. Tanpa itu,
pendaftaran mandiri = pintu kebocoran.

---

## 8. Anak dan anggota keluarga lain ✓ **DISETUJUI (1 akun = 1 NIK, <13 tanpa akun)**

Yang kuusulkan:

- **Anak di bawah 13 tahun**: tidak diberi akun. Datanya tetap ada di `anggota`
  (sebagai NIK), dikelola kepala keluarga. Alasan: sama seperti tiap layanan
  lain, dan supaya tidak ada akun anak yang menguasai data rumah.
- **Anak 13+ / istri / anggota dewasa**: boleh punya akun sendiri dengan NIK-nya,
  peran `user`, dan otomatis terhubung ke KK yang sama. Mereka melihat tagihan
  rumah (lihat §5) tapi **tidak** boleh mengubah data keluarga.
- **Kepala keluarga**: punya satu tombol tambahan — mengelola daftar anggota
  keluarganya (menambah NIK anak tanpa akun). Ini opsional; kalau terlalu
  mewah, pengurus saja yang mengelola dan kepala keluarga cukup melihat.

---

## 9. Yang berubah di aplikasi (kalau disetujui)

| Layar | Perubahan |
|---|---|
| Masuk | tambah tautan **"Aktivasi akun"** di bawah tombol Masuk |
| (baru) Aktivasi | 3 langkah: kode undangan → konfirmasi identitas → email + kata sandi |
| Profil | tampilkan **keluarga** (nomor KK dimask) + daftar anggota keluarga (kalau §6 disetujui) |
| Pengurus · (baru) Data KK | input/tempel daftar KK, lihat & bagikan kode undangan, lihat status aktivasi tiap rumah |
| Iuran | kunci berubah ke keluarga (§5) — tampilan warga tidak berubah, hanya sumbernya |

---

## 10. Urutan kerja (satu minggu sebelum warga masuk)

**Wajib, tanpa ini warga tidak bisa masuk:**

1. Tabel `keluarga` + `anggota` + kolom di `warga` (§3) — SQL tunggal, idempoten.
2. Layar Aktivasi di aplikasi + jalur aktivasi dipilih (§7 A atau C).
3. Izin Hasura baru: `select` bergantung status aktif + keluarga (§7); izin
   pengurus untuk `keluarga`/`anggota` penuh.
4. Pengurus mengisi daftar KK (data 15–40 rumah; bisa bertahap) dan membagikan kode.

**Boleh menyusul (jangan sampai menahan warga masuk):**

5. Kepala keluarga mengelola anggota (§8).
6. NIK dimask rapi di semua tempat + layar detail keluarga.
7. Hasura Action + Function (§7 jalur A) kalau tadinya jalur B.

---

## 11. Keputusan terkunci

Ditetapkan pemilik produk **07 December 2026**. Semua sesuai usulan; jangan
diperdebatkan ulang tanpa alasan baru.

| # | Keputusan | Dipilih |
|---|---|---|
| 1 | Penagihan iuran | **Per KK / rumah** — satu tagihan per rumah, dicatat siapa yang membayar |
| 2 | Akun anggota keluarga | **Boleh** — 1 akun = 1 NIK; anak di bawah 13 tahun tanpa akun |
| 3 | Cara aktivasi warga | **Kode undangan per KK** — validasi lewat trigger PostgreSQL (jalur C, §7) |
| 4 | Identitas login | **Email + kata sandi** |

**Akibat yang mengikat pekerjaan berikutnya:**

1. `iuran` dipindah kuncinya ke `keluarga_id` (+ `dibayar_oleh`); `user_id` tetap
   ada sebagai catatan pencatat. Tidak ada lagi tagihan ganda antar anggota satu rumah.
2. Perlu `keluarga` + `anggota` (§3) sebelum izin Hasura bisa bergantung keluarga.
3. Jalur aktivasi **FINAL: C (trigger PostgreSQL)** — dipilih 07 Dec 2026 setelah
   Jalur A (Nhost Function) terbukti butuh repo GitHub + CLI + project terhubung,
   sedangkan repo RT54Super belum punya remote. Lihat §7.
4. Alur email + kata sandi: aktivasi mengumpulkan email warga, jadi tidak ada
   warga tanpa email. Untuk yang tidak punya, pengurus mendampingi saat aktivasi.

---

## 12. Setelan backend yang wajib dicek sebelum dibagikan ke warga

| Setelan | Nilai | Kenapa |
|---|---|---|
| Auth → `AUTH_EMAIL_SIGNIN_EMAIL_VERIFIED_REQUIRED` | **false** (selama masa pendataan) | Kalau `true`, warga yang baru mendaftar tidak bisa login sebelum mengklik tautan verifikasi di email. Banyak warga tidak memeriksa email, sehingga aktivasi mandek. Email tetap diminta & diverifikasi pengurus lewat kode undangan. |
| Auth → Roles | `pengurus` terdaftar | Role JWT pengurus (DEV & Ketua RT) tidak akan berlaku kalau tidak ada di daftar role project. |
| Hasura → Data → track tabel | `keluarga`, `anggota`, `klaim` | Belum ter-track = semua query baru dijawab "not found in type: 'query_root'". |
| `python nhost/apply-metadata.py` | dijalankan ulang setelah migrasi 03 | Menambahkan relasi + izin untuk `keluarga`/`anggota`/`klaim`. |

## 13. Yang sudah jadi di aplikasi (07 Dec 2026)

| Bagian | Berkas | Keadaan |
|---|---|---|
| Layar Aktivasi (kode + NIK) | `frontend/lib/screens/auth/aktivasi_screen.dart` | jadi — masuk otomatis setelah login kalau akun masih `belum_aktif` |
| Gerbang aktivasi | `frontend/lib/app.dart` | jadi — pengurus dikecualikan (akunnya dibuat DEV, bukan lewat kode) |
| Layar Data Rumah (pengurus) | `frontend/lib/screens/pengurus/data_rumah_screen.dart` | jadi — daftar rumah, salin kode, kode baru, tambah rumah; dibuka dari tab **Akun** pengurus |
| Query/mutasi | `frontend/lib/services/rt54_repository.dart` | jadi — `ajukanAktivasi`, `keluargaSaya`, `rumahSemua`, `tambahRumah`, `terbitkanKodeBaru`, `tambahAnggota` |
| Izin Hasura | `nhost/apply-metadata.py` | jadi — izin `klaim`/`keluarga`/`anggota` + `set: user_id` dari JWT; izin `warga` untuk warga dibatasi **baris** (`id = uid`), bukan kolom |
| Kode undangan otomatis | `nhost/migrasi-02-keluarga.sql` | jadi — trigger `isi_kode_undangan` (insert & update) |

**Yang belum:** layar pengurus untuk melengkapi anggota (NIK istri/anak) satu
per satu — sekarang masih lewat Console. Kartu "Rumah saya" di layar Profil
warga memakai `Rt54Data.rumahSaya()` yang sudah ada, tinggal ditempel ke UI.

