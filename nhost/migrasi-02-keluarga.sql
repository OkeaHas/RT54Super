-- ============================================================
--  RT 54 Super — MIGRASI 02: keluarga (KK) & anggota (NIK)
--  Target : Nhost `wyjrvxvmldgiijzsfvdb` (ap-southeast-1)
--  Cara   : jalankan SETELAH `setup-bersih.sql`.
--  Sifat  : idempoten — boleh dijalankan ulang.
--
--  Kenapa: satu KK (induk) punya banyak orang (NIK). Sebelumnya `public.warga`
--  memaksa satu akun = satu rumah, sehingga anak/istri tidak bisa punya akun
--  sendiri dan iuran satu rumah bisa tercatat dobel.
--
--  Yang TIDAK dilakukan migrasi ini (sengaja):
--   * men-drop kunci lama `iuran_user_bulan_tahun_key` — frontend masih membaca
--     `iuran.user_id`. Kunci baru diaktifkan di migrasi 03 setelah aplikasi
--     diubah. Sampai saat itu `keluarga_id` hanya kolom tambahan.
--
--  Keputusan terkait: lihat ONBOARDING-WARGA.md §11 (2026-12-07)
-- ============================================================

-- ============================================================
--  (1) PEMBUAT KODE UNDANGAN
-- ============================================================
-- Alfabet tanpa karakter rancu (tanpa 0/O, 1/I/L, 2/Z, 5/S) supaya kode bisa
-- dibacakan lewat telepon/grup WA tanpa salah dengar. Bentuk: ABCD-EFGH.
create or replace function public.buat_kode_undangan()
returns text
language plpgsql
volatile
as $$
declare
  alfabet text := '346789ACDEFGHJKMNPQRTUVWXY';
  k       text := '';
  i       int;
begin
  for i in 1..8 loop
    k := k || substr(alfabet, 1 + floor(random() * length(alfabet))::int, 1);
  end loop;
  return substr(k, 1, 4) || '-' || substr(k, 5, 4);
end;
$$;

-- ============================================================
--  (2) KELUARGA — induk (satu KK, satu rumah)
-- ============================================================
create table if not exists public.keluarga (
  id               uuid primary key default gen_random_uuid(),
  nomor_kk         text unique,          -- 16 digit; `unique` mengizinkan banyak NULL
  nomor_rumah      text unique,          -- mis. 'A-07'
  nama_kepala      text        not null default '',
  kode_undangan    text unique,          -- dibagikan pengurus ke keluarga ini
  kode_kedaluwarsa timestamptz,
  catatan          text,
  created_at       timestamptz not null default now()
);

create index if not exists keluarga_kode_idx on public.keluarga (kode_undangan);

-- Kode undangan dibuat di sisi database, bukan di aplikasi:
--  * pengurus menambah rumah → kode terbit sendiri (insert tanpa kode);
--  * pengurus menekan "Kode baru" → kolom di-set NULL → kode baru terbit.
-- Satu tempat saja yang tahu bentuk kode, jadi tidak ada versi berbeda-beda.
create or replace function public.isi_kode_undangan()
returns trigger
language plpgsql
as $$
begin
  if new.kode_undangan is null then
    new.kode_undangan := public.buat_kode_undangan();
  end if;
  if new.kode_kedaluwarsa is null then
    new.kode_kedaluwarsa := now() + interval '90 days';
  end if;
  return new;
end $$;

drop trigger if exists trg_keluarga_kode_ins on public.keluarga;
create trigger trg_keluarga_kode_ins
  before insert on public.keluarga
  for each row execute function public.isi_kode_undangan();

drop trigger if exists trg_keluarga_kode_upd on public.keluarga;
create trigger trg_keluarga_kode_upd
  before update on public.keluarga
  for each row
  when (new.kode_undangan is null)
  execute function public.isi_kode_undangan();

-- ============================================================
--  (3) ANGGOTA — individu di dalam satu KK
-- ============================================================
create table if not exists public.anggota (
  id           uuid primary key default gen_random_uuid(),
  keluarga_id  uuid not null references public.keluarga (id) on delete cascade,
  nik          text unique,              -- 16 digit; NULL selama belum diisi pengurus
  nama         text not null default '',
  hubungan     text not null default 'lain',
  tanggal_lahir date,
  akun_user_id uuid unique references public.warga (id) on delete set null,
  created_at   timestamptz not null default now(),
  constraint anggota_hubungan_check
    check (hubungan in ('kepala', 'istri', 'anak', 'lain'))
);

