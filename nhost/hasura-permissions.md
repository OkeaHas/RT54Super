# Hasura — Checklist Track, Relationship, Izin

Semua langkah di sini **hanya bisa lewat console/CLI** (bukan SQL), jadi
dikerjakan setelah skema berhasil di-Run.

## 0.0 Database baru — urutan yang benar

Untuk project Nhost baru (`wyjrvxvmldgiijzsfvdb`, `ap-southeast-1`), tiga
langkah, tidak lebih:

1. **SQL → paste seluruh `nhost/setup-bersih.sql` → Run.**
   Satu file berisi skema + 3 akun (`dev@rt54.id`, `kelapa@rt54.id`,
   `warga@rt54.id` — password `Rt54Super#2026`) + data contoh. Diakhiri tabel
   ringkasan: kalau `warga = 3` dan `iuran = 30`, beres.
2. **`python nhost/apply-metadata.py`** — track 10 tabel/view `public`,
   relationship, 46 baris izin. Subdomain sudah bawaan skrip.
3. **`python nhost/apply-metadata.py --track-auth`** — supaya dashboard
   Auth → Users hidup (`authRoles`, `usersAggregate`, dst.).

Lalu ubah `kSubdomain` di `frontend/lib/services/nhost_config.dart` bila
project-nya baru, dan `flutter run`.

Prasyarat:

- Skema sudah jalan tanpa error — tabel `public.*` + view `v_saldo_kas`,
  `v_saldo_kas_bulanan` ada.
- `auth.roles` sudah berisi `pengurus` (dilakukan skema) dan `user` (bawaan
  Nhost).

> Nhost sudah memetakan klaim JWT ke session variable Hasura secara otomatis:
> `sub` → `X-Hasura-User-Id`, `defaultRole` → `X-Hasura-Role`. Jadi filter baris
> di bawah bekerja tanpa konfigurasi tambahan di klien.

## 0. Kalau muncul galat — baca ini dulu

