# PRD: RT 54 Super

*Product Requirements Document — Sistem Informasi Administrasi RT 54 Terintegrasi* Disusun oleh: Rengga Ganteng Sedunia · Proyek Akhir Semester 5· Universitas Mulia, Balikpapan

## 1. Ringkasan Eksekutif

Super App RT 54 adalah aplikasi mobile (dengan kemungkinan companion web untuk pengurus) yang menggabungkan seluruh kebutuhan administrasi lingkungan RT 54 ke dalam satu platform: manajemen iuran dan kas, pelaporan masalah lingkungan, pengumuman resmi, data kependudukan, serta modul tambahan jadwal ronda dan peminjaman inventaris. Tujuannya menggantikan kombinasi catatan manual, Excel, dan grup WhatsApp yang selama ini dipakai RT 54, dengan satu sumber kebenaran yang transparan dan mudah diakses semua warga.

Project ini dikerjakan sebagai tugas akhir mata kuliah Teknologi Aplikasi Bergerak (T.A.B), dengan RT 54 sebagai studi kasus dan pilot user nyata.

## 2. Latar Belakang & Masalah

- Pencatatan iuran bulanan warga (kebersihan, keamanan, sosial) masih manual di buku atau Excel milik bendahara RT, rawan selisih dan sulit diaudit warga.
- Transparansi kas RT rendah — warga tidak punya akses langsung untuk melihat pemasukan/pengeluaran, sehingga rawan kesalahpahaman.
- Pelaporan masalah lingkungan (lampu jalan mati, got mampet, sampah menumpuk) dilakukan lewat chat grup WhatsApp, mudah tenggelam di tengah percakapan lain dan tidak ada status tindak lanjut yang jelas.
- Pengumuman resmi RT bercampur dengan obrolan santai di grup WhatsApp, menyulitkan warga memisahkan informasi penting.
- Data kependudukan dasar per KK belum terdigitalisasi dengan rapi, menyulitkan pengurus saat dibutuhkan untuk keperluan darurat atau administratif.
- Jadwal ronda (siskamling) dan peminjaman inventaris bersama (tenda, kursi, sound system) masih diatur manual dan rawan bentrok/lupa.

## 3. Tujuan Produk

1. Menyediakan satu platform tunggal untuk seluruh administrasi RT 54, mengurangi ketergantungan pada WhatsApp dan catatan manual.
2. Meningkatkan transparansi keuangan RT bagi seluruh warga.
3. Mempercepat dan memperjelas alur pelaporan serta penyelesaian masalah lingkungan.
4. Memberikan pengalaman digital yang sederhana sehingga dapat dipakai warga lintas usia, termasuk yang kurang familiar dengan teknologi.
5. Menjadi studi kasus nyata yang terukur untuk tugas akhir T.A.B, dengan pilot user aktual (warga RT 54).

## 4. Target Pengguna & Peran

**Pengurus RT (Admin)**

- Ketua RT, Sekretaris, Bendahara.
- Mengelola data warga, mencatat transaksi kas, memproses laporan masuk, membuat pengumuman, mengelola jadwal ronda dan inventaris.

**Warga (User)**

- Seluruh kepala keluarga/anggota keluarga RT 54 yang terdaftar.
- Melihat status iuran pribadi dan laporan kas RT, mengirim laporan masalah lingkungan, membaca pengumuman, melihat jadwal ronda, mengajukan peminjaman inventaris.

## 5. Ruang Lingkup

**Termasuk dalam scope:**

- Autentikasi dan manajemen peran (Pengurus vs Warga).
- Data warga per Kepala Keluarga (KK).
- Modul Iuran & Kas RT.
- Modul Pelaporan Masalah Lingkungan.
- Modul Pengumuman RT.
- Modul Jadwal & Absensi Ronda (tambahan, prioritas setelah modul inti selesai).
- Modul Peminjaman Inventaris RT (tambahan, prioritas setelah modul inti selesai).

