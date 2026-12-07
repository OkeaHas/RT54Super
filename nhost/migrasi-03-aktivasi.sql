-- ============================================================
--  RT 54 Super — MIGRASI 03: aktivasi warga lewat kode undangan
--  Target : Nhost `wyjrvxvmldgiijzsfvdb` (ap-southeast-1)
--  Cara   : jalankan SETELAH migrasi 02.
--  Sifat  : idempoten — boleh dijalankan ulang.
--
--  Alur: warga daftar (email + sandi) → akunnya `belum_aktif` → ia memasukkan
--  kode undangan rumahnya + NIK → baris masuk ke `public.klaim` → trigger di
--  bawah memvalidasi DI SERVER (kode ada? belum kedaluwarsa? NIK 16 angka? belum
--  dipakai orang lain?) → kalau lolos, akunnya ditautkan ke keluarga + diaktifkan.
--
--  Kenapa barisnya tetap tersimpan walau gagal: aplikasi membaca `status` dan
--  `pesan` dari baris yang baru dibuat. Insert tidak pernah "meledak" dengan
--  galat mentah, dan percobaan gagal ikut tercatat → bisa dipakai membatasi
--  tebak-tebakan kode.
-- ============================================================

-- Akun baru mulai dari belum aktif. Tiga akun lama sudah diset 'aktif' oleh
-- migrasi 02, jadi tidak terkena perubahan default ini.
alter table public.warga alter column status_akun set default 'belum_aktif';

-- ============================================================
--  (1) TABEL KLAIM — satu baris per percobaan aktivasi
-- ============================================================
create table if not exists public.klaim (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.warga (id) on delete cascade,
  kode       text not null,
  nama       text,
  nik        text,
  status     text not null default 'menunggu',
  pesan      text,
  created_at timestamptz not null default now(),
  constraint klaim_status_check check (status in ('menunggu', 'aktif', 'gagal'))
);

create index if not exists klaim_user_idx   on public.klaim (user_id, created_at desc);
create index if not exists klaim_status_idx on public.klaim (status);

-- ============================================================
--  (2) NORMALISASI KODE
-- ============================================================
-- Kode ditulis 'ABCD-EFGH'. Warga sering mengetik tanpa strip, huruf kecil,
-- atau dengan spasi. Semua bentuk itu diterima.
create or replace function public.kode_normal(teks text)
returns text
language sql
immutable
as $$
  select replace(replace(upper(coalesce(teks, '')), '-', ''), ' ', '');
$$;

-- ============================================================
--  (3) PROSES KLAIM — jantung fitur ini
-- ============================================================
create or replace function public.proses_klaim()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_gagal    int;
  v_keluarga public.keluarga%rowtype;
  v_anggota  public.anggota%rowtype;
  v_warga    public.warga%rowtype;
  v_kode     text := public.kode_normal(new.kode);
  v_nik      text := nullif(regexp_replace(coalesce(new.nik, ''), '\D', '', 'g'), '');
  v_nama     text;
