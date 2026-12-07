## Variant: Hibrida B+C

### Design stance
Ambil tulang dari **B (Biru Grid)** — kelembutan visual, grid aksi, header gradien dengan saldo di depan. Ambil bahasa status dari **C (Padat Fungsional)** — penanda berupa kotak bergaris tinta, huruf kecil-tegas, huruf besar semua. Hasilnya: modern dan smooth, tapi status terbaca seperti cap resmi, bukan pil warna mengambang.

### Key choices
- **Layout:** Warisan B — grid 6 aksi di beranda, bottom nav 5 tab, kartu radius 14px
- **Typography:** Warisan B untuk judul, warisan C untuk detail — sub-label 11px di bawah baris, angka `tabular-nums`
- **Color:** Biru #2563EB sebagai identitas (B). Warna status diredupkan jadi tinta: hijau #15803D, amber #B45309, merah #B91C1C — masing-masing dengan latar sangat tipis, bukan pil penuh
- **Interaction:** Chip filter, tile hover naik 1px, tab switching

### Bahasa status (satu tabel, dipakai lintas modul)

| Penanda | Arti |
|---|---|
| `LUNAS` (hijau) | iuran sudah dibayar |
| `BELUM` (amber) | belum bayar bulan ini |
| `NUNGGAK` (merah) | lewat bulan, perlu tindak lanjut |
| `DILAPORKAN` (biru) | laporan baru masuk |
| `DIPROSES` (amber) | sedang ditangani pengurus |
| `SELESAI` (hijau) | laporan tuntas |
| `PENTING` (merah) | pengumuman prioritas |
| `UMUM` (abu) | info biasa |

Satu tabel status dipakai di **semua** modul — ini yang bikin aplikasi terasa satu sistem, bukan lima fitur yang ditempel.

### Trade-offs
- **Strong at:** Identitas visual kuat, status langsung terbaca tanpa harus hafal warna, tetap ramah untuk warga lintas usia karena badge-nya punya label teks (bukan warna saja — penting untuk buta warna)
- **Weak at:** Badge bergaris lebih "berat" secara visual dari pil penuh; kalau dipakai di setiap baris tabel panjang bisa jadi bising. Perlu aturan: badge hanya di baris yang statusnya perlu ditonjolkan

### Best for
Basis implementasi final — inilah yang akan diturunkan ke tema Flutter

---

## Catatan desain

- **Aksesibilitas:** karena setiap status punya teks (bukan cuma warna), aman untuk pengguna buta warna. Ini keunggulan yang tidak dimiliki pil warna penuh di B.
- **Yang perlu diputuskan:** apakah header gradien gelap untuk pengurus dipertahankan, atau cukup label teks "Mode Pengurus" di header biru yang sama.
- Bottom nav pengurus masih 4 tab placeholder (Kelola / Laporan / Warga / Kas) — layar Warga & Kas belum di-wireframe.