**Di luar scope (fase ini):**

- Integrasi pembayaran digital (payment gateway) — pencatatan iuran dilakukan manual oleh bendahara, bukan transaksi online langsung.
- Integrasi dengan sistem kependudukan resmi pemerintah (Dukcapil, dsb).
- Notifikasi push real-time berbasis server (fase awal cukup in-app, bukan push notification eksternal) kecuali waktu memungkinkan.
- Multi-RT/RW (aplikasi ini didesain khusus untuk satu RT: RT 54).

## 6. Modul & Fitur Detail

### 6.1 Modul Inti — Autentikasi & Data Warga

**User Stories:**

- Sebagai Warga, saya ingin login dengan nomor HP/email agar data iuran dan laporan saya tercatat atas nama saya.
- Sebagai Pengurus, saya ingin menambah/mengedit data warga per KK agar basis data kependudukan RT selalu akurat.

**Fitur:**

- Registrasi & login (role: Warga/Pengurus).
- Profil warga: nama, nomor rumah, nomor KK, kontak, kontak darurat.
- Pengurus dapat menambah, mengedit, menonaktifkan data warga.
- Pencarian/filter data warga oleh Pengurus.

**Acceptance Criteria:**

- Warga baru tidak dapat login sebelum didaftarkan/diverifikasi oleh Pengurus (mencegah akun palsu).
- Data warga tersimpan persisten dan dapat diekspor sederhana oleh Pengurus (opsional: CSV).

### 6.2 Modul Iuran & Kas RT (Prioritas Tinggi)

**User Stories:**

- Sebagai Warga, saya ingin melihat status iuran bulanan saya (lunas/belum) agar tidak lupa membayar.
- Sebagai Bendahara, saya ingin mencatat pembayaran iuran per KK agar rekap kas selalu update.
- Sebagai Warga, saya ingin melihat laporan kas RT (pemasukan & pengeluaran) agar transparan.

**Fitur:**

- Bendahara mencatat iuran masuk per KK per bulan (manual input, bukan payment gateway).
- Status iuran per KK: Lunas / Belum Bayar / Menunggak.
- Riwayat pembayaran per KK yang bisa dilihat warga ybs.
- Catatan pengeluaran kas RT (kategori, jumlah, keterangan, tanggal, bukti foto opsional).
- Dashboard ringkasan kas: total pemasukan, total pengeluaran, saldo berjalan — dapat dilihat semua warga (read-only).
- Reminder in-app untuk KK yang belum bayar di bulan berjalan.

**Acceptance Criteria:**

- Hanya role Bendahara/Pengurus yang dapat menambah/mengubah transaksi kas.
- Saldo kas dihitung otomatis dan konsisten dari seluruh riwayat transaksi (tidak diinput manual sebagai angka terpisah).
- Warga hanya dapat melihat status iuran miliknya sendiri secara detail, namun dapat melihat ringkasan kas keseluruhan.

### 6.3 Modul Pelaporan Masalah Lingkungan (Prioritas Tinggi)

**User Stories:**

- Sebagai Warga, saya ingin melaporkan masalah lingkungan (lampu mati, got mampet, dll) lengkap dengan foto agar pengurus cepat menindaklanjuti.
- Sebagai Pengurus, saya ingin mengubah status laporan (Dilaporkan → Diproses → Selesai) agar warga tahu progresnya.

**Fitur:**

- Form laporan: kategori masalah, deskripsi, foto, lokasi (nomor rumah/titik acuan).
- Status tracking: Dilaporkan, Diproses, Selesai.
- Riwayat laporan per warga dan daftar laporan keseluruhan untuk Pengurus.
- Komentar/catatan tindak lanjut dari Pengurus pada tiap laporan.

**Acceptance Criteria:**