| Pesan di aplikasi | Artinya | Obat |
|---|---|---|
| `field 'users_by_pk' not found in type: 'query_root'` | Tabel belum di-**track** di Hasura, **atau** role-nya belum punya izin select. Hasura menyembunyikan kolom/root-field dari role tanpa izin, jadi gejalanya sama. | bab 1 (track) lalu bab 3 & 4 (permission) |
| `field 'insert_iuran_one' not found in type: 'mutation_root'` | Sama, tapi untuk operasi tulis — permision insert/update belum ada. | bab 3 & 4 |
| `permission denied` / `not allowed` | Track sudah benar, izin belum. | bab 3 & 4 |
| `invalid-jwt` / `Could not verify JWT` | Subdomain/region di `nhost_config.dart` tidak cocok, atau token kedaluwarsa. | cek `kSubdomain` + login ulang |
| `unknown metadata command "sql" for backend run` | Hasura versi ini **menolak** `run_sql` lewat `/v1/metadata`. Bukan masalah izin, bukan masalah secret. | skrip sudah otomatis pakai `/v2/query`; jangan "perbaiki" dengan mengubah SQL-nya |
| `504 Gateway Time-out` (HTML dari nginx) atau `TimeoutError: The read operation timed out` | Satu `bulk` berisi 107 operasi terlalu lama untuk nginx Nhost. Operasinya **mungkin** sudah sebagian terpasang. | skrip sekarang menyaring operasi yang sudah identik lalu mengirim per kelompok kecil dan memecah sendiri kalau 504; cukup jalankan ulang |
| `field 'roles' / 'userProviders' / 'refreshTokens' not found in type: 'users'` | Tabel `auth` ter-track, tapi **relasinya hilang** (untrack `cascade` ikut membuang relasi). Dashboard membaca `users { roles, userProviders, ... }`. | `python nhost/apply-metadata.py --track-auth` — relasi dibangun dari `pg_constraint` schema `auth`, ditambah daftar nama yang dipakai dashboard (`roles`, `userProviders`, `refreshTokens`, `userSecurityKeys`, `securityKeys`). Kalau nama benar, tabel tidak di-untrack lagi |
| `field 'usersAggregate' not found in type: 'query_root'` | Nama root field dibuat dengan bentuk **snake** (`users_aggregate`, `users_by_pk`), sedangkan dashboard Nhost memakai konvensi `graphql-default` (`usersAggregate`, `usersByPk`, `insertUsers`, `insertUsersOne`). | `python nhost/apply-metadata.py --track-auth` — `akar()` sekarang menulis camelCase; skrip mendeteksi nama yang masih snake dan melepas/men-track ulang sekali |
| `field 'authRoles' not found in type: 'query_root'` | Nhost menamai root field tabel `auth.roles` dengan awalan schema (**`authRoles`**, bukan `roles`), karena `roles` sudah dipakai di tempat lain. | `python nhost/apply-metadata.py --track-auth` — lihat `AKAR_KHUSUS`; tambahkan baris baru di situ kalau ada tabel `auth` lain yang dipanggil dengan awalan `auth` |
| `field 'id' not found in type: 'roles'` | Relasi object `users.roles` (dari FK `users.default_role` → `auth.roles`) **menabrak** array `users.roles` yang dibaca dashboard, jadi Hasura menolak array-nya. Tabel `auth.roles` cuma punya kolom `role` — tidak ada `id`; `id` yang diminta dashboard adalah `user_roles.id`. | `python nhost/apply-metadata.py --track-auth` — nama relasi object kini diambil dari **kolom** FK (`defaultRole`, `user`, `role`), sehingga tidak bertabrakan; relasi object yang menabrak dilepas dulu |
| `field 'users' not found in type: 'query_root'` | `auth.users` ter-track, tapi namanya terlanjur tersimpan terkualifikasi (`auth_users`) dari masa bentrok `public.users`; melepas tabel lama **tidak** mengembalikan nama root field. | `python nhost/apply-metadata.py --track-auth` — kini melepas lalu men-track ulang dengan `custom_name` + `custom_root_fields` eksplisit |
| `conflicting definitions in the selection set for 'mutation_root' for field 'update_users_many' defined in [table users ..., table auth.users ...]` | Schema `auth` (internal Nhost) ikut di-track, jadi ada **dua** tabel bernama `users` — `public.users` dan `auth.users` — dan root-field-nya bentrok. | lepas semua tabel schema `auth`: `python nhost/apply-metadata.py --untrack-auth`, atau klik **Untrack** di Data → pilih schema `auth` |

Urutan wajib: **tabel dibuat → di-track → diberi izin**. Lewat satu langkah,
aplikasi bukan menampilkan data kosong — ia menampilkan galat.

Aplikasi sekarang menerjemahkan pesan-pesan di atas ke bahasa Indonesia
(`pesanRamah()` di `lib/widgets/async_block.dart`), jadi yang muncul di HP
adalah kalimat yang menunjuk ke berkas ini.

## 0.1 Cara cepat: satu perintah, bukan 100 klik

`nhost/apply-metadata.py` melakukan bab 1–4 sekaligus lewat Hasura Metadata API
(107 operasi: track 10 tabel/view, 5 relationship, 92 baris izin).

Tiga mode:

| Perintah | Gunanya |
|---|---|
| `python nhost/apply-metadata.py` | track `warga` + tabel lain, relationship, izin |
| `--track-auth` | kembalikan schema `auth` (dipakai dashboard Auth → Users) |
| `--dry-run` | lihat jumlah operasi tanpa mengirim apa pun |

Urutan setelah migrasi rename (`migrasi-01-rename-users.sql`):
`--track-auth` dulu, lalu tanpa flag.

