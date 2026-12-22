# RT 54 Super

Aplikasi administrasi RT 54 Balikpapan — memindahkan buku iuran, kas, laporan
warga, jadwal ronda, dan inventaris dari catatan manual ke satu aplikasi mobile.

Tugas akhir **Teknologi Aplikasi Bergerak** (semester 5, Universitas Mulia).

- Stack: **Flutter** (Android) + **Nhost** (PostgreSQL + Hasura GraphQL + Auth + Storage)
- Desain: **INA Digital Design System (IDDS / GovTech)**, huruf Inter
- Mode data: **live** (Nhost) atau **contoh** (dummy, tanpa jaringan) — satu flag di
  `frontend/lib/services/nhost_config.dart`

## Fitur

| Peran | Fitur |
|---|---|
| Warga | Cek iuran pribadi, pantau kas RT (read-only), kirim laporan + foto, lihat pengumuman, lihat jadwal ronda, ajukan pinjam inventaris, kartu "Rumah saya" + anggota KK |
| Pengurus | Kelola data rumah + kode undangan KK, catat lunas iuran (upsert per KK/bulan/tahun), catat pemasukan/pengeluaran, tindak lanjuti laporan, buat pengumuman, atur jadwal ronda + kehadiran, setujui/tolak peminjaman |
| Developer | Infrastruktur Nhost + metadata Hasura (via `nhost/apply-metadata.py`) |

Fitur keamanan:

- **Saldo kas turunan** — `v_saldo_kas = pemasukan − pengeluaran`, tidak ada input saldo manual
- **Izin Hasura per peran** — `user` vs `pengurus` (enam puluh lebih baris izin, lihat `nhost/hasura-permissions.md`)
- **Aktivasi lewat kode undangan KK** — satu tagihan iuran per KK, bukan per akun
- Token sesi hanya di `shared_preferences`; data finansial tidak disimpan lokal

## Struktur repo

```
frontend/          aplikasi Flutter
  lib/
    screens/       layar warga + pengurus (termasuk screens/pengurus/)
    services/      data_gateway.dart = satu pintu data, rt54_repository.dart = query GraphQL
    models/        model domain + baris siap-tampil
    theme/         token & tema IDDS
    widgets/       widget bersama
  test/            uji unit + widget (9 uji)
  android/         konfigurasi Android
nhost/             backend: skema, seed, migrasi, skrip metadata Hasura
sketches/          wireframe 4 varian (HTML)
PRD RT 54 Super.md prasyarat produk
STATUS.md          catatan kemajuan + keputusan teknis
ONBOARDING-WARGA.md rancangan aktivasi warga lewat kode undangan
PRESENTASI.md      naskah presentasi (8 halaman)
```

## Menjalankan

Prasyarat: Flutter SDK (stable), akun Nhost dengan project aktif.

```bash
cd frontend
flutter pub get
flutter run
```

Konfigurasi backend Nhost ada di `frontend/lib/services/nhost_config.dart`
(`kNhostEnabled`, `kSubdomain`, `kRegion`). Panduan lengkap backend:
[`nhost/README.md`](nhost/README.md). Untuk mode tanpa jaringan (data contoh),
set `kNhostEnabled = false`.

Uji statis & uji otomatis:

```bash
cd frontend
flutter analyze   # No issues found
flutter test      # 9/9 lolos
```

## Akun demo

Dibuat oleh `nhost/setup-bersih.sql`:

| Email | Peran | Rumah |
|---|---|---|
| `dev@rt54.id` | pengurus | R-00 |
| `kelapa@rt54.id` | pengurus | R-01 |
| `warga@rt54.id` | warga | A-07 |

Kata sandi ada di komentar atas `nhost/setup-bersih.sql`.

> Backend Nhost free tier **pause otomatis setelah 7 hari tanpa aktivitas**.
> Kalau aplikasi menampilkan gagal terhubung, buka console Nhost → Resume project.

## Backend dari nol

Urutan lengkap (skema → migrasi → metadata → seed) ada di `nhost/README.md`.
Ringkasnya:

1. `nhost/schema.sql` (atau `nhost/setup-bersih.sql` untuk DB + 3 akun demo + seed)
2. `nhost/migrasi-02-keluarga.sql` (keluarga, anggota, kode undangan)
3. `nhost/migrasi-03-aktivasi.sql` (tabel `klaim` + trigger validasi)
4. `python nhost/apply-metadata.py` — track tabel/view, relasi, izin Hasura

## Dokumen

- [nhost/README.md](nhost/README.md) — menyalakan backend
- [nhost/hasura-permissions.md](nhost/hasura-permissions.md) — matriks izin + jebakan yang sudah ditemukan
- [STATUS.md](STATUS.md) — status pekerjaan dan keputusan teknis per tanggal
- [ONBOARDING-WARGA.md](ONBOARDING-WARGA.md) — alur aktivasi warga
- [PRD RT 54 Super.md](PRD%20RT%2054%20Super.md) — latar belakang dan kebutuhan
- [PRESENTASI.md](PRESENTASI.md) — naskah presentasi

## Lisensi

MIT — lihat [LICENSE](LICENSE).
