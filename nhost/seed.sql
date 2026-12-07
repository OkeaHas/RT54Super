-- ============================================================
--  RT 54 Super — Data contoh (seed) untuk demo & uji dashboard
--  Jalankan SETELAH `schema.sql` berhasil.
--  Idempoten: setiap blok dijaga `where not exists`, aman diulang.
-- ============================================================
--
--  PRASYARAT: buat dulu beberapa akun lewat Console → Auth → Users → Add user
--  (mis. 1 bendahara + 3 warga, email bebas, password bebas). Trigger
--  `trg_auth_user_profil` akan otomatis membuat baris `public.warga` untuk
--  masing-masing. Setelah itu jalankan blok di bawah.
--
--  Untuk menjadikan si bendahara sebagai pengurus:
--    Console → Auth → Users → user itu → Default Role = pengurus
--    update public.warga set role = 'pengurus',
--                            nama = 'Bendahara RT 54',
--                            nomor_rumah = 'R-00'
--     where id = '<uuid-user-itu>';
-- ============================================================

-- ── 1. Pengumuman ───────────────────────────────────────────
insert into public.pengumuman (judul, isi, kategori, dibuat_oleh)
select v.judul, v.isi, v.kategori, v.dibuat_oleh
from (values
  ('Kerja bakti Minggu pagi',
   'Kerja bakti serentak membersihkan saluran air dan gang utama. '
   || 'Titik kumpul di depan pos ronda pukul 07.00. Bawa alat seadanya.',
   'penting', 'Pengurus RT 54'),
  ('Jadwal ronda bulan ini',
   'Jadwal ronda sudah diperbarui. Silakan cek menu Ronda untuk giliran '
   || 'masing-masing KK. Tukar jadwal harap konfirmasi ke koordinator.',
   'umum', 'Pengurus RT 54'),
  ('Iuran bulan ini sudah dibuka',
   'Pembayaran iuran dapat disetorkan ke bendahara atau transfer. '
   || 'Riwayat pembayaran bisa dilihat di menu Iuran.',
   'umum', 'Bendahara RT 54')
) as v(judul, isi, kategori, dibuat_oleh)
where not exists (select 1 from public.pengumuman);

-- ── 2. Inventaris ───────────────────────────────────────────
insert into public.inventaris (nama_barang, jumlah, status_ketersediaan)
select v.nama_barang, v.jumlah, v.status_ketersediaan
from (values
  ('Tenda terpal 4x6', 2, 'tersedia'),
  ('Kursi plastik', 40, 'tersedia'),
  ('Meja lipat', 6, 'tersedia'),
  ('Sound system portable', 1, 'dipinjam'),
  ('Genset 1000W', 1, 'tersedia')
) as v(nama_barang, jumlah, status_ketersediaan)
where not exists (select 1 from public.inventaris);

-- ── 3. Iuran tahun berjalan untuk setiap akun ───────────────
-- Jan–Jul lunas, Agu belum, Sep–Okt menunggak. Jumlah 50.000/bulan.
insert into public.iuran (user_id, bulan, tahun, status, tanggal_bayar, jumlah, dicatat_oleh)
select
  u.id,
  b.bulan,
  extract(year from current_date)::int,
  case when b.bulan <= 7 then 'lunas'
       when b.bulan = 8 then 'belum'
       else 'menunggak' end,
  case when b.bulan <= 7
       then (make_date(extract(year from current_date)::int, b.bulan, 10)
             + time '09:00') at time zone 'Asia/Makassar' end,
  50000,
  'Bendahara RT 54'
from public.warga u
cross join generate_series(1, 10) as b(bulan)
on conflict on constraint iuran_user_bulan_tahun_key do nothing;

-- ── 4. Kas masuk — cerminan iuran yang sudah lunas ──────────
insert into public.kas_transaksi (tipe, kategori, jumlah, keterangan, tanggal, dicatat_oleh)
select
  'masuk',
  'iuran',
  i.jumlah,
  'Iuran ' || i.bulan || '/' || i.tahun || ' — ' || coalesce(u.nama, 'warga'),
  i.tanggal_bayar,
  'Bendahara RT 54'
from public.iuran i
join public.warga u on u.id = i.user_id
where i.status = 'lunas'
  and not exists (select 1 from public.kas_transaksi);

-- ── 5. Kas keluar — biar saldo tidak sekadar menumpuk ───────
insert into public.kas_transaksi (tipe, kategori, jumlah, keterangan, tanggal, dicatat_oleh)
select v.tipe, v.kategori, v.jumlah, v.keterangan, v.tanggal, v.dicatat_oleh
from (values
  ('keluar', 'kebersihan', 150000, 'Honor petugas sampah bulan lalu',
   timestamptz '2026-06-05 09:00:00+08', 'Bendahara RT 54'),
  ('keluar', 'perbaikan', 250000, 'Perbaikan lampu gang RT',
   timestamptz '2026-07-18 16:30:00+08', 'Bendahara RT 54'),
  ('keluar', 'konsumsi', 180000, 'Konsumsi kerja bakti',
   timestamptz '2026-08-02 07:30:00+08', 'Bendahara RT 54')
) as v(tipe, kategori, jumlah, keterangan, tanggal, dicatat_oleh)
where not exists (select 1 from public.kas_transaksi where tipe = 'keluar');

-- ── 6. Laporan lingkungan contoh ────────────────────────────
insert into public.laporan_lingkungan (user_id, kategori, deskripsi, lokasi, status, catatan_pengurus)
select u.id, v.kategori, v.deskripsi, v.lokasi, v.status, v.catatan
from (select id from public.warga order by created_at limit 3) u
cross join (values
  ('penerangan', 'Lampu gang depan blok C mati sejak tiga malam lalu.',
   'Gang C, depan pos ronda', 'diproses', 'Sudah dikoordinasikan dengan petugas.'),
  ('sampah', 'Tumpukan sampah di ujung gang belum diangkut seminggu.',
   'Ujung Gang D', 'dilaporkan', null),
  ('jalan', 'Paving depan rumah berlubang, berbahaya saat hujan.',
   'Depan blok A no. 3', 'selesai', 'Sudah diperbaiki kerja bakti Minggu lalu.')
) as v(kategori, deskripsi, lokasi, status, catatan)
where not exists (select 1 from public.laporan_lingkungan);

-- ── 7. Ringkasan hasil seed ─────────────────────────────────
select 'warga'             as objek, count(*) as baris from public.warga
union all select 'iuran',              count(*) from public.iuran
union all select 'kas_transaksi',      count(*) from public.kas_transaksi
union all select 'pengumuman',         count(*) from public.pengumuman
union all select 'laporan_lingkungan', count(*) from public.laporan_lingkungan
union all select 'inventaris',         count(*) from public.inventaris
union all select 'saldo_kas',          saldo from public.v_saldo_kas;
