# RT 54 Super — Backend Nhost (PostgreSQL)

Panduan menyalakan backend untuk `frontend/` (Flutter). Firebase sudah dicabut
total dari repo; gerbang mode di `lib/services/nhost_config.dart` tetap sama
konsepnya: satu flag menentukan **data contoh** atau **data live**.

## 1. Buat project Nhost

1. Buka <https://app.nhost.io/> → **Sign In** (Google/GitHub).
2. **Create project** → nama mis. `rt54-super`.
3. **Region: `ap-southeast-1` (Singapore)** — terdekat Balikpapan.
4. Catat **subdomain** project (mis. `abcdefghijklmnop`). Itu yang masuk ke
   `kSubdomain`.

> Project free tier **pause otomatis setelah 7 hari tanpa aktivitas**. Kalau
> host `<subdomain>.ap-southeast-1.nhost.run` tidak resolve (NXDOMAIN) atau
> aplikasi gagal terhubung, buka console Nhost → **Resume project**.

## 2. Jalankan skema

Urutan file SQL (semua idempoten, aman diulang):

| # | Berkas | Isi |
|---|---|---|
| 1 | `schema.sql` | 8 tabel dasar (`warga`, `iuran`, `kas_transaksi`, `laporan_lingkungan`, `pengumuman`, `jadwal_ronda`, `inventaris`, `peminjaman`), 2 view saldo, trigger `trg_auth_user_profil` + `trg_laporan_updated` |
| 2 | `migrasi-01-rename-users.sql` | rename `public.users` → `public.warga` (hanya perlu bila DB lama sudah punya `users`) |
| 3 | `migrasi-02-keluarga.sql` | `keluarga`, `anggota`, kolom `warga.anggota_id/keluarga_id/status_akun`, `iuran.keluarga_id/dibayar_oleh`, trigger kode undangan 90 hari |
| 4 | `migrasi-03-aktivasi.sql` | tabel `klaim`, fungsi `kode_normal()` + `proses_klaim()`, trigger `trg_klaim` |
| 5 | `seed.sql` | data contoh demo (opsional) |

Alternatif untuk DB + 3 akun demo + data contoh sekaligus:
[`setup-bersih.sql`](./setup-bersih.sql) — buat project baru lalu jalankan
file ini; setelahnya tetap jalankan `migrasi-02` dan `migrasi-03`.

Semua objek di atas:

| Tabel / objek | Isi |
|---|---|
| `public.warga` | profil warga, PK = `auth.users.id` (jangan dinamai `users`: bentrok dengan `auth.users`) |
| `public.iuran` | satu baris per KK/bulan/tahun (awalnya per `user_id`), unik |
| `public.kas_transaksi` | sumber saldo — saldo tidak pernah diinput manual |
| `public.laporan_lingkungan` | laporan warga + `catatan_pengurus` |
| `public.pengumuman` | pengumuman pengurus |
| `public.jadwal_ronda`, `public.inventaris`, `public.peminjaman` | fase UAS |
| `public.keluarga`, `public.anggota`, `public.klaim` | onboarding lewat kode undangan |
| `v_saldo_kas`, `v_saldo_kas_bulanan`, `v_jadwal_ronda` | view turunan |
| `auth.roles` | daftar role `pengurus` (role `user` sudah bawaan Nhost) |

> **Penegakan akses ada di izin Hasura, bukan RLS.** Nhost tidak punya role
> `authenticated` (itu Supabase); Hasura terhubung sebagai role database `user`
> yang `BYPASSRLS`, jadi policy RLS tidak akan pernah menggigit lewat jalur
> aplikasi. Aturan siapa-boleh-apa diatur lewat `apply-metadata.py` — lihat
> [`hasura-permissions.md`](./hasura-permissions.md) untuk matriks lengkapnya.

> Nama constraint di skema **harus** persis: `iuran_user_bulan_tahun_key`
> (upsert pelunasan) dan `warga_pkey` (simpan profil).

## 3. Track di Hasura + izin

Langkah lengkap, termasuk matriks izin per tabel dan cara verifikasi di GraphiQL:
**[`hasura-permissions.md`](./hasura-permissions.md)**.

Ringkasnya: track semua tabel `public.*` + view saldo, pasang relationship, lalu
beri role `user` (warga) izin baca — dan role `pengurus` izin tulis.

## 4. Isi data contoh (opsional, untuk demo)

Console → **SQL Editor** → tempel [`seed.sql`](./seed.sql) → Run. Bikin dulu
1–3 akun lewat **Auth → Users → Add user** (trigger otomatis mengisi
`public.warga`), baru jalankan seed. Idempoten — aman diulang.

## 5. Storage

Console → **Storage** → bucket `default` → izin: role `user` boleh `insert` dan
`select`. Dipakai `Rt54Repository.unggahBukti()` (bukti kas / foto laporan) yang
mengembalikan file id Nhost.

## 6. Nyalakan di aplikasi

Edit `frontend/lib/services/nhost_config.dart`:

```dart
const bool kNhostEnabled = true;          // ← dari false jadi true
const String kSubdomain = 'subdomain-anda'; // ← dari dashboard Nhost
const String kRegion = 'ap-southeast-1';
```

Lalu:

```bash
cd frontend
flutter run
```

Saat `kNhostEnabled = false`, aplikasi jalan di `AppMode.dummy` — seluruh layar
memakai data contoh dari `lib/data/dummy.dart` dan tak menyentuh jaringan.

## 7. Peta kode klien

| Berkas | Peran |
|---|---|
| `lib/services/nhost_config.dart` | flag `kNhostEnabled`, subdomain, region, `AppMode` |
| `lib/services/nhost_client.dart` | singleton klien Nhost + GraphQL (`Nhost.instance`) |
| `lib/services/auth_store.dart` | simpan token sesi di `shared_preferences` — token saja, bukan data finansial |
| `lib/services/auth_service.dart` | `masuk()`, `daftar()`, `uid`, `isSignedIn` (bungkus `NhostAuthClient`) |
| `lib/services/app_bootstrap.dart` | pilih mode + pulihkan sesi saat app start |
| `lib/services/rt54_repository.dart` | semua query/mutasi GraphQL per modul |
| `lib/models/domain.dart` | model domain ↔ baris PostgreSQL (`snake_case`) |

`main.dart` membungkus `Rt54App` dengan `NhostAuthProvider` +
`NhostGraphQLProvider` hanya saat mode Nhost — mode contoh tetap tanpa jaringan.
