# Wireframe RT 54 Super

Eksplorasi arah visual sebelum masuk ke kode Flutter. Dibuat dari PRD §6 (Modul & Fitur Detail).
Semua file HTML self-contained — tinggal buka di browser, tidak perlu build.

## Cara buka

```
start "D:\Project\GitHub\RT54Super\sketches\001-eye-mobile\index.html"
start "D:\Project\GitHub\RT54Super\sketches\002-biru-grid\index.html"
start "D:\Project\GitHub\RT54Super\sketches\003-dense-app\index.html"
start "D:\Project\GitHub\RT54Super\sketches\004-hibrida\index.html"
```

## Status: ✅ ARAH SUDAH DIPILIH

**Variant D (`004-hibrida`) = keputusan final.** Tulang dari B (modern, smooth), bahasa status dari C.
Variant A/B/C disimpan sebagai jejak eksplorasi; D yang diturunkan ke tema Flutter.

## Perbandingan

| Dimensi | A — Terang & Ringan | B — Biru Grid | C — Padat Fungsional | **D — Hibrida B+C** |
|---|---|---|---|---|
| Kepadatan | Rendah | Sedang–tinggi | Tinggi | Sedang–tinggi |
| Navigasi | Bottom nav 5 tab | Bottom nav + grid 6 aksi | Tab atas | Bottom nav + grid 6 aksi |
| Keterbacaan warga tua | Tinggi | Sedang | Rendah | Sedang–tinggi |
| Efisiensi pengurus | Sedang | Tinggi | Tinggi | Tinggi |
| Kesan | Ramah, terpercaya | Modern, seperti m-banking | Administratif | **Modern & smooth, status seperti cap resmi** |
| Warna | Hijau #10B981 | Biru #2563EB | Monokrom | Biru #2563EB + tinta status |
| Layar di mockup | 6 + 1 | 5 + 1 | 4 + 2 | 7 + 2 |

## Yang diambil D dari mana

| Elemen | Asal |
|---|---|
| Header gradien + saldo di depan | B |
| Grid aksi 2 kolom di beranda | B |
| Kartu radius 14px, bottom nav, chip filter | B |
| Bentuk penanda status (kotak bergaris tinta) | **C** |
| Angka `tabular-nums` & sub-label kecil di baris | **C** |
| Label status huruf besar + letter-spacing | **C** |

## Layar yang belum di-wireframe

- Onboarding/registrasi warga baru (alur menunggu verifikasi pengurus)
- Layar Pengurus — Data Warga (CRUD + pencarian)
- Layar Pengurus — Kas (daftar transaksi penuh + ekspor)
- Modul Ronda & Inventaris (fase lanjutan, sengaja belum)
- Empty state, loading state, error state