create index if not exists anggota_keluarga_idx on public.anggota (keluarga_id);
create index if not exists anggota_nik_idx      on public.anggota (nik);

-- ============================================================
--  (4) WARGA (akun) — menempel ke satu anggota
-- ============================================================
alter table public.warga add column if not exists anggota_id uuid
  references public.anggota (id) on delete set null;
alter table public.warga add column if not exists keluarga_id uuid
  references public.keluarga (id) on delete set null;
alter table public.warga add column if not exists status_akun text not null default 'aktif';

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'warga_status_akun_check'
  ) then
    alter table public.warga
      add constraint warga_status_akun_check
      check (status_akun in ('belum_aktif', 'aktif', 'diblokir'));
  end if;
end $$;

create index if not exists warga_keluarga_idx on public.warga (keluarga_id);
create index if not exists warga_anggota_idx  on public.warga (anggota_id);
create index if not exists warga_status_idx   on public.warga (status_akun);

-- ============================================================
--  (5) IURAN — pemilik tagihan pindah ke keluarga
-- ============================================================
alter table public.iuran add column if not exists keluarga_id uuid
  references public.keluarga (id) on delete cascade;
alter table public.iuran add column if not exists dibayar_oleh uuid
  references public.warga (id) on delete set null;

create index if not exists iuran_keluarga_idx on public.iuran (keluarga_id);

-- ============================================================
--  (6) BACKFILL — bawa 3 akun yang sudah ada ke struktur baru
-- ============================================================
-- Setiap akun lama dianggap kepala keluarga sementara (nomor KK & rumah diambil
-- dari data yang sudah diisi). Nanti pengurus melengkapi istri/anak.
do $$
declare
  r          record;
  v_keluarga uuid;
  v_anggota  uuid;
begin
  for r in
    -- HANYA akun yang sudah punya data rumah/KK (tiga akun lama dari setup).
    -- Akun warga baru sengaja DILEWATI: statusnya harus tetap `belum_aktif`
    -- sampai ia memasukkan kode undangan rumahnya (lihat migrasi 03). Tanpa
    -- syarat ini, setiap kali migrasi 02 dijalankan ulang, semua akun baru
    -- ikut "diaktifkan" + diberi rumah palsu dan alur aktivasi jadi mati.
    select id, nama, nomor_rumah, nomor_kk from public.warga
     where nullif(coalesce(nomor_rumah, ''), '') is not null
        or nullif(coalesce(nomor_kk, ''), '') is not null
     order by created_at
  loop
    select k.id into v_keluarga
      from public.keluarga k
     where (nullif(r.nomor_kk, '') is not null and k.nomor_kk = r.nomor_kk)
        or (nullif(r.nomor_rumah, '') is not null and k.nomor_rumah = r.nomor_rumah)
     limit 1;

    if v_keluarga is null then
      insert into public.keluarga
        (nomor_kk, nomor_rumah, nama_kepala, kode_undangan, kode_kedaluwarsa)
      values
        (nullif(r.nomor_kk, ''), nullif(r.nomor_rumah, ''), r.nama,
         public.buat_kode_undangan(), now() + interval '90 days')
      returning id into v_keluarga;
    end if;

    select a.id into v_anggota
      from public.anggota a where a.akun_user_id = r.id limit 1;

    if v_anggota is null then
      insert into public.anggota (keluarga_id, nama, hubungan, akun_user_id)
      values (v_keluarga, r.nama, 'kepala', r.id)
      returning id into v_anggota;
    end if;

    update public.warga
       set keluarga_id = v_keluarga,
           anggota_id  = v_anggota,
           status_akun = 'aktif'
     where id = r.id;
  end loop;
end $$;

-- iuran lama: pemilik = keluarga si pembayar; pencatat tetap `user_id`
update public.iuran i
   set keluarga_id = w.keluarga_id,
       dibayar_oleh = w.id
  from public.warga w
 where w.id = i.user_id
   and i.keluarga_id is null;

-- ============================================================
--  (7) RINGKASAN — harus 3 keluarga, 3 anggota setelah backfill
-- ============================================================
select 'keluarga'  as objek, count(*) as baris from public.keluarga
union all select 'anggota',            count(*) from public.anggota
union all select 'warga terhubung KK', count(*) from public.warga where keluarga_id is not null
union all select 'iuran ber-keluarga', count(*) from public.iuran  where keluarga_id is not null
union all select 'kode undangan',      count(*) from public.keluarga where kode_undangan is not null;
