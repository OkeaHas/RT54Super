import 'package:flutter/material.dart';

class AppDummy {
  AppDummy._();

  static const greeting = 'Halo, selamat malam';
  static const nama = 'Budi Santoso';
  static const rumah = 'No. 12';

  static const grid = [
    (Icons.campaign_outlined, 'Lapor Masalah', 'Lampu, got, sampah'),
    (Icons.payments_outlined, 'Iuran Saya', 'Lunas / belum'),
    (Icons.notifications_none, 'Pengumuman', '3 belum dibaca'),
    (Icons.nightlight_outlined, 'Jadwal Ronda', 'Minggu ini'),
    (Icons.cleaning_services_outlined, 'Kerja Bakti', 'Sabtu'),
    (Icons.handshake_outlined, 'Pinjam Barang', 'Tenda, kursi'),
  ];

  static const announcements = [
    (
      'Kerja bakti Minggu 07.00',
      'Penting',
      'Warga no. rumah 5–25 ikut kerja bakti got sabtu…',
      '2 hari lalu',
    ),
    (
      'Jadwal ronda bulan depan',
      'Umum',
      'Rotasi ronda November sudah terbit. Cek jadwal shift Anda…',
      '4 hari lalu',
    ),
    (
      'Iuran November dibuka',
      'Penting',
      'Iuran bulan November sudah bisa dibayar ke bendahara…',
      '1 minggu lalu',
    ),
  ];

  static const iuran = [
    (9, 2026, 'LUNAS', 50000),
    (8, 2026, 'LUNAS', 50000),
    (7, 2026, 'LUNAS', 50000),
    (6, 2026, 'LUNAS', 50000),
  ];

  static const tunggakan = [
    (10, 2026, 'NUNGGAK', 50000),
  ];

  static const laporanSemua = [
    ('Lampu jalan mati', 'Budi S. · No. 12', '#L-102', 'DIPROSES', '3 hari lalu'),
    ('Sampah menumpuk', 'Rina W. · No. 21', '#L-101', 'SELESAI', '1 minggu lalu'),
    ('Got mampet', 'Agus P. · No. 33', '#L-100', 'DILAPORKAN', '2 minggu lalu'),
  ];

  static const kekk = [
    ('0592', 'Budi Santoso', 12, 'LUNAS'),
    ('0593', 'Rina Wijaya', 21, 'BELUM'),
    ('0594', 'Agus Purnomo', 33, 'NUNGGAK'),
    ('0595', 'Dewi Lestari', 5, 'LUNAS'),
    ('0596', 'Hendra Gunawan', 8, 'LUNAS'),
  ];

  static const kkTerdaftar = 52;

  static const laporanSaya = [
    ('Lampu jalan mati', '#L-102', 'DIPROSES', '3 hari lalu'),
    ('Sampah menumpuk', '#L-098', 'SELESAI', '1 minggu lalu'),
  ];

  static const ringkasan = (1850000, -620000, 4250000);

  /// (tanggal, shift, nama petugas, nomor rumah, status hadir).
  static const ronda = [
    ('Sen, 07 Des 2026', 'sore', 'WARGA RT54', 'A-07', null),
    ('Sel, 08 Des 2026', 'malam', 'Budi Santoso', 'No. 12', null),
    ('Rab, 09 Des 2026', 'malam', 'Rina Wijaya', 'No. 21', 'hadir'),
  ];

  /// (nama barang, jumlah, status ketersediaan).
  static const barang = [
    ('Genset 1000W', 1, 'tersedia'),
    ('Kursi plastik', 40, 'tersedia'),
    ('Meja lipat', 6, 'tersedia'),
    ('Sound system portable', 1, 'dipinjam'),
    ('Tenda terpal 4x6', 2, 'tersedia'),
  ];

  /// (id, barang, pemohon, status).
  static const pinjamSaya = [
    ('P-01', 'Tenda terpal 4x6', 'Budi Santoso · No. 12', 'menunggu'),
    ('P-02', 'Kursi plastik', 'Budi Santoso · No. 12', 'disetujui'),
  ];

  static const pinjamSemua = [
    ('P-03', 'Sound system portable', 'Rina Wijaya · No. 21', 'disetujui'),
    ('P-01', 'Tenda terpal 4x6', 'Budi Santoso · No. 12', 'menunggu'),
  ];
}