```bash
# Nilai HASURA_GRAPHQL_ADMIN_SECRET tidak pernah ditampilkan Nhost
# (halaman Secrets hanya memuat nama + ikon edit/hapus). Jadi: klik pensil di
# baris HASURA_GRAPHQL_ADMIN_SECRET.
#   - kalau kolomnya terisi nilai  -> salin.
#   - kalau kolomnya kosong/tulis-saja -> isi dengan nilai BARU buatan sendiri
#     lalu Save; Hasura akan memakai nilai itu:
#         python -c "import secrets;print(secrets.token_hex(32))"
#
# Pakai nilai acak 64 heksadesimal, JANGAN password yang mudah diingat. Admin
# secret = kunci induk: siapa pun yang memegangnya punya akses penuh ke
# database dan metadata, tanpa perlu login warga.
#
# Setelah itu pakai nilai yang sama di lokal (salah satu):
#   a) berkas .secrets di akar repo (sudah masuk .gitignore)
#        HASURA_GRAPHQL_ADMIN_SECRET = '<nilai>'
#   b) export HASURA_ADMIN_SECRET='<nilai>'
#   c) tidak keduanya -> skrip menanyakannya (input tersembunyi)

python nhost/apply-metadata.py --dry-run   # lihat rencananya dulu
python nhost/apply-metadata.py             # pasang + verifikasi
python nhost/apply-metadata.py --untrack-auth   # kalau muncul bentrok auth.users
```

Idempoten: izin di-drop lalu dibuat ulang, tabel yang sudah ter-track dilewati
(`bulk_keep_going`), jadi aman diulang. Di akhir ia memanggil `export_metadata`
dan mencetak jumlah tabel ter-track + izin terpasang — itulah buktinya.

Kalau ingin mengklik sendiri, lanjutkan ke bab 1 di bawah; keduanya
menghasilkan metadata yang sama.

## 1. Track tabel

> ⛔ **Tabel profil bernama `warga`, bukan `users`.** Nhost punya tabel
> internal `auth.users`; dua tabel bernama `users` dalam satu database membuat
> Hasura gagal menyusun root-field (`conflicting definitions ...`). Dulu tabel
> ini bernama `public.users` dan itu penyebab dashboard **Auth → Users** mati.
> Sudah diganti lewat `nhost/migrasi-01-rename-users.sql`.
>
> Aturan umum: jangan pernah menamai tabel `public` sama dengan tabel internal
> auth — `users`, `roles`, `user_roles`, `providers`, `refresh_tokens`, ...
>
> Schema `auth` **boleh** di-track (memang perlu, dashboard Nhost membacanya),
> asalkan tidak ada lagi nama yang bentrok:
> `python nhost/apply-metadata.py --track-auth`.

Console → **Hasura → Data → public** → **Track All** (atau satu-satu):

`warga`, `iuran`, `kas_transaksi`, `laporan_lingkungan`, `pengumuman`,
`jadwal_ronda`, `inventaris`, `peminjaman`, lalu view `v_saldo_kas`,
`v_saldo_kas_bulanan` (view masuk tab **Untracked views**).

## 2. Relationship

| Tabel | Nama | Jenis | Kolom → target |
|---|---|---|---|
| `iuran` | `warga` | Object | `user_id` → `warga.id` |
| `laporan_lingkungan` | `pelapor` | Object | `user_id` → `warga.id` |
| `peminjaman` | `barang` | Object | `inventaris_id` → `inventaris.id` |
| `peminjaman` | `pemohon` | Object | `user_id` → `warga.id` |
| `warga` | `iuran` | Array | `id` → `iuran.user_id` |

## 3. Izin role `user` (warga)

Hasura → **Data → tabel → Permissions → Create permission** untuk role `user`.
Filter baris ditulis sebagai *custom check*.

