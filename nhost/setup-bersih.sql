-- ============================================================
--  RT 54 Super — SETUP DATABASE BERSIH
--  Target : Nhost `wyjrvxvmldgiijzsfvdb` (ap-southeast-1)
--  Cara   : buka SQL Editor Nhost → paste SELURUH file ini → Run.
--  Sifat  : idempoten — boleh dijalankan ulang tanpa menggandakan baris.
--
--  Isi 3 akun (password sama untuk semuanya, GANTI nanti di Console):
--    dev@rt54.id     →  DEV         (pengurus / admin)
--    kelapa@rt54.id  →  KELAPA RT54 (pengurus / bendahara)
--    warga@rt54.id   →  WARGA RT54  (warga biasa; role Auth = `user`)
--    password        →  Rt54Super#2026
--
--  Kalau blok (3) gagal karena `crypt`/`gen_salt` tidak ada, buat 3 akun itu
--  manual di Console → Authentication → Users → Add user (email sama persis,
--  password bebas), lalu jalankan file ini lagi — blok (3) akan melewati akun
--  yang sudah ada dan lanjut ke profil + data contoh.
-- ============================================================

create extension if not exists pgcrypto;

-- ============================================================
--  (1) SKEMA — schema `public`
-- ============================================================

-- Daftarkan role `pengurus` ke Nhost Auth (role `user` sudah ada bawaan)
insert into auth.roles (role)
values ('pengurus')
on conflict (role) do nothing;

-- warga — profil warga, PK = auth.users.id (uid Nhost)
-- ⛔ jangan pernah dinamai `users`: bentrok dengan auth.users, Hasura menolak
--    track keduanya dan dashboard Auth mati.
create table if not exists public.warga (
  id             uuid primary key references auth.users (id) on delete cascade,
  nama           text        not null default '',
  role           text        not null default 'warga',
  nomor_rumah    text        not null default '',
  nomor_kk       text,
  kontak         text,
  kontak_darurat text,
  verified       boolean     not null default false,
  created_at     timestamptz not null default now(),
  constraint warga_role_check check (role in ('warga', 'pengurus'))
);

create index if not exists warga_nomor_rumah_idx on public.warga (nomor_rumah);

create table if not exists public.iuran (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid        not null references public.warga (id) on delete cascade,
  bulan         integer     not null,
  tahun         integer     not null,
  status        text        not null default 'belum',
  tanggal_bayar timestamptz,
  jumlah        integer     not null default 50000,
  dicatat_oleh  text,
  constraint iuran_bulan_check  check (bulan between 1 and 12),
  constraint iuran_status_check check (status in ('lunas', 'belum', 'menunggak')),
  constraint iuran_user_bulan_tahun_key unique (user_id, bulan, tahun)
);

create index if not exists iuran_user_idx    on public.iuran (user_id);
create index if not exists iuran_periode_idx on public.iuran (tahun desc, bulan desc);

create table if not exists public.kas_transaksi (
  id           uuid primary key default gen_random_uuid(),
  tipe         text        not null,
  kategori     text        not null default 'iuran',
  jumlah       integer     not null,
  keterangan   text,
  bukti_foto   text,
  tanggal      timestamptz not null default now(),
  dicatat_oleh text,
  constraint kas_tipe_check   check (tipe in ('masuk', 'keluar')),
  constraint kas_jumlah_check check (jumlah > 0)
);

create index if not exists kas_tanggal_idx on public.kas_transaksi (tanggal desc);

create table if not exists public.laporan_lingkungan (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid        not null references public.warga (id) on delete cascade,
  kategori         text        not null default 'umum',
  deskripsi        text        not null default '',
  foto             text,
  lokasi           text,
  status           text        not null default 'dilaporkan',
  catatan_pengurus text,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  constraint laporan_status_check check (status in ('dilaporkan', 'diproses', 'selesai'))
);

create index if not exists laporan_user_idx   on public.laporan_lingkungan (user_id);
create index if not exists laporan_status_idx on public.laporan_lingkungan (status);

create table if not exists public.pengumuman (
  id          uuid primary key default gen_random_uuid(),
  judul       text        not null default '',
  isi         text        not null default '',
  kategori    text        not null default 'umum',
  dibuat_oleh text,
  created_at  timestamptz not null default now(),
  constraint pengumuman_kategori_check check (kategori in ('penting', 'umum'))
);