begin
  select * into v_warga from public.warga w where w.id = new.user_id;
  if v_warga.id is null then
    new.status := 'gagal';
    new.pesan  := 'Akun tidak dikenali. Coba keluar lalu masuk lagi.';
    return new;
  end if;

  if v_warga.status_akun = 'aktif' then
    new.status := 'aktif';
    new.pesan  := 'Akun ini sudah aktif.';
    return new;
  end if;

  -- 5 percobaan gagal dalam 10 menit → jeda. Kode undangan hanya 8 karakter,
  -- jadi tanpa ini ia bisa ditebak berulang.
  select count(*) into v_gagal
    from public.klaim k
   where k.user_id = new.user_id
     and k.status = 'gagal'
     and k.created_at > now() - interval '10 minutes';
  if v_gagal >= 5 then
    new.status := 'gagal';
    new.pesan  := 'Terlalu banyak percobaan. Tunggu 10 menit, '
               || 'atau minta kode baru ke pengurus.';
    return new;
  end if;

  select * into v_keluarga
    from public.keluarga k
   where public.kode_normal(k.kode_undangan) = v_kode
     and (k.kode_kedaluwarsa is null or k.kode_kedaluwarsa > now())
   limit 1;

  if v_keluarga.id is null then
    new.status := 'gagal';
    new.pesan  := 'Kode undangan tidak dikenali atau sudah kedaluwarsa. '
               || 'Minta kode terbaru ke pengurus RT.';
    return new;
  end if;

  if v_nik is not null then
    if length(v_nik) <> 16 then
      new.status := 'gagal';
      new.pesan  := 'NIK harus 16 angka.';
      return new;
    end if;

    select * into v_anggota from public.anggota a where a.nik = v_nik limit 1;

    if v_anggota.id is not null and v_anggota.akun_user_id is not null
       and v_anggota.akun_user_id <> new.user_id then
      new.status := 'gagal';
      new.pesan  := 'NIK ini sudah dipakai akun lain. Hubungi pengurus RT.';
      return new;
    end if;

    if v_anggota.id is not null and v_anggota.keluarga_id <> v_keluarga.id then
      new.status := 'gagal';
      new.pesan  := 'NIK ini terdaftar di rumah lain. Hubungi pengurus RT.';
      return new;
    end if;
  end if;

  v_nama := coalesce(nullif(trim(coalesce(new.nama, '')), ''), v_warga.nama);

  if v_anggota.id is null then
    insert into public.anggota (keluarga_id, nik, nama, hubungan, akun_user_id)
    values (v_keluarga.id, v_nik, v_nama, 'lain', new.user_id)
    returning * into v_anggota;
  else
    update public.anggota a
       set akun_user_id = new.user_id,
           nama         = coalesce(nullif(trim(coalesce(new.nama, '')), ''), a.nama)
     where a.id = v_anggota.id
     returning * into v_anggota;
  end if;

  update public.warga w
     set anggota_id  = v_anggota.id,
         keluarga_id = v_keluarga.id,
         status_akun = 'aktif',
         nama        = coalesce(nullif(w.nama, ''), v_nama),
         nomor_rumah = coalesce(nullif(v_keluarga.nomor_rumah, ''), w.nomor_rumah),
         nomor_kk    = coalesce(v_keluarga.nomor_kk, w.nomor_kk)
   where w.id = new.user_id;

  -- Naikkan peran Auth dari `pending` ke `user` kalau project memakai role itu.
  -- Kalau tidak, baris ini tidak melakukan apa-apa (aman).
  update auth.users u
     set default_role = 'user'
   where u.id = new.user_id and u.default_role = 'pending';

  insert into auth.user_roles (id, created_at, user_id, role)
  select gen_random_uuid(), now(), new.user_id, 'user'
   where not exists (
     select 1 from auth.user_roles r
      where r.user_id = new.user_id and r.role = 'user'
   );

  new.status := 'aktif';
  new.pesan  := 'Akun aktif. Kamu terhubung ke rumah '
             || coalesce(nullif(v_keluarga.nomor_rumah, ''), '(nomor belum diisi)') || '.';
  return new;
end;
$$;

drop trigger if exists trg_klaim on public.klaim;
create trigger trg_klaim
  before insert on public.klaim
  for each row execute function public.proses_klaim();

-- ============================================================
--  (4) INGATAN: `klaim` ditulis HANYA lewat aplikasi
-- ============================================================
-- Trigger di atas berjalan sebagai pemilik fungsi (security definer), jadi ia
-- boleh menulis ke `public.anggota/warga` dan `auth.*` meskipun pemanggilnya
-- hanya role `user`. Karena itu izin Hasura untuk `klaim` cukup:
--   role `user`   : insert (kolom kode,nama,nik; user_id diisi otomatis dari JWT)
--                   + select (hanya baris sendiri, untuk membaca status/pesan)
--   role `pengurus`: select (melihat riwayat percobaan aktivasi)
-- Kolom `user_id` diisi Hasura lewat `set: X-Hasura-User-Id`, jadi warga tidak
-- bisa mengaku sebagai orang lain. Lihat nhost/apply-metadata.py.

-- ============================================================
--  (5) RINGKASAN
-- ============================================================
select 'klaim'            as objek, count(*) as baris from public.klaim
union all select 'keluarga',           count(*) from public.keluarga
union all select 'anggota',            count(*) from public.anggota
union all select 'warga aktif',        count(*) from public.warga where status_akun = 'aktif'
union all select 'warga belum aktif',  count(*) from public.warga where status_akun <> 'aktif';
