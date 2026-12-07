## Variant: Biru Grid

### Design stance
Semua modul dijangkau dari beranda lewat grid aksi 2 kolom — nol kedalaman navigasi. Saldo kas ditaruh paling depan sebagai bukti transparansi. Rasa: aplikasi bank digital, cepat dan modern.

### Key choices
- **Layout:** Header gradien biru (identitas + saldo) → grid 6 aksi → daftar aktivitas
- **Typography:** Judul tebal, label pendek, angka besar tanpa tabular numerals
- **Color:** Biru #2563EB sebagai identitas, semantik hijau/kuning/merah untuk status
- **Interaction:** Chip filter di Iuran & Pengumuman; tile hover berubah border

### Trade-offs
- **Strong at:** Akses fitur tercepat (semua di beranda), kesan produk jadi & kredibel
- **Weak at:** Beranda bisa terasa ramai kalau modul tambahan (ronda, inventaris) menyusul

### Best for
Warga yang akan memakai rutin tiap bulan dan pengurus yang butuh lompat cepat antar modul

---

## Catatan desain

- Variant ini **tidak** memuat modul Ronda & Inventaris dalam alur inti (sesuai PRD §5 = fase lanjutan), tapi tile-nya sudah disiapkan di grid supaya kelihatan ruang tumbuhnya.
- Header gradien dipakai dua kali (warga & pengurus) dengan warna berbeda untuk menandai mode — pertimbangan apakah perlu, atau cukup label teks.
