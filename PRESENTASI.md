# RT 54 Super — Pitch Deck
**Dari Buku Catatan ke Genggaman: Administrasi RT 54 Balikpapan yang Transparan**

---

## Halaman 1 — Pembuka
> *"Kita tidak sedang membuat aplikasi rumit — kita hanya memindahkan buku tulis RT ke genggaman warga."*

- **RT 54 Super** menggantikan catatan manual dengan satu aplikasi mobile (**Flutter + Nhost**, desain **IDDS / GovTech**).
- **Inti perubahan:** Iuran dan kas tercatat *real-time*; laporan warga, jadwal ronda, dan pinjam inventaris beres dalam satu pintu.
- **Dampak utama:** Transparan untuk warga, ringan untuk pengurus.

*Transisi: Sebelum bicara fitur, mari lihat kenapa cara lama harus ditinggalkan.*

---

## Halaman 2 — Masalah di Lapangan
Setiap bulan, cerita yang sama berulang di RT 54:

- **Iuran di buku tulis:** Warga lupa kapan terakhir bayar, bendahara harus merekap ulang dari nol.
- **Kas lewat foto WA:** Rawan salah hitung dan memicu tanda tanya soal transparansi.
- **Laporan tenggelam:** Keluhan lampu mati atau saluran tersumbat tertimbun obrolan grup.
- **Ronda & inventaris:** Sering miskomunikasi soal giliran jaga dan barang yang dipinjam.

*Transisi: Masalahnya nyata, maka solusinya harus membagi peran dengan jelas.*

---

## Halaman 3 — Satu Aplikasi, Tiga Peran
**RT 54 Super** memisahkan akses sesuai tanggung jawab:

- **Warga:** Cek iuran pribadi, pantau kas RT (*read-only*), kirim laporan + foto, lihat jadwal ronda, pinjam inventaris.
- **Pengurus (Ketua, Bendahara, Sekretaris):** Kelola data rumah, catat lunas iuran & kas, tindak lanjuti laporan, terbitkan pengumuman, atur ronda.
- **Developer:** Pengawasan infrastruktur dan keamanan izin akses di server.

*Transisi: Untuk menjaga batas peran ini tetap aman, ada keputusan teknis penting di balik layar.*

---

## Halaman 4 — Cerita di Balik Layar: Kenapa Pindah ke PostgreSQL?
Awalnya proyek ini dibangun di atas Firebase. Saat integrasi berjalan, dua kebutuhan nyata memaksa kami berbelok:

1. **Data relasional ketat:** Satu Kartu Keluarga (KK) membawahi banyak NIK, sementara tagihan iuran menempel ke KK — bukan per orang.
2. **Keamanan tingkat baris (*Row-Level Security*):** Warga hanya boleh melihat data KK dan tagihannya sendiri, sedangkan buku kas tetap terbuka untuk semua.

Pindah ke **Nhost (PostgreSQL + Hasura GraphQL + Auth + Storage)** membuat relasi data bersih dan aturan akses terkunci di server.

*Transisi: Dengan fondasi server yang aman, bagaimana cara warga masuk tanpa membuat Ketua RT kewalahan?*

---

## Halaman 5 — Onboarding Rapi, Gratis, Tanpa Bocor
> *"Ketua RT tidak perlu mengetik ratusan NIK satu per satu."*

1. **Input 1 baris per rumah:** Ketua RT cukup isi nomor rumah, nama kepala keluarga, dan nomor KK (opsional) di menu *Data Rumah*.
2. **Kode undangan otomatis:** Database menerbitkan kode unik 8 karakter (berlaku 90 hari) untuk dibagikan lewat WhatsApp.
3. **Warga daftar mandiri (gratis):** Masukkan kode undangan + NIK untuk mengaktifkan akun.
4. **Anti tagihan ganda:** Satu rumah bisa punya banyak akun anggota (≥13 tahun), tetapi iuran tetap **1 tagihan per KK**.

*Transisi: Setelah warga masuk, hal paling sensitif berikutnya adalah urusan uang.*

---

## Halaman 6 — Buku Kas Anti-Manipulasi
Di **RT 54 Super**, tidak ada kolom untuk mengetik angka **Saldo** secara manual.

- **Warga (*Read-Only*):** Bebas memantau total masuk, keluar, saldo akhir, dan riwayat transaksi — tanpa hak ubah.
- **Bendahara:** Hanya bisa menambah catatan transaksi (*Tandai Lunas*, *Pemasukan Lain*, atau *Pengeluaran*).
- **Server (PostgreSQL):** Menghitung saldo otomatis lewat *database view* (`v_saldo_kas = Masuk - Keluar`).

*Transisi: Keuangan beres. Lalu bagaimana dengan operasional harian RT?*

---

## Halaman 7 — Operasional Harian dalam Satu Pintu
Semua aktivitas rutin warga dan pengurus kini terhubung langsung ke server:

- **Lapor Masalah + Foto:** Alur status jelas (*Dilaporkan → Diproses → Selesai*) lengkap dengan catatan pengurus.
- **Pengumuman RT:** Papan informasi resmi dengan label *Penting* dan *Umum*.
- **Jadwal Ronda (CRUD):** Pengurus menyusun shift dan menandai kehadiran (*Hadir / Izin / Tidak Hadir*); warga memantau jadwal.
- **Inventaris & Peminjaman:** Warga ajukan pinjam barang (tenda, kursi, dll.); pengurus setujui atau tolak dari satu layar.

*Transisi: Semua bagian sudah tersambung — kini saatnya turun ke warga.*

---

## Halaman 8 — Penutup: Siap Dipakai Warga
**RT 54 Super** bukan sekadar purwarupa tugas akhir:

- Terhubung penuh ke server produksi **Nhost (`ap-southeast-1`)**.
- Analisis kode statis (`flutter analyze`) bersih tanpa galat, lengkap dengan *pull-to-refresh* agar data langsung sinkron.
- **Langkah berikutnya:** Uji coba langsung bersama warga RT 54 Balikpapan, lalu penyempurnaan fitur konfirmasi bukti transfer iuran.

*Terima kasih. Mari bawa administrasi RT 54 lebih rapi, transparan, dan mudah diakses.*