create index if not exists pengumuman_created_idx on public.pengumuman (created_at desc);

create table if not exists public.jadwal_ronda (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid        not null references public.warga (id) on delete cascade,
  tanggal      date        not null,
  shift        text        not null default 'malam',
  status_hadir text,
  constraint ronda_shift_check check (shift in ('sore', 'malam', 'subuh'))
);

create index if not exists ronda_tanggal_idx on public.jadwal_ronda (tanggal desc);

create table if not exists public.inventaris (
  id                  uuid primary key default gen_random_uuid(),
  nama_barang         text    not null default '',
  jumlah              integer not null default 1,
  status_ketersediaan text    not null default 'tersedia',
  constraint inventaris_status_check check (status_ketersediaan in ('tersedia', 'dipinjam'))
);

create table if not exists public.peminjaman (
  id              uuid primary key default gen_random_uuid(),
  inventaris_id   uuid        not null references public.inventaris (id) on delete cascade,
  user_id         uuid        not null references public.warga (id) on delete cascade,
  tanggal_mulai   date,
  tanggal_selesai date,
  status          text        not null default 'menunggu',
  constraint peminjaman_status_check check (status in ('menunggu', 'disetujui', 'ditolak'))
);

create index if not exists peminjaman_user_idx on public.peminjaman (user_id);

-- trigger updated_at
create or replace function public.sentuh_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_laporan_updated on public.laporan_lingkungan;
create trigger trg_laporan_updated
  before update on public.laporan_lingkungan
  for each row execute function public.sentuh_updated_at();