- Setiap laporan memiliki timestamp dan status yang dapat diubah hanya oleh Pengurus.
- Warga pelapor menerima notifikasi in-app saat status laporannya berubah.

### 6.4 Modul Pengumuman RT (Prioritas Tinggi)

**User Stories:**

- Sebagai Pengurus, saya ingin mengirim pengumuman resmi (jadwal kerja bakti, info penting) agar semua warga menerima info yang sama.
- Sebagai Warga, saya ingin melihat daftar pengumuman terbaru tanpa harus mencari di chat WhatsApp.

**Fitur:**

- Pengurus membuat pengumuman (judul, isi, tanggal, kategori opsional: penting/umum).
- Daftar pengumuman terurut berdasarkan waktu terbaru.
- Penanda "belum dibaca" untuk warga.

**Acceptance Criteria:**

- Hanya Pengurus yang dapat membuat/menghapus pengumuman.
- Pengumuman tersimpan dan dapat diakses kembali (riwayat), tidak hilang seperti di chat.

### 6.5 Modul Jadwal & Absensi Ronda (Tambahan)

**Fitur:**

- Jadwal piket ronda per KK/minggu (dapat dibuat otomatis berbasis rotasi atau diatur manual oleh Pengurus).
- Warga melakukan check-in/absensi saat piket (opsional dengan catatan waktu).
- Riwayat kehadiran per KK untuk evaluasi di rapat RT.
- Fitur tukar jadwal antar warga dengan persetujuan Pengurus.

### 6.6 Modul Peminjaman Inventaris RT (Tambahan)

**Fitur:**

- Daftar inventaris RT yang dapat dipinjam (tenda, kursi, sound system, dll) beserta status ketersediaan.
- Warga mengajukan peminjaman dengan tanggal mulai/selesai.
- Pengurus menyetujui/menolak pengajuan peminjaman.
- Riwayat peminjaman per inventaris dan per warga.

## 7. Alur Pengguna Utama (User Flow Ringkas)

**Alur Warga — Lapor Masalah Lingkungan:** Login → Buka menu Pelaporan → Isi form (kategori, deskripsi, foto, lokasi) → Submit → Menerima notifikasi status saat diproses/selesai oleh Pengurus.

**Alur Bendahara — Catat Iuran:** Login sebagai Pengurus → Buka menu Iuran → Pilih KK → Input pembayaran bulan berjalan → Status otomatis berubah jadi Lunas → Saldo kas ter-update otomatis.

**Alur Warga — Cek Status Iuran:** Login → Buka menu Iuran (tab pribadi) → Melihat status Lunas/Belum Bayar dan riwayat pembayaran.

## 8. Kebutuhan Non-Fungsional

- **Usability:** UI sederhana, ikon dan label jelas, mempertimbangkan warga lintas usia dan tingkat melek digital yang beragam.
- **Keamanan:** Data warga dan kas hanya dapat diubah oleh role yang berwenang; autentikasi wajib untuk seluruh fitur.
- **Reliabilitas:** Data kas dan iuran tidak boleh hilang atau tidak konsisten — gunakan sumber data tunggal (backend/database), hindari penyimpanan lokal sebagai satu-satunya sumber kebenaran untuk data finansial.
- **Performa:** Aplikasi tetap responsif pada perangkat low-end yang umum dipakai warga.
- **Skalabilitas kecil:** Cukup untuk skala satu RT (puluhan–ratusan KK), tidak perlu dirancang untuk skala kota.

## 9. Arsitektur & Teknologi

- **Frontend:** Flutter (Dart) — konsisten dengan stack yang sudah dikuasai (SmartKampus, AquaSense).
- **Backend & Database:** Supabase (PostgreSQL) — mendukung autentikasi, role-based access, dan realtime subscription jika dibutuhkan untuk notifikasi status laporan.
- **State Management:** ValueNotifier/Provider untuk state ringan (tema, sesi login), service layer terpisah untuk data iuran/laporan.
- **Persistensi lokal:** shared\_preferences untuk preferensi ringan (tema, sesi), bukan untuk data finansial.
- **Penyimpanan media:** Supabase Storage untuk foto laporan masalah lingkungan dan bukti pengeluaran kas.

