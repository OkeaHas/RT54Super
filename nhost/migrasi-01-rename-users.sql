-- ============================================================
--  Migrasi 01 — ganti nama public.users -> public.warga
--  Jalankan SEKALI di Nhost SQL Editor (aman diulang: idempoten).
--
--  KENAPA: Nhost menaruh tabel internalnya di schema `auth`, dan salah
--  satunya bernama `auth.users`. Dua tabel bernama `users` dalam satu
--  database membuat Hasura tidak bisa men-track keduanya sekaligus:
--
--      conflicting definitions in the selection set for 'mutation_root'
--      for field 'update_users_many' defined in [table users in source
--      default, table auth.users in source default]
--
--  Korbannya: halaman Auth -> Users di dashboard Nhost mati (ia membaca
--  auth.users). Nama `users` untuk tabel profil adalah kesalahan penamaan,
--  bukan sesuatu yang bisa diakali. Aturan untuk ke depan: jangan pernah
--  memakai nama yang sama dengan tabel internal auth (users, roles,
--  user_roles, providers, refresh_tokens, ...).
--
--  URUTAN SETELAH INI:
--    1. python nhost/apply-metadata.py --track-auth   (pulihkan dashboard)
--    2. python nhost/apply-metadata.py                (track warga + izin)
-- ============================================================

-- ── 1. Ganti nama tabelnya (FK, view, dan OID ikut otomatis) ──
do $$
begin
  if exists (select 1 from information_schema.tables
             where table_schema = 'public' and table_name = 'users')
     and not exists (select 1 from information_schema.tables
                     where table_schema = 'public' and table_name = 'warga')
  then
    alter table public.users rename to warga;
    raise notice 'public.users -> public.warga';
  else
    raise notice 'tabel public.users tidak ada / sudah berganti nama; lewati';
  end if;
end $$;

-- ── 2. Rapikan nama constraint & index supaya konsisten ───────
-- Nama constraint TIDAK ikut berubah saat tabel diganti nama, dan app
-- memakai on_conflict: warga_pkey. Jadi harus diganti eksplisit.
do $$
begin
  if exists (select 1 from pg_constraint c
             join pg_class t on t.oid = c.conrelid
             join pg_namespace n on n.oid = t.relnamespace
             where n.nspname = 'public' and t.relname = 'warga'
               and c.conname = 'users_pkey')
  then
    alter table public.warga rename constraint users_pkey to warga_pkey;
  end if;

  if exists (select 1 from pg_constraint c
             join pg_class t on t.oid = c.conrelid
             join pg_namespace n on n.oid = t.relnamespace
             where n.nspname = 'public' and t.relname = 'warga'
               and c.conname = 'users_role_check')
  then
    alter table public.warga rename constraint users_role_check to warga_role_check;
  end if;

  if exists (select 1 from pg_class c
             join pg_namespace n on n.oid = c.relnamespace
             where n.nspname = 'public' and c.relname = 'users_nomor_rumah_idx')
  then
    alter index public.users_nomor_rumah_idx rename to warga_nomor_rumah_idx;
  end if;
end $$;

-- ── 3. Trigger profil: badan fungsi masih menulis `public.users` ──
-- Badan plpgsql disimpan sebagai teks, jadi ikut harus diperbarui --
-- ganti nama tabel tidak menyentuh string di dalam fungsi.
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

-- ── 4. Bukti ───────────────────────────────────────────────────
select
  (select count(*) from public.warga)                          as baris_warga,
  (select conname from pg_constraint c join pg_class t on t.oid = c.conrelid
    where t.relname = 'warga' and c.contype = 'p')             as primary_key,
  (select count(*) from pg_constraint c join pg_class t on t.oid = c.conrelid
    where t.relname = 'iuran' and c.conname like '%user_id%')  as fk_iuran;