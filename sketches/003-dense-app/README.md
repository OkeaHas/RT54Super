## Variant: Padat Fungsional

### Design stance
Setiap layar harus memuat sebanyak mungkin informasi tanpa scroll. Gaya dokumen/register: tabel, garis tegas, angka rata kanan. Prioritas pada pengurus yang mencatat dan mengaudit kas, dan warga yang mau lihat angka mentah.

### Key choices
- **Layout:** Tab bar atas (bukan bottom nav) → blok bertumpuk tanpa kartu mengambang
- **Typography:** Kecil & rapat, `font-variant-numeric: tabular-nums` supaya kolom rupiah sejajar
- **Color:** Monokrom (tinta #111827 + kertas), warna hanya untuk status
- **Interaction:** Tab switching; tabel menggantikan kartu di mana pun datanya tabular

### Trade-offs
- **Strong at:** Audit kas, input batch, layar tidak pernah "kehabisan tempat"; cetak/screenshot enak
- **Weak at:** Kurang ramah pengguna baru dan warga lanjut usia; font 11–12px terlalu kecil untuk HP murah di terang

### Best for
Bendahara/sekretaris yang bekerja di layar penuh, dan fase pasca-pilot kalau ternyata warga butuh data mentah

---

## Catatan desain

- Ini **arah pelengkap**, bukan pengganti A/B. Bisa dipakai sebagai *mode pengurus* di dalam aplikasi yang visualnya mengikuti Variant A.
- Bottom navigation sengaja dihindari untuk menguji apakah tab atas + scroll satu kolom lebih efisien di layar kecil.