## 10. Model Data (Skema Ringkas)

- **users**: id, nama, role (warga/pengurus), nomor\_rumah, kontak, kontak\_darurat.
- **iuran**: id, user\_id (KK), bulan, tahun, status (lunas/belum), tanggal\_bayar, jumlah.
- **kas\_transaksi**: id, tipe (masuk/keluar), kategori, jumlah, keterangan, bukti\_foto, tanggal, dicatat\_oleh.
- **laporan\_lingkungan**: id, user\_id (pelapor), kategori, deskripsi, foto, status, catatan\_pengurus, created\_at, updated\_at.
- **pengumuman**: id, judul, isi, kategori, dibuat\_oleh, created\_at.
- **jadwal\_ronda** *(tambahan)*: id, user\_id, tanggal, status\_hadir.
- **inventaris** *(tambahan)*: id, nama\_barang, status\_ketersediaan.
- **peminjaman** *(tambahan)*: id, inventaris\_id, user\_id, tanggal\_mulai, tanggal\_selesai, status\_persetujuan.

## 11. Rencana Milestone

**Fase UTS — Pondasi & Modul Dasar**

- Setup project Flutter + Supabase.
- Autentikasi & role (Pengurus/Warga).
- Modul Data Warga (CRUD oleh Pengurus).
- Modul Pelaporan Masalah Lingkungan (end-to-end: submit → status tracking).
- UI layouting dan navigasi utama aplikasi.

**Fase UAS — Modul Prioritas & Penyempurnaan**

- Modul Iuran & Kas RT (pencatatan, status, dashboard saldo).
- Modul Pengumuman RT.
- Validasi form menyeluruh dan feedback UI (loading, error state).
- Persistensi sesi (shared\_preferences) dan service layer final.
- Build & rilis APK untuk pilot ke warga RT 54.

**Fase Lanjutan (di luar semester, opsional)**

- Modul Jadwal & Absensi Ronda.
- Modul Peminjaman Inventaris RT.
- Push notification eksternal.

## 12. Metrik Keberhasilan

- Jumlah KK RT 54 yang terdaftar dan aktif menggunakan aplikasi (pilot).
- Persentase laporan masalah lingkungan yang berstatus "Selesai" dalam waktu wajar.
- Berkurangnya penggunaan grup WhatsApp untuk pengumuman resmi dan laporan masalah (indikator kualitatif dari wawancara pengurus).
- Kesesuaian saldo kas tercatat di aplikasi dengan kas fisik (indikator akurasi modul keuangan).

## 13. Risiko & Mitigasi

| Risiko | Mitigasi |
| --- | --- |
| Warga enggan beralih dari WhatsApp ke aplikasi baru | Libatkan Ketua RT sejak awal sebagai pendorong adopsi; mulai dari modul yang paling terasa manfaatnya (iuran & laporan) |
| Data kas tidak akurat karena human error input manual | Validasi form ketat, riwayat transaksi tidak dapat dihapus (hanya dikoreksi dengan jejak audit) |
| Scope terlalu besar untuk satu semester | Modul Ronda & Peminjaman Inventaris dijadikan fase lanjutan, bukan syarat UAS |
| Pengurus RT kurang familiar dengan aplikasi | Sediakan panduan penggunaan singkat/onboarding sederhana di awal aplikasi |

## 14. Roadmap Lanjutan (Di Luar Scope Saat Ini)

- Integrasi payment gateway untuk pembayaran iuran online.
- Push notification berbasis server untuk pengumuman dan status laporan.
- Perluasan ke RT/RW lain sebagai produk yang dapat direplikasi (multi-tenant).