| Tabel | select | Row filter select | insert | update | delete |
|---|---|---|---|---|---|
| `warga` | ✅ | `{}` (semua warga) | ✅ check `{"id":{"_eq":"X-Hasura-User-Id"}}`, kolom: `id, nama, nomor_rumah, nomor_kk, kontak, kontak_darurat` | ✅ kolom: `nama, nomor_rumah, nomor_kk, kontak, kontak_darurat`, filter `{"id":{"_eq":"X-Hasura-User-Id"}}` | ❌ |
| `iuran` | ✅ | `{"user_id":{"_eq":"X-Hasura-User-Id"}}` | ❌ | ❌ | ❌ |
| `kas_transaksi` | ✅ | `{}` | ❌ | ❌ | ❌ |
| `laporan_lingkungan` | ✅ | `{}` | ✅ check `{"user_id":{"_eq":"X-Hasura-User-Id"}}`, kolom: `kategori, deskripsi, foto, lokasi` | ❌ | ❌ |
| `pengumuman` | ✅ | `{}` | ❌ | ❌ | ❌ |
| `jadwal_ronda` | ✅ | `{}` | ❌ | ❌ | ❌ |
| `inventaris` | ✅ | `{}` | ❌ | ❌ | ❌ |
| `peminjaman` | ✅ | `{"user_id":{"_eq":"X-Hasura-User-Id"}}` | ✅ check `{"user_id":{"_eq":"X-Hasura-User-Id"}}` | ❌ | ❌ |
| `v_saldo_kas`, `v_saldo_kas_bulanan` | ✅ | `{}` | — view | — | — |

Konsekuensi yang memang diinginkan (PRD §6.2): **warga hanya bisa membaca kas**,
tidak bisa mengubah saldo atau status laporan dari API — bukan cuma dari UI.

## 4. Izin role `pengurus`

Sama untuk semua tabel: **select `{}`, insert, update, delete_allowed** — kecuali:

- `warga` → select + update (insert tidak dipakai; baris dibuat trigger).
- `v_saldo_kas`, `v_saldo_kas_bulanan` → select `{}`.

Ini yang membuat bendahara bisa mencatat iuran, mencatat kas, mengubah status
laporan, dan membuat pengumuman — dan warga tidak.

## 5. Menjadikan seseorang pengurus

Dua langkah, dua-duanya perlu:

1. **Auth role** — Console → **Auth → Users** → pilih user → set **Default Role**
   = `pengurus` (role ini sudah didaftarkan ke `auth.roles` oleh `schema.sql`).
2. **Kolom profil** —
   ```sql
   update public.warga set role = 'pengurus' where id = '<uuid-user>';
   ```
   Dipakai UI untuk memilih tampilan pengurus (gerbang UI bersifat kosmetik).

Praktisnya: login di app kirim `X-Hasura-Role = pengurus` dari `defaultRole`,
jadi izin Hasura di bab 4 langsung berlaku.

## 6. Storage

Console → **Storage** → bucket `default` → permission: role `user` boleh
`insert` + `select`. Dipakai `Rt54Repository.unggahBukti()` yang mengembalikan
file id untuk disimpan di kolom `bukti_foto` / `foto`.

## 7. Verifikasi cepat (tanpa app)

Hasura → **API → GraphiQL** → set header:

```
X-Hasura-Role: user
X-Hasura-User-Id: <uuid-warga>
```

```graphql
query Cek {
  warga { id nama role nomor_rumah }
  iuran { id bulan tahun status }         # hanya baris milik uid di header
  kas_transaksi { tipe jumlah }           # boleh dibaca
  v_saldo_kas { saldo }
}
```

Kalau `Cek` di atas gagal dengan "not found in type", daftar dulu field apa yang
**benar-benar** tersedia untuk role itu:

```graphql
query ApaYangAda {
  __type(name: "query_root") { fields { name } }
}
```

Hasilnya adalah daftar tabel yang sudah di-track. Tidak ada `warga_by_pk` di
daftar itu = tabelnya belum di-track (bab 1), bukan masalah di aplikasi.

Harapan: `iuran` hanya baris milik uid itu; insert ke `kas_transaksi` dengan role
`user` **ditolak**; ganti header jadi `pengurus` → insert berhasil.

## 8. Cek tabelnya benar-benar ada (SQL Editor)

Tracking hanya bisa kalau tabelnya sudah dibuat. Buktikan dulu:

```sql
select table_name from information_schema.tables
where table_schema = 'public' order by 1;

select * from public.v_saldo_kas;
```

Harapan: 8 tabel + 2 view seperti daftar di bab 1. Kalau kosong, `schema.sql`
belum jalan — bukan masalah Hasura.
