-- ============================================================
--  RT 54 Super — Skema PostgreSQL (Nhost + Hasura)
--  Idempoten: aman dijalankan ulang di Nhost SQL Editor.
-- ============================================================

-- Daftarkan role `pengurus` ke Nhost Auth (role `user` sudah ada bawaan)
insert into auth.roles (role)
values ('pengurus')
on conflict (role) do nothing;

-- ────────────────────────────────────────────────────────────
--  warga — profil warga, PK = auth.users.id (uid Nhost)
--
--  ⛔ JANGAN pernah menamai tabel ini `users`: Nhost sudah punya
--     `auth.users`, dan dua tabel bernama sama dalam satu database
--     membuat Hasura menolak track keduanya (dashboard Auth mati).
-- ────────────────────────────────────────────────────────────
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

-- ────────────────────────────────────────────────────────────
--  iuran — satu baris per (warga, bulan, tahun)
-- ────────────────────────────────────────────────────────────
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

-- ────────────────────────────────────────────────────────────
--  kas_transaksi — saldo SELALU turunan dari tabel ini
-- ────────────────────────────────────────────────────────────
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

-- ────────────────────────────────────────────────────────────
--  laporan_lingkungan
-- ────────────────────────────────────────────────────────────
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

-- ────────────────────────────────────────────────────────────
--  pengumuman
-- ────────────────────────────────────────────────────────────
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

-- ────────────────────────────────────────────────────────────
--  Fase UAS — jadwal_ronda, inventaris, peminjaman
-- ────────────────────────────────────────────────────────────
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

-- ────────────────────────────────────────────────────────────
--  Trigger updated_at
-- ────────────────────────────────────────────────────────────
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

-- ────────────────────────────────────────────────────────────
--  Baris users otomatis saat warga mendaftar lewat Nhost Auth
-- ────────────────────────────────────────────────────────────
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

-- ────────────────────────────────────────────────────────────
--  View saldo kas — dipakai dashboard
-- ────────────────────────────────────────────────────────────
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