-- baris profil otomatis setiap kali akun Nhost dibuat
create or replace function public.buat_profil_warga()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.warga (id, nama, role, nomor_rumah)
  values (
    new.id,
    coalesce(new.display_name, split_part(new.email, '@', 1)),
    'warga',
    ''
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists trg_auth_user_profil on auth.users;
create trigger trg_auth_user_profil
  after insert on auth.users
  for each row execute function public.buat_profil_warga();

-- view saldo kas
create or replace view public.v_saldo_kas as
select
  coalesce(sum(case when tipe = 'masuk'  then jumlah end), 0) as total_masuk,
  coalesce(sum(case when tipe = 'keluar' then jumlah end), 0) as total_keluar,
  coalesce(sum(case when tipe = 'masuk'  then jumlah
                    when tipe = 'keluar' then -jumlah end), 0) as saldo
from public.kas_transaksi;

create or replace view public.v_saldo_kas_bulanan as
select
  date_trunc('month', tanggal)::date as periode,
  coalesce(sum(case when tipe = 'masuk'  then jumlah end), 0) as total_masuk,
  coalesce(sum(case when tipe = 'keluar' then jumlah end), 0) as total_keluar,
  coalesce(sum(case when tipe = 'masuk'  then jumlah
                    when tipe = 'keluar' then -jumlah end), 0) as saldo
from public.kas_transaksi
group by 1
order by 1 desc;

-- ============================================================
--  (2) RONDA — jadwal contoh (butuh warga, jadi setelah blok 3)
-- ============================================================
-- (dipindah ke blok 5)

-- ============================================================
--  (3) TIGA AKUN
-- ============================================================
-- Pagar: `auth.users.default_role` punya FK ke `auth.roles(role)`.
-- Kalau role belum terdaftar, seluruh insert akun gagal dengan
-- `violates foreign key constraint "fk_default_role"`.
do $$
begin
  if not exists (select 1 from auth.roles where role = 'pengurus') then
    raise exception 'role `pengurus` belum ada di auth.roles -- jalankan blok (1) dulu';
  end if;
end $$;

insert into auth.users (
  id, created_at, updated_at, disabled, display_name, email,
  password_hash, email_verified, default_role, is_anonymous, locale, metadata
)
select
  gen_random_uuid(), now(), now(), false,
  a.nama, a.email,
  crypt(a.sandi, gen_salt('bf', 10)),
  true, a.peran, false, 'id', '{}'::jsonb
from (values
  -- kolom terakhir = role Nhost Auth, HARUS salah satu isi `auth.roles`
  -- ('user', 'anonymous', 'me', 'pengurus'). Role aplikasi `warga` BUKAN role
  -- Auth -- ia hidup di `public.warga.role`, diisi di blok (4).
  ('dev@rt54.id',    'Rt54Super#2026', 'DEV',         'pengurus'),
  ('kelapa@rt54.id', 'Rt54Super#2026', 'KELAPA RT54', 'pengurus'),
  ('warga@rt54.id',  'Rt54Super#2026', 'WARGA RT54',  'user')
) as a(email, sandi, nama, peran)
where not exists (select 1 from auth.users u where u.email = a.email);

-- daftarkan role tiap akun (dibaca hasura-auth untuk klaim JWT)
insert into auth.user_roles (id, created_at, user_id, role)
select gen_random_uuid(), now(), u.id, u.default_role
from auth.users u
where u.email in ('dev@rt54.id', 'kelapa@rt54.id', 'warga@rt54.id')
  and not exists (
    select 1 from auth.user_roles r
     where r.user_id = u.id and r.role = u.default_role
  );

-- ============================================================
--  (4) PROFIL WARGA — nama, peran aplikasi, rumah, kontak
-- ============================================================
update public.warga w
   set nama           = coalesce(nullif(w.nama, ''), u.display_name),
       verified       = true
  from auth.users u
 where u.id = w.id;

update public.warga w
   set role           = 'pengurus',
       nomor_rumah    = 'R-00',
       nomor_kk       = '6471010101010001',
       kontak         = '0812-5000-0001',
       kontak_darurat = '0812-5000-0002',
       verified       = true
  from auth.users u
 where u.id = w.id and u.email = 'dev@rt54.id';

update public.warga w
   set role           = 'pengurus',
       nomor_rumah    = 'R-01',
       nomor_kk       = '6471010101010002',
       kontak         = '0812-5000-0003',
       kontak_darurat = '0812-5000-0004',
       verified       = true
  from auth.users u
 where u.id = w.id and u.email = 'kelapa@rt54.id';

update public.warga w
   set role           = 'warga',
       nomor_rumah    = 'A-07',
       nomor_kk       = '6471010101010003',
       kontak         = '0812-5000-0005',
       kontak_darurat = '0812-5000-0006',
       verified       = true
  from auth.users u
 where u.id = w.id and u.email = 'warga@rt54.id';

-- ============================================================
--  (5) DATA CONTOH
-- ============================================================

-- pengumuman
insert into public.pengumuman (judul, isi, kategori, dibuat_oleh)
select v.judul, v.isi, v.kategori, v.dibuat_oleh
from (values
  ('Kerja bakti Minggu pagi',
   'Kerja bakti serentak membersihkan saluran air dan gang utama. '
   || 'Titik kumpul di depan pos ronda pukul 07.00. Bawa alat seadanya.',
   'penting', 'KELAPA RT54'),
  ('Jadwal ronda bulan ini',
   'Jadwal ronda sudah diperbarui. Silakan cek menu Ronda untuk giliran '
   || 'masing-masing KK. Tukar jadwal harap konfirmasi ke koordinator.',
   'umum', 'KELAPA RT54'),
  ('Iuran bulan ini sudah dibuka',
   'Pembayaran iuran dapat disetorkan ke bendahara atau transfer. '
   || 'Riwayat pembayaran bisa dilihat di menu Iuran.',
   'umum', 'KELAPA RT54')
) as v(judul, isi, kategori, dibuat_oleh)
where not exists (select 1 from public.pengumuman);

-- inventaris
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

-- iuran: DEV lunas 1-10, KELAPA lunas 1-9 +10 belum,
--        WARGA lunas 1-6 + 7-8 menunggak + 9-10 belum
insert into public.iuran (user_id, bulan, tahun, status, tanggal_bayar, jumlah, dicatat_oleh)
select
  w.id,
  b.bulan,
  extract(year from current_date)::int,
  case
    when w.nomor_rumah = 'A-07' and b.bulan <= 6 then 'lunas'
    when w.nomor_rumah = 'A-07' and b.bulan <= 8 then 'menunggak'
    when w.nomor_rumah = 'R-01' and b.bulan <= 9 then 'lunas'
    when w.nomor_rumah = 'R-00'                   then 'lunas'
    else 'belum'
  end,
  case
    when (w.nomor_rumah = 'A-07' and b.bulan <= 6)
      or (w.nomor_rumah = 'R-01' and b.bulan <= 9)
      or  w.nomor_rumah = 'R-00'
    then (make_date(extract(year from current_date)::int, b.bulan, 10)
          + time '09:00') at time zone 'Asia/Makassar'
  end,
  50000,
  'KELAPA RT54'
from public.warga w
cross join generate_series(1, 10) as b(bulan)
where w.nomor_rumah in ('R-00', 'R-01', 'A-07')
on conflict on constraint iuran_user_bulan_tahun_key do nothing;

-- kas masuk = cerminan iuran lunas (dijaga agar tidak dobel)
insert into public.kas_transaksi (tipe, kategori, jumlah, keterangan, tanggal, dicatat_oleh)
select
  'masuk', 'iuran', i.jumlah,
  'Iuran ' || i.bulan || '/' || i.tahun || ' — ' || coalesce(w.nama, 'warga'),
  i.tanggal_bayar, 'KELAPA RT54'
from public.iuran i
join public.warga w on w.id = i.user_id
where i.status = 'lunas'
  and not exists (
    select 1 from public.kas_transaksi k
     where k.tipe = 'masuk'
       and k.keterangan = 'Iuran ' || i.bulan || '/' || i.tahun
                         || ' — ' || coalesce(w.nama, 'warga')
  );

-- kas keluar
insert into public.kas_transaksi (tipe, kategori, jumlah, keterangan, tanggal, dicatat_oleh)
select v.tipe, v.kategori, v.jumlah, v.keterangan, v.tanggal, v.dicatat_oleh
from (values
  ('keluar', 'kebersihan', 150000, 'Honor petugas sampah bulan lalu',
   timestamptz '2026-06-05 09:00:00+08', 'KELAPA RT54'),
  ('keluar', 'perbaikan', 250000, 'Perbaikan lampu gang RT',
   timestamptz '2026-07-18 16:30:00+08', 'KELAPA RT54'),
  ('keluar', 'konsumsi', 180000, 'Konsumsi kerja bakti',
   timestamptz '2026-08-02 07:30:00+08', 'KELAPA RT54')
) as v(tipe, kategori, jumlah, keterangan, tanggal, dicatat_oleh)
where not exists (select 1 from public.kas_transaksi where tipe = 'keluar');

-- laporan lingkungan dari WARGA RT54
insert into public.laporan_lingkungan (user_id, kategori, deskripsi, lokasi, status, catatan_pengurus)
select w.id, v.kategori, v.deskripsi, v.lokasi, v.status, v.catatan
from public.warga w
cross join (values
  ('penerangan', 'Lampu gang depan blok A mati sejak tiga malam lalu.',
   'Gang A, depan pos ronda', 'diproses', 'Sudah dikoordinasikan dengan petugas.'),
  ('sampah', 'Tumpukan sampah di ujung gang belum diangkut seminggu.',
   'Ujung Gang A', 'dilaporkan', null),
  ('jalan', 'Paving depan rumah berlubang, berbahaya saat hujan.',
   'Depan blok A no. 7', 'selesai', 'Sudah diperbaiki kerja bakti Minggu lalu.')
) as v(kategori, deskripsi, lokasi, status, catatan)
where w.nomor_rumah = 'A-07'
  and not exists (select 1 from public.laporan_lingkungan);

-- jadwal ronda — 3 warga, 6 giliran ke depan
insert into public.jadwal_ronda (user_id, tanggal, shift, status_hadir)
select w.id, (current_date + g.hari)::date,
       case when g.hari % 2 = 0 then 'malam' else 'sore' end, null
from public.warga w
cross join generate_series(1, 2) as g(hari)
where w.nomor_rumah in ('R-00', 'R-01', 'A-07')
  and not exists (select 1 from public.jadwal_ronda);

-- ============================================================
--  (6) RINGKASAN — harusnya 3 warga, 30 iuran
-- ============================================================
select 'warga'              as objek, count(*) as baris from public.warga
union all select 'akun auth',           count(*) from auth.users
union all select 'role auth',           count(*) from auth.roles
union all select 'iuran',               count(*) from public.iuran
union all select 'kas_transaksi',       count(*) from public.kas_transaksi
union all select 'pengumuman',          count(*) from public.pengumuman
union all select 'laporan_lingkungan',  count(*) from public.laporan_lingkungan
union all select 'inventaris',          count(*) from public.inventaris
union all select 'jadwal_ronda',        count(*) from public.jadwal_ronda
union all select 'saldo_kas',           saldo from public.v_saldo_kas;