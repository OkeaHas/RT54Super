#!/usr/bin/env python3
"""RT 54 Super -- pasang metadata Hasura sekali jalan.

Menggantikan puluhan klik di console: track tabel + view, buat relationship,
lalu pasang izin role `user` (warga) dan `pengurus`.

Kenapa ini ada: Hasura TIDAK menyembunyikan tabel yang belum di-track -- ia
menghapusnya dari `query_root`. Aplikasi lalu menampilkan
"field 'users_by_pk' not found in type: 'query_root'". Metadata ini belum ada
di `schema.sql` karena tracking itu metadata Hasura, bukan DDL Postgres.

Pakai (git-bash):
    export HASURA_ADMIN_SECRET='<dari console>'
    python nhost/apply-metadata.py --dry-run   # lihat rencananya, tanpa kirim
    python nhost/apply-metadata.py             # pasang + verifikasi

Ambil admin secret di Nhost console -> Settings -> Environment variables ->
HASURA_GRAPHQL_ADMIN_SECRET. Jangan pernah taruh nilai itu di dalam berkas ini
atau di dalam app.

Idempoten: izin di-drop lalu dibuat ulang; tracking yang sudah ada dilewati
pakai `bulk_keep_going`, jadi aman dijalankan berkali-kali.
"""

from __future__ import annotations

import argparse
import json
import os
import socket
import sys
import urllib.error
import urllib.request


class KirimTimeout(SystemExit):
    """Server tidak menjawab dalam batas waktu (bulk metadata bisa lambat)."""


class KirimHttp(SystemExit):
    """Hasura/nginx menolak dengan kode HTTP (401, 400, 504, ...)."""

    def __init__(self, kode: int, pesan: str):
        self.kode = kode
        self.pesan = pesan
        super().__init__(f"HTTP {kode} dari Hasura:\n{pesan}")

SOURCE = "default"  # nama database source bawaan Nhost

# ── Daftar tabel + PK-nya (harus sama dengan nhost/schema.sql) ──────────────
TABLES = [
    "warga",  # ⛔ bukan "users": bentrok dengan auth.users milik Nhost
    "keluarga",
    "anggota",
    "klaim",
    "iuran",
    "kas_transaksi",
    "laporan_lingkungan",
    "pengumuman",
    "jadwal_ronda",
    "inventaris",
    "peminjaman",
]
VIEWS = ["v_saldo_kas", "v_saldo_kas_bulanan"]

UID = "X-Hasura-User-Id"  # diisi Nhost dari klaim sub JWT


def filter_milik(kolom: str) -> dict:
    """Filter Hasura: baris hanya terlihat kalau kolom == uid pemanggil."""
    return {kolom: {"_eq": UID}}


# ── Relationship (lihat nhost/hasura-permissions.md bab 2) ─────────────────
RELATIONSHIPS = [
    ("iuran", "warga", "user_id", "warga", "id", True),
    ("laporan_lingkungan", "pelapor", "user_id", "warga", "id", True),
    ("peminjaman", "barang", "inventaris_id", "inventaris", "id", True),
    ("peminjaman", "pemohon", "user_id", "warga", "id", True),
    ("warga", "iuran", "id", "iuran", "user_id", False),  # array
    # ── keluarga (KK) & anggota (NIK) ──────────────────────────────────────
    ("anggota", "keluarga", "keluarga_id", "keluarga", "id", True),
    ("keluarga", "anggota", "id", "anggota", "keluarga_id", False),  # array
    ("keluarga", "warga", "id", "warga", "keluarga_id", False),      # array akun
    ("warga", "keluarga", "keluarga_id", "keluarga", "id", True),
    ("warga", "anggota", "anggota_id", "anggota", "id", True),
    ("anggota", "akun", "akun_user_id", "warga", "id", True),
    ("iuran", "keluarga", "keluarga_id", "keluarga", "id", True),
    ("keluarga", "iuran", "id", "iuran", "keluarga_id", False),      # array
    # ── klaim aktivasi ─────────────────────────────────────────────────────
    ("klaim", "pengklaim", "user_id", "warga", "id", True),
]

# ── Izin role `user` (warga) ───────────────────────────────────────────────
# select / insert / update: (tabel, aksi, kolom, filter-bar, check-bar)
# Nomor KK & kontak milik orang lain bersifat pribadi → dijaga lewat FILTER
# BARIS (warga hanya membaca barisnya sendiri), bukan lewat pemotongan kolom:
# pemotongan kolom membuat query aplikasi ditolak Hasura ("field 'nomor_kk'
# not found in type: 'warga'") karena layar Profil meminta kolom itu untuk
# dirinya sendiri. Data lengkap seluruh warga hanya lewat role `pengurus`.
IZIN_USER = [
    # Warga hanya melihat BARISNYA SENDIRI (filter `id = uid`). Nomor KK,
    # kontak, dan kontak darurat orang lain jadi tidak pernah terkirim ke
    # perangkat warga — bukan sekadar disembunyikan di tampilan.
    # Penting: kolomnya tetap `*` supaya query aplikasi (yang juga meminta
    # nomor_kk/kontak untuk layar Profil miliknya) tidak ditolak Hasura.
    ("warga", "select", "*", {"id": {"_eq": UID}}, None),
    ("warga", "insert", "id,nama,nomor_rumah,nomor_kk,kontak,kontak_darurat",
     None, {"id": {"_eq": UID}}),
    ("warga", "update", "nama,nomor_rumah,nomor_kk,kontak,kontak_darurat",
     {"id": {"_eq": UID}}, {"id": {"_eq": UID}}),
    # ── keluarga (KK) & anggota (NIK): hanya rumah sendiri DAN sudah aktif ──
    ("keluarga", "select", "*",
     {"warga": {"id": {"_eq": UID}, "status_akun": {"_eq": "aktif"}}}, None),
    ("anggota", "select", "*",
     {"keluarga": {"warga": {"id": {"_eq": UID}, "status_akun": {"_eq": "aktif"}}}},
     None),
    ("anggota", "update", "nama,tanggal_lahir,hubungan",
     {"akun_user_id": {"_eq": UID}}, {"akun_user_id": {"_eq": UID}}),
    # ── klaim aktivasi: insert kode/nama/nik, lalu BACA baris sendiri ───────
    ("klaim", "select", "*", filter_milik("user_id"), None),
    ("klaim", "insert", "kode,nama,nik", None, None),
    ("iuran", "select", "*", filter_milik("user_id"), None),
    ("kas_transaksi", "select", "*", {}, None),
    ("laporan_lingkungan", "select", "*", {}, None),
    ("laporan_lingkungan", "insert",
     "user_id,kategori,deskripsi,foto,lokasi,status",
     None, filter_milik("user_id")),
    ("pengumuman", "select", "*", {}, None),
    ("jadwal_ronda", "select", "*", {}, None),
    ("inventaris", "select", "*", {}, None),
    ("peminjaman", "select", "*", filter_milik("user_id"), None),
    ("peminjaman", "insert",
     "inventaris_id,user_id,tanggal_mulai,tanggal_selesai",
     None, filter_milik("user_id")),
]

# ── Kolom yang nilainya DIPAKSA Hasura dari JWT ─────────────────────────────
# Warga tidak boleh mengaku sebagai orang lain saat menulis klaim aktivasi;
# `user_id` diisi Hasura dari X-Hasura-User-Id, bukan dari klien.
SET_IZIN: dict[tuple[str, str, str], dict] = {
    ("klaim", "user", "insert"): {"user_id": UID},
}

# ── Izin role `pengurus` ──────────────────────────────────────────────────
# Semua tabel: select/insert/update/delete penuh, kecuali `warga` (tanpa insert)
# dan view (select saja) -- lihat hasura-permissions.md bab 4.
IZIN_PENGURUS: list[tuple[str, str, str, dict | None, dict | None]] = []
for t in TABLES:
    IZIN_PENGURUS.append((t, "select", "*", {}, None))
    if t != "warga":
        IZIN_PENGURUS.append((t, "insert", "*", None, {}))
        IZIN_PENGURUS.append((t, "update", "*", {}, {}))
        IZIN_PENGURUS.append((t, "delete", "*", {}, None))
    else:
        IZIN_PENGURUS.append((t, "update", "*", {}, {}))
for v in VIEWS:
    IZIN_PENGURUS.append((v, "select", "*", {}, None))
    IZIN_USER.append((v, "select", "*", {}, None))


def kolom_ke_json(kolom: str) -> list[str] | str:
    return "*" if kolom == "*" else [k.strip() for k in kolom.split(",")]


def op_izin(tabel: str, role: str, aksi: str, kolom: str,
            filter_bar: dict | None, check_bar: dict | None,
            set_bar: dict | None = None) -> list[tuple[str, dict]]:
    """Drop lalu create -- biar idempoten dan kolomnya selalu ikut aturan baru.

    `set_bar` mengisi kolom dengan session variable Hasura (mis. user_id dari
    X-Hasura-User-Id) sehingga klien tidak bisa memalsukannya.
    """
    drop = f"pg_drop_{aksi}_permission"
    create = f"pg_create_{aksi}_permission"
    args = {"source": SOURCE, "table": {"schema": "public", "name": tabel},
            "role": role}
    perms: dict[str, object]
    if aksi == "select":
        perms = {"columns": kolom_ke_json(kolom),
                 "filter": filter_bar or {},
                 "allow_aggregations": False}
    elif aksi == "delete":
        # delete tidak punya daftar kolom -- hanya filter baris
        perms = {"filter": filter_bar or {}}
    else:
        # Hasura versi project ini MEWAJIBKAN kunci `check` pada izin insert/update
        # (tanpa itu: `Error when parsing command create_insert_permission`).
        # Karena itu `check` selalu dikirim — `{}` kalau tidak dibatasi baris.
        perms = {"columns": kolom_ke_json(kolom), "backend_only": False,
                 "check": dict(check_bar) if check_bar is not None else {}}
        if filter_bar is not None:
            perms["filter"] = filter_bar
        if set_bar:
            perms["set"] = set_bar
    return [
        (f"drop {aksi} {role}.{tabel}", {"type": drop, "args": args}),
        (f"izin {aksi} {role}.{tabel}",
         {"type": create, "args": {**args, "permission": perms}}),
    ]


def bangun_bulk() -> list[tuple[str, dict]]:
    ops: list[tuple[str, dict]] = []

    for t in TABLES + VIEWS:
        ops.append((
            f"track {t}",
            {"type": "pg_track_table",
             "args": {"source": SOURCE, "table": {"schema": "public", "name": t}}},
        ))

    for tabel, nama, dari, target, ke, object_rel in RELATIONSHIPS:
        args = {"source": SOURCE,
                "table": {"schema": "public", "name": tabel},
                "name": nama}
        if object_rel:
            args |= {"using": {"foreign_key_constraint_on": dari}}
            jenis = "pg_create_object_relationship"
        else:
            args |= {"using": {"foreign_key_constraint_on": {
                "column": ke, "table": {"schema": "public", "name": target}}}}
            jenis = "pg_create_array_relationship"
        ops.append((f"relasi {tabel}.{nama}", {"type": jenis, "args": args}))

    for tabel, aksi, kolom, flt, chk in IZIN_USER:
        ops += op_izin(tabel, "user", aksi, kolom, flt, chk,
                       SET_IZIN.get((tabel, "user", aksi)))
    for tabel, aksi, kolom, flt, chk in IZIN_PENGURUS:
        ops += op_izin(tabel, "pengurus", aksi, kolom, flt, chk,
                       SET_IZIN.get((tabel, "pengurus", aksi)))

    return ops


def endpoint(subdomain: str, region: str) -> str:
    return f"https://{subdomain}.hasura.{region}.nhost.run/v1/metadata"


def kirim(url: str, rahasia: str, body: dict, timeout: int = 240) -> list:
    """POST ke Hasura. `bulk` metadata bisa lama: 107 operasi = puluhan detik."""
    req = urllib.request.Request(
        url,
        data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json",
                 "x-hasura-admin-secret": rahasia},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return json.loads(r.read().decode())
    except (TimeoutError, socket.timeout):
        raise KirimTimeout(
            f"Hasura tidak menjawab dalam {timeout} detik. Operasinya hampir\n"
            "pasti tetap diproses di server (bulk bersifat berurutan), jadi\n"
            "jangan panik: jalankan ulang skrip ini -- idempoten, item yang\n"
            "sudah ada akan dilewati.") from None
    except urllib.error.HTTPError as e:
        pesan = e.read().decode(errors="replace")
        raise KirimHttp(e.code, pesan) from None
    except urllib.error.URLError as e:
        raise SystemExit(
            f"Tidak bisa menghubungi {url}\n  {e.reason}\n"
            "Cek subdomain, region, dan apakah project Nhost sedang di-pause."
        ) from None


def baca_secrets(path: str) -> str | None:
    """Ambil admin secret dari berkas gaya Nhost (`.secrets`).

    Bentuk barisnya seperti berkas `.secrets` Nhost CLI:

        HASURA_GRAPHQL_ADMIN_SECRET = 'nhost-admin-secret'
    """
    if not os.path.isfile(path):
        return None
    with open(path, encoding="utf-8") as f:
        for baris in f:
            baris = baris.strip()
            if not baris or baris.startswith("#") or "=" not in baris:
                continue
            kunci, _, nilai = baris.partition("=")
            if kunci.strip() in ("HASURA_GRAPHQL_ADMIN_SECRET",
                                 "NHOST_ADMIN_SECRET"):
                return nilai.strip().strip("'\"")
    return None


def ambil_rahasia() -> str | None:
    """Env var dulu, lalu berkas .secrets, terakhir tanya di terminal.

    Nilainya tidak pernah ditulis ke log dan tidak pernah dikirim ke mana pun
    selain endpoint Hasura milikmu.
    """
    for nama in ("HASURA_ADMIN_SECRET", "ADMIN_SECRET", "NHOST_ADMIN_SECRET"):
        nilai = os.environ.get(nama)
        if nilai:
            return nilai

    for path in (".secrets", "../.secrets", "nhost/.secrets",
                 os.path.join(os.path.dirname(os.path.abspath(__file__)),
                              ".secrets"),
                 os.path.join(os.path.dirname(os.path.abspath(__file__)),
                              "..", ".secrets")):
        nilai = baca_secrets(path)
        if nilai:
            print(f"(admin secret dibaca dari {path})")
            return nilai

    if sys.stdin.isatty():
        import getpass
        try:
            nilai = getpass.getpass(
                "HASURA_GRAPHQL_ADMIN_SECRET (tidak tampil di layar, "
                "Ctrl+C untuk batal): ").strip()
        except (EOFError, KeyboardInterrupt):
            print()
            return None
        if nilai:
            return nilai

    return None


def kirim_opsional(url: str, rahasia: str, body: dict, label: str):
    """Panggilan metadata yang boleh gagal -- jangan memblokir sisa langkah.

    Contohnya pembersihan metadata tidak konsisten: kalau Hasura menolak
    perintahnya (nama perintah berbeda antar versi), itu bukan alasan untuk
    membatalkan pekerjaan yang sudah berhasil.
    """
    try:
        return kirim(url, rahasia, body)
    except SystemExit as e:
        pesan = str(e).splitlines()[0] if str(e) else "gagal"
        print(f"  (dilewati: {label} -> {pesan})")
        return None


def tabel_tertrack(md: dict, schema: str) -> list[dict]:
    """Ambil daftar tabel yang sudah di-track pada satu schema."""
    hasil = []
    for s in md.get("sources", []):
        for t in s.get("tables", []):
            tab = t.get("table", {})
            if tab.get("schema") == schema:
                hasil.append({"schema": schema, "name": tab.get("name")})
    return hasil


def bersihkan_auth(url: str, rahasia: str) -> int:
    """Lepas tabel schema `auth` dari Hasura.

    Nhost menaruh tabel internalnya di schema `auth`. Begitu `auth.users`
    ikut di-track, Hasura punya DUA tabel bernama `users` (public.users dan
    auth.users) dan root-field-nya bentrok:

        conflicting definitions in the selection set for 'mutation_root'
        for field 'update_users_many' defined in [table users ..., table
        auth.users ...]

    Yang benar: schema `auth` TIDAK di-track sama sekali. Tabel itu punya Auth
    service Nhost, bukan API kita -- profil warga hidup di `public.users`.
    """
    md = kirim(url, rahasia, {"type": "export_metadata", "args": {}})
    if isinstance(md, list):
        print("Bentuk metadata tak dikenal; berhenti.", file=sys.stderr)
        return 1

    kandidat = tabel_tertrack(md, "auth")
    if not kandidat:
        print("Tidak ada tabel schema `auth` yang ter-track. Tidak ada yang perlu dibersihkan.")
        return 0

    print(f"Tabel schema `auth` yang ter-track: "
          f"{', '.join(k['name'] for k in kandidat)}")

    # cascade: relationships + permissions yang menempel ikut dilepas.
    ops = [{"type": "pg_untrack_table",
            "args": {"source": SOURCE, "table": k, "cascade": True}}
           for k in kandidat]

    hasil = kirim(url, rahasia, {"type": "bulk_keep_going", "args": ops})
    gagal = 0
    for k, r in zip(kandidat, hasil):
        if isinstance(r, dict) and r.get("error"):
            print(f"  - {k['name']}: {str(r['error'])[:160]}")
            gagal += 1
        else:
            print(f"  v {k['name']} dilepas")

    # Sisa objek yang jadi tidak konsisten karena pelepasan itu. Nama perintah
    # benar-benar `drop_inconsistent_metadata` (tanpa awalan pg_); kalau versi
    # Hasura menolaknya, lewati saja -- tracking-nya sudah lepas.
    kirim_opsional(url, rahasia,
                   {"type": "drop_inconsistent_metadata", "args": {}},
                   "bersihkan metadata tidak konsisten")
    kirim_opsional(url, rahasia, {"type": "reload_metadata", "args": {}},
                   "reload metadata")

    md2 = kirim_opsional(url, rahasia,
                         {"type": "export_metadata", "args": {}},
                         "verifikasi")
    sisa = tabel_tertrack(md2, "auth") if isinstance(md2, dict) else []
    print(f"\nSisa tabel schema `auth` ter-track: {len(sisa)} (target: 0)")
    md_pub = tabel_tertrack(md2, "public") if isinstance(md2, dict) else []
    print(f"Tabel schema `public` ter-track : {len(md_pub)} "
          f"(target: {len(TABLES) + len(VIEWS)})")

    if not sisa:
        print("\nBentrok nama tabel sudah hilang. Langkah berikutnya:\n"
              "  python nhost/apply-metadata.py     # track + relasi + izin")

    return 1 if (gagal or sisa) else 0


def bersihkan_hantu(url: str, rahasia: str) -> int:
    """Lepas dari metadata tabel yang sudah tidak ada di database.

    Kasus nyata: `public.users` diganti nama jadi `public.warga`, tapi metadata
    Hasura masih memuat entri `public.users`. Entri hantu itu membuat metadata
    tidak konsisten -- dan bisa memicu lagi bentrok nama dengan `auth.users`.
    Jadi dibersihkan otomatis setiap kali skrip ini dijalankan.
    """
    md = kirim_opsional(url, rahasia, {"type": "export_metadata", "args": {}},
                        "periksa metadata")
    if not isinstance(md, dict) or "sources" not in md:
        return 0

    nyata: dict[str, set[str]] = {}
    for s in ("public", "auth"):
        kol = kolom_skema(url, rahasia, s)
        if kol is None:
            print("\nTidak bisa membaca daftar tabel dari database "
                  f"(schema `{s}`).\nPembersihan hantu DIBATALKAN -- tidak ada "
                  "yang dilepas. Lebih baik tidak melakukan apa-apa daripada "
                  "melepas tabel yang masih hidup.", file=sys.stderr)
            return 1
        nyata[s] = set(kol)
    hantu = [t for s in ("public", "auth")
             for t in tabel_tertrack(md, s)
             if t["name"] not in nyata[s]]
    if not hantu:
        return 0

    print("Metadata memuat tabel yang sudah tidak ada di database:")
    ops = [{"type": "pg_untrack_table",
            "args": {"source": SOURCE, "table": t, "cascade": True}}
           for t in hantu]
    hasil = kirim(url, rahasia, {"type": "bulk_keep_going", "args": ops})
    for t, r in zip(hantu, hasil):
        if isinstance(r, dict) and r.get("error"):
            print(f"  - {t['schema']}.{t['name']}: {str(r['error'])[:120]}")
        else:
            print(f"  v {t['schema']}.{t['name']} dilepas (tabelnya sudah tiada)")
    kirim_opsional(url, rahasia,
                   {"type": "drop_inconsistent_metadata", "args": {}},
                   "bersihkan metadata tidak konsisten")
    return 0


def camel(nama: str) -> str:
    """display_name -> displayName (konvensi kolom auth Nhost)."""
    bagian = [b for b in nama.split("_") if b]
    if not bagian:
        return nama
    return bagian[0] + "".join(b[:1].upper() + b[1:] for b in bagian[1:])


def _post(tujuan: str, rahasia: str, body: dict) -> tuple[int, object]:
    """POST mentah: balikkan (status, isi). Tidak melempar -- pemanggil menilai."""
    req = urllib.request.Request(
        tujuan, data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json",
                 "x-hasura-admin-secret": rahasia},
        method="POST")
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            teks = r.read().decode(errors="replace")
            try:
                return r.status, json.loads(teks)
            except json.JSONDecodeError:
                return r.status, teks
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode(errors="replace")
    except urllib.error.URLError as e:
        return 0, f"tidak bisa menghubungi {tujuan}: {e.reason}"


def _baris(isi: object) -> list[list] | None:
    """Ambil daftar baris dari balasan run_sql (metadata API atau /v2/query)."""
    if not isinstance(isi, dict):
        return None
    if isi.get("result_type") != "TuplesOk":
        return None
    hasil = isi.get("result")
    return hasil if isinstance(hasil, list) and hasil else None


def jalankan_sql(url: str, rahasia: str, sql: str) -> list[list] | None:
    """Jalankan SELECT lewat admin API. None = gagal (bukan 'tabel tidak ada').

    Dua jalur dicoba, karena bentuk argumen `run_sql` berbeda antar versi
    Hasura dan endpoint /v2/query punya aturan sendiri:

        1. POST /v1/metadata  {type: run_sql, args: {source, sql, read_only}}
        2. POST /v2/query     (REST khusus query)

    Ini pernah bikin celaka: dulu kegagalan run_sql diperlakukan sebagai
    "tabel tidak ada", lalu skrip melepas SEMUA tabel dari metadata. Sekarang
    kegagalan = None, dan pemanggil wajib berhenti, bukan menyimpulkan.
    """
    dasar = url.rsplit("/v1/metadata", 1)[0]
    # /v2/query lebih dulu: pada Hasura versi ini endpoint metadata MENOLAK
    # perintah run_sql ("unknown metadata command \"sql\" for backend run"),
    # sementara /v2/query menerimanya. Urutan ini menghilangkan enam baris
    # galat palsu di setiap kali skrip dijalankan.
    percobaan = [
        ("v2/query", f"{dasar}/v2/query",
         {"type": "run_sql",
          "args": {"source": SOURCE, "sql": sql, "read_only": True}}),
        ("v2/query tanpa read_only", f"{dasar}/v2/query",
         {"type": "run_sql", "args": {"source": SOURCE, "sql": sql}}),
        ("metadata", url,
         {"type": "run_sql", "args": {"source": SOURCE, "sql": sql}}),
    ]
    for label, tujuan, body in percobaan:
        kode, isi = _post(tujuan, rahasia, body)
        baris = _baris(isi) if kode == 200 else None
        if baris:
            return baris
    print("  (semua cara membaca database gagal -- bukan berarti tabelnya "
          "tidak ada)", file=sys.stderr)
    return None


def kolom_skema(url: str, rahasia: str,
                schema: str) -> dict[str, list[str]] | None:
    """Tabel + kolom satu schema. None = tidak bisa dibaca (jangan disimpulkan)."""
    sql = ("select table_name, column_name from information_schema.columns "
           f"where table_schema = '{schema}' "
           "order by table_name, ordinal_position")
    baris = jalankan_sql(url, rahasia, sql)
    if not baris:
        return None
    keluaran: dict[str, list[str]] = {}
    for r in baris:
        # Baris pertama bisa berupa header (tergantung jalur yang dipakai),
        # jadi disaring berdasarkan namanya -- bukan dengan membuang baris ke-0.
        if len(r) >= 2 and r[0] not in ("table_name", "?column?"):
            keluaran.setdefault(r[0], []).append(r[1])
    return keluaran


FK_AUTH = """
select c.relname        as anak,
       a.attname        as kolom,
       r.relname        as induk
from pg_constraint con
join pg_class     c on c.oid = con.conrelid
join pg_class     r on r.oid = con.confrelid
join pg_namespace n on n.oid = c.relnamespace
join pg_attribute a on a.attrelid = con.conrelid
                   and a.attnum   = con.conkey[1]
where con.contype = 'f'
  and n.nspname   = 'auth'
order by 1, 2
"""


# Nama relasi array yang dibaca dashboard Nhost (Authentication -> Users).
# Bentuknya: (tabel induk, nama field, tabel anak, kolom FK di anak).
# Sebagian sudah lahir dari FK, tapi `users.roles` TIDAK: dashboard membacanya
# sebagai daftar `user_roles` (yang punya `id`), bukan lewat `users.default_role`.
ALIAS = (
    ("users", "roles", "user_roles", "user_id"),
    ("users", "userProviders", "user_providers", "user_id"),
    ("users", "refreshTokens", "refresh_tokens", "user_id"),
    ("users", "userSecurityKeys", "user_security_keys", "user_id"),
    ("users", "securityKeys", "user_security_keys", "user_id"),
    ("providers", "userProviders", "user_providers", "provider_id"),
    ("roles", "userRoles", "user_roles", "role"),
)


# Nama root field yang dipakai Nhost sendiri untuk tabel `auth` tertentu.
# Dashboard console memanggil `authRoles` (bukan `roles`) -- jadi itu yang harus
# terpasang. Dibiarkan kosong = nama tabel apa adanya (`users` tetap `users`).
AKAR_KHUSUS = {
    "roles": "authRoles",
}


def ops_relasi_auth(baris: list[list],
                    potret: dict | None = None,
                    tabel_ada: set[str] | None = None) -> list[tuple[str, dict]]:
    """Relasi antar tabel `auth`, dibangun dari foreign key yang benar-benar ada.

    Dashboard Nhost tidak cukup butuh tabel; ia membaca `users { ... }` dengan
    field bersarang. Tanpa relasi: `field 'roles' not found in type: 'users'`.

    `tabel_ada` = nama tabel yang memang ter-track; FK ke tabel yang tidak
    ter-track (mis. `schema_migration_catalog`) dibuang, kalau tidak Hasura
    menjawab `table ... does not exist in source`.
    """
    sudah = set(potret["relasi"]) if potret else set()
    ops: list[tuple[str, dict]] = []

    def _ada(nama: str) -> bool:
        return tabel_ada is None or nama in tabel_ada

    def _objek(nama_kolom: str) -> str:
        """Nama relasi object diambil dari KOLOM foreign key, bukan tabel induk.

        Kenapa: `auth.users.default_role` menunjuk `auth.roles`. Kalau relasinya
        dinamai `roles` (ikut nama tabel induk), nama itu menabrak array
        `users.roles` yang dibaca dashboard; Hasura menolak yang kedua, dashboard
        lalu menganggap `roles` satu objek, dan galatnya pindah ke
        `field 'id' not found in type: 'roles'` (tabel `roles` cuma punya
        kolom `role`). Dari nama kolom: `default_role` -> `defaultRole`,
        `user_id` -> `user`, `role` -> `role`. Tidak ada yang bertabrakan.
        """
        dasar = nama_kolom[:-3] if nama_kolom.endswith("_id") else nama_kolom
        return camel(dasar)

    fk = []
    for r in baris:
        if len(r) < 3:
            continue
        anak, kolom, induk = str(r[0]), str(r[1]), str(r[2])
        if anak in ("anak", "table_name", "?column?"):
            continue
        if not _ada(anak) or not _ada(induk):
            continue
        fk.append((anak, kolom, induk))

    # Relasi array yang HARUS ada -- itulah yang dibaca dashboard Nhost.
    # Sebagian lahir dari FK, sebagian tidak: `users.roles` harus lewat
    # `user_roles`, bukan lewat `users.default_role`.
    diinginkan: list[tuple[str, str, str, str]] = [
        (induk, camel(anak), anak, kolom) for anak, kolom, induk in fk]
    diinginkan += [(i, n, a, k) for i, n, a, k in ALIAS if _ada(i) and _ada(a)]

    # 1. Buang relasi object yang namanya menabrak nama array di atas.
    nama_arr = {(i, n) for i, n, _, _ in diinginkan}
    for sch, tbl, nama, jenis in sorted(sudah):
        if jenis == "object" and (tbl, nama) in nama_arr:
            ops.append((f"lepas relasi object {tbl}.{nama}",
                        {"type": "pg_drop_relationship",
                         "args": {"source": SOURCE,
                                  "table": {"schema": sch, "name": tbl},
                                  "relationship": nama}}))

    # 2. Object relationship: satu per FK, namanya dari kolom.
    for anak, kolom, _induk in fk:
        if not kolom.endswith("_id"):
            # FK ke kunci alami (users.default_role, user_roles.role) tidak bisa
            # dibuat: nama relasinya akan sama dengan nama kolomnya sendiri dan
            # Hasura menolak -- "field definition conflicts with custom field
            # name for postgres column". Relasi ini tidak dibaca dashboard.
            continue
        nama_obj = _objek(kolom)
        kunci = ("auth", anak, nama_obj, "object")
        if kunci in sudah:
            continue
        sudah.add(kunci)
        ops.append((f"relasi {anak}.{nama_obj}",
                    {"type": "pg_create_object_relationship",
                     "args": {"source": SOURCE,
                              "table": {"schema": "auth", "name": anak},
                              "name": nama_obj,
                              "using": {"foreign_key_constraint_on": kolom}}}))

    # 3. Array relationship.
    terpakai: set[tuple[str, str]] = set()
    for induk, nama, anak, kolom in diinginkan:
        if (induk, nama) in terpakai:
            continue
        terpakai.add((induk, nama))
        kunci = ("auth", induk, nama, "array")
        if kunci in sudah:
            continue
        sudah.add(kunci)
        ops.append((f"relasi {induk}.{nama}",
                    {"type": "pg_create_array_relationship",
                     "args": {"source": SOURCE,
                              "table": {"schema": "auth", "name": induk},
                              "name": nama,
                              "using": {"foreign_key_constraint_on":
                                        {"table": {"schema": "auth", "name": anak},
                                         "column": kolom}}}}))
    return ops


def akar(nama: str) -> dict:
    """Nama root field eksplisit, **camelCase** (konvensi dashboard Nhost).

    Dua pelajaran yang membentuk fungsi ini:

    1. Dulu `auth.users` di-track saat masih ada `public.users`, jadi Hasura
       menyimpannya terkualifikasi (`auth_users`); melepas tabel lama tidak
       mengembalikan nama. Karena itu nama ditulis eksplisit di sini.
    2. Dashboard memakai konvensi `graphql-default`: `users`,
       `usersAggregate`, `usersByPk`, `insertUsers`, `insertUsersOne`, ...
       Dengan bentuk snake (`users_aggregate`) dashboard menjawab
       `field 'usersAggregate' not found in type: 'query_root'`.
    """
    c = AKAR_KHUSUS.get(nama, camel(nama))
    K = c[:1].upper() + c[1:]
    return {"select": c,
            "select_by_pk": f"{c}ByPk",
            "select_aggregate": f"{c}Aggregate",
            "insert": f"insert{K}",
            "insert_one": f"insert{K}One",
            "update": f"update{K}",
            "update_by_pk": f"update{K}ByPk",
            "delete": f"delete{K}",
            "delete_by_pk": f"delete{K}ByPk"}


def pulihkan_auth(url: str, rahasia: str) -> int:
    """Track ulang schema `auth` seperti aslinya Nhost.

    Dashboard Nhost (Authentication -> Users) membaca `auth.users` lewat
    Hasura DAN memakai nama kolom camelCase (`displayName`, `createdAt`).
    Kalau tabel auth hanya di-track dengan nama kolom mentah, dashboard tetap
    galat -- cuma pesannya berubah. Karena itu tracking ulang wajib memakai
    `custom_column_names`.

    Syarat: `public.users` sudah berganti nama (nhost/migrasi-01-rename-users.sql).
    Kalau belum, Hasura menolak karena ada dua tabel bernama `users`.
    """
    kolom = kolom_skema(url, rahasia, "auth")
    if not kolom:
        return 1

    pub = kolom_skema(url, rahasia, "public")
    if pub is None:
        print("\nTidak bisa membaca schema `public`; berhenti tanpa mengubah "
              "apa pun.", file=sys.stderr)
        return 1
    if "users" in pub:
        print("\nMasih ada tabel `public.users` di database. Ganti dulu:\n"
              "  buka Nhost SQL Editor, jalankan nhost/migrasi-01-rename-users.sql\n"
              "Kalau `public.users` dan `auth.users` sama-sama ter-track,\n"
              "Hasura menolak: dua tabel bernama sama.", file=sys.stderr)
        return 1

    # Tabel pembukuan internal Nhost: tidak ada gunanya diekspos ke GraphQL.
    LEWATI = {"schema_migrations", "schema_migration_catalog"}



    md_awal = kirim_opsional(url, rahasia, {"type": "export_metadata", "args": {}},
                             "baca metadata")
    ada = tabel_tertrack(md_awal, "auth") if isinstance(md_awal, dict) else []

    # Kalau nama root field sudah benar, JANGAN untrack-re-track lagi: setiap
    # untrack cascade membuang relasi yang baru saja dibuat -- itu yang bikin
    # galatnya cuma pindah dari `roles` ke `userProviders`.
    nama_benar = False
    if isinstance(md_awal, dict):
        ketemu = False
        benar_semua = True
        for s in md_awal.get("sources", []):
            for t in s.get("tables", []):
                tb = t.get("table", {})
                if tb.get("schema") != "auth":
                    continue
                ketemu = True
                akar_ter = (t.get("configuration") or {}).get(
                    "custom_root_fields") or {}
                harap = akar(tb.get("name"))
                if (akar_ter.get("select") != harap["select"]
                        or akar_ter.get("select_aggregate")
                        != harap["select_aggregate"]):
                    benar_semua = False
        nama_benar = ketemu and benar_semua

    gagal = 0
    if nama_benar and ada:
        print(f"Tracking schema `auth` sudah benar ({len(ada)} tabel; root field "
              "`users` + `authRoles`).\nTabel tidak diubah -- yang dicek hanya "
              "relasinya.")
    else:
        ops: list[tuple[str, dict]] = []
        for tabel in sorted(kolom):
            if tabel in LEWATI:
                continue
            peta = {k: camel(k) for k in kolom[tabel]}
            ops.append((f"track auth.{tabel}",
                        {"type": "pg_track_table",
                         "args": {"source": SOURCE,
                                  "table": {"schema": "auth", "name": tabel},
                                  "configuration": {
                                      "custom_name": tabel,
                                      "custom_root_fields": akar(tabel),
                                      "custom_column_names": peta}}}))

        # Lepas dulu yang sudah ter-track: tanpa ini `pg_track_table` menjawab
        # "already tracked" dan nama lama (yang salah) tidak pernah diperbaiki.
        if ada:
            print(f"Melepas {len(ada)} tabel schema `auth` yang sudah ter-track "
                  "(supaya namanya dihitung ulang)...")
            lepas = [(f"untrack auth.{t['name']}",
                      {"type": "pg_untrack_table",
                       "args": {"source": SOURCE,
                                "table": {"schema": "auth", "name": t["name"]},
                                "cascade": True}})
                     for t in ada if isinstance(t, dict)]
            kirim_berkelompok(url, rahasia, lepas, ukuran=8)

        print(f"{len(ops)} tabel schema `auth` akan di-track ulang: kolom "
              f"camelCase + nama root field tanpa awalan schema.")
        hasil = kirim_berkelompok(url, rahasia, ops, ukuran=8)
        for (label, _), r in zip(ops, hasil):
            if isinstance(r, dict) and r.get("error"):
                pesan = str(r["error"])
                if "already tracked" in pesan:
                    continue
                print(f"  - {label}: {pesan[:150]}")
                gagal += 1
        print(f"  {len(ops) - gagal} tabel diterima Hasura")

    # Relasi: tanpa ini dashboard galat `field 'roles' not found in type: 'users'`.
    fk = jalankan_sql(url, rahasia, FK_AUTH)
    if fk is None:
        print("\n(tidak bisa membaca foreign key schema `auth`; relasi dilewati)",
              file=sys.stderr)
    else:
        baris_fk = [r for r in fk
                    if len(r) >= 3 and str(r[0]) not in ("anak", "?column?")]
        print(f"\nForeign key schema `auth` terbaca : {len(baris_fk)}")
        if not baris_fk:
            print("  (nol FK -- relasi hanya dari daftar nama dashboard; kalau "
                  "masih ada field yang tidak ditemukan, kirim namanya)")
        ops_rel = ops_relasi_auth(fk, potret_metadata(url, rahasia), set(kolom))
        if ops_rel:
            print(f"\n{len(ops_rel)} relasi auth akan dibuat "
                  "(dibaca dari foreign key yang ada)...")
            hasil_rel = kirim_berkelompok(url, rahasia, ops_rel, ukuran=8)
            rel_gagal = 0
            for (label, _), r in zip(ops_rel, hasil_rel):
                if isinstance(r, dict) and r.get("error"):
                    pesan = str(r["error"])
                    if "already exists" in pesan:
                        continue
                    print(f"  - {label}: {pesan[:150]}")
                    rel_gagal += 1
            print(f"  {len(ops_rel) - rel_gagal} relasi diterima Hasura")
            gagal += rel_gagal
        else:
            print("\nRelasi auth sudah lengkap, tidak ada yang perlu dibuat.")

    kirim_opsional(url, rahasia, {"type": "reload_metadata", "args": {}},
                   "reload metadata")
    md = kirim_opsional(url, rahasia, {"type": "export_metadata", "args": {}},
                        "verifikasi")
    ter = tabel_tertrack(md, "auth") if isinstance(md, dict) else []
    print(f"\nTabel schema `auth` ter-track: {len(ter)}")
    for t in ter:
        print(f"    - auth.{t['name']}")

    # Bukti yang paling menentukan: nama root field untuk auth.users.
    if isinstance(md, dict):
        for s in md.get("sources", []):
            for t in s.get("tables", []):
                tb = t.get("table", {})
                if tb.get("schema") == "auth" and tb.get("name") == "users":
                    akar_ter = (t.get("configuration") or {}).get(
                        "custom_root_fields") or {}
                    nama = akar_ter.get("select") or tb.get("name")
                    print(f"\nRoot field auth.users : `{nama}`"
                          + ("" if nama == "users"
                             else "   <-- SALAH, dashboard akan galat lagi"))

    if not gagal and ter:
        print("\nUji cepat di console Nhost -> API (GraphiQL):\n"
              "  { users(limit: 1) { id displayName } }\n"
              "Kalau itu mengembalikan data, Authentication -> Users hidup.\n"
              "Langkah berikutnya: python nhost/apply-metadata.py")
    return 1 if gagal else 0


def potret_metadata(url: str, rahasia: str) -> dict | None:
    """Isi metadata sekarang: tabel ter-track, relasi, izin. None = tak terbaca."""
    md = kirim_opsional(url, rahasia,
                        {"type": "export_metadata", "args": {}},
                        "baca metadata")
    if not isinstance(md, dict):
        return None
    tabel: set[tuple] = set()
    relasi: set[tuple] = set()
    izin: dict[tuple, dict] = {}
    for s in md.get("sources", []):
        for t in s.get("tables", []):
            tb = t.get("table", {})
            kunci = (tb.get("schema"), tb.get("name"))
            tabel.add(kunci)
            for jenis, field in (("object", "object_relationships"),
                                 ("array", "array_relationships")):
                for r in t.get(field) or []:
                    relasi.add((kunci[0], kunci[1], r.get("name"), jenis))
            for aksi in ("select", "insert", "update", "delete"):
                for p in t.get(f"{aksi}_permissions") or []:
                    izin[(kunci[0], kunci[1], p.get("role"), aksi)] = p
    return {"tabel": tabel, "relasi": relasi, "izin": izin}


def _norm(nilai: object) -> object:
    if isinstance(nilai, list):
        return sorted(str(x) for x in nilai)
    if isinstance(nilai, dict):
        return json.dumps(nilai, sort_keys=True)
    return nilai


def izin_sama(lama: dict, baru: dict) -> bool:
    """Cukup bandingkan kunci yang kita tetapkan; sisanya bawaan Hasura."""
    for kunci, nilai in baru.items():
        if isinstance(nilai, dict) and not nilai:
            # filter/check kosong == tidak ada
            if lama.get(kunci) not in (None, {}, ""):
                return False
            continue
        if _norm(lama.get(kunci)) != _norm(nilai):
            return False
    return True


def saring_ops(ops: list[tuple[str, dict]],
               potret: dict | None) -> list[tuple[str, dict]]:
    """Buang operasi yang tidak akan mengubah apa pun.

    Tanpa ini, satu jalan = 107 operasi (46 di antaranya drop izin yang memang
    sudah tidak ada) dan nginx Nhost membalas **504 Gateway Time-out** karena
    bulk-nya terlalu lama. Dengan ini yang dikirim hanya selisihnya.
    """
    if potret is None:
        return ops

    sisa: list[tuple[str, dict]] = []
    i = 0
    while i < len(ops):
        label, op = ops[i]
        jenis = op["type"]
        args = op.get("args", {})
        tb = args.get("table", {})
        kunci = (tb.get("schema"), tb.get("name"))

        # drop + create izin selalu berpasangan dan berurutan (lihat op_izin).
        if jenis.startswith("pg_drop_") and i + 1 < len(ops):
            nxt = ops[i + 1][1]
            if (nxt["type"] == jenis.replace("_drop_", "_create_")
                    and nxt.get("args", {}).get("table") == tb
                    and nxt["args"].get("role") == args.get("role")):
                aksi = jenis.split("_")[2]
                kunci_izin = (kunci[0], kunci[1], args.get("role"), aksi)
                lama = potret["izin"].get(kunci_izin)
                baru = nxt.get("args", {}).get("permission", {})
                if lama is None:
                    sisa.append(ops[i + 1])      # belum ada -> cukup create
                elif not izin_sama(lama, baru):
                    sisa.append((label, op))     # isinya beda -> ganti
                    sisa.append(ops[i + 1])
                # sudah persis sama -> drop+create tidak perlu dikirim
                i += 2
                continue

        if jenis == "pg_track_table" and kunci in potret["tabel"]:
            i += 1
            continue
        if jenis in ("pg_create_object_relationship",
                     "pg_create_array_relationship"):
            j = "object" if "object" in jenis else "array"
            if (kunci[0], kunci[1], args.get("name"), j) in potret["relasi"]:
                i += 1
                continue

        sisa.append((label, op))
        i += 1
    return sisa


def _kirim_potong(url: str, rahasia: str, potong: list[tuple[str, dict]],
                  hasil: list) -> None:
    """Kirim satu potongan; kalau server menyerah (504/timeout), pecah dua."""
    try:
        balasan = kirim(url, rahasia,
                        {"type": "bulk_keep_going",
                         "args": [op for _, op in potong]}, timeout=90)
        hasil.extend(balasan if isinstance(balasan, list)
                     else [None] * len(potong))
        return
    except KirimTimeout:
        sebab = "timeout"
    except KirimHttp as e:
        if e.kode < 500:
            for _ in potong:
                hasil.append({"error": f"HTTP {e.kode}: {e.pesan[:120]}"})
            return
        sebab = f"HTTP {e.kode}"

    if len(potong) == 1:
        print(f"\n  ({sebab} pada 1 operasi terakhir: {potong[0][0]})")
        hasil.append({"error": sebab})
        return

    tengah = len(potong) // 2
    print(f"\n  ({sebab} pada {len(potong)} operasi -> dipecah "
          f"{tengah}+{len(potong) - tengah})")
    _kirim_potong(url, rahasia, potong[:tengah], hasil)
    _kirim_potong(url, rahasia, potong[tengah:], hasil)


def kirim_berkelompok(url: str, rahasia: str,
                      ops: list[tuple[str, dict]], ukuran: int = 8) -> list:
    """Kirim metadata dalam kelompok kecil -- antrean panjang = 504 dari nginx."""
    hasil: list = []
    total = len(ops)
    banyak = (total + ukuran - 1) // ukuran
    for mulai in range(0, total, ukuran):
        potong = ops[mulai:mulai + ukuran]
        print(f"  kelompok {mulai // ukuran + 1}/{banyak} "
              f"({len(potong)} operasi) ... ", end="", flush=True)
        sebelum = len(hasil)
        _kirim_potong(url, rahasia, potong, hasil)
        print("ok" if len(hasil) > sebelum else "kosong")
    return hasil


def ringkas_metadata(url: str, rahasia: str) -> None:
    """Hitung dari bentuk metadata Hasura yang sebenarnya.

    Izin TIDAK berada di level source -- ia menempel di tiap entri tabel
    (`sources[].tables[].select_permissions[]`). Versi pertama fungsi ini
    menghitung di level source, jadi selalu melaporkan 0 izin walau
    pemasangannya berhasil. Itu yang bikin laporan kemarin menyesatkan.
    """
    md = kirim_opsional(url, rahasia, {"type": "export_metadata", "args": {}},
                        "verifikasi")
    if not isinstance(md, dict) or "sources" not in md:
        print("  (metadata tidak bisa dibaca)")
        return

    nama: list[str] = []
    per_role: dict[str, dict[str, int]] = {}
    for s in md.get("sources", []):
        for t in s.get("tables", []):
            tab = t.get("table", {})
            nama.append(f"{tab.get('schema')}.{tab.get('name')}")
            for jenis in ("select", "insert", "update", "delete"):
                for p in (t.get(f"{jenis}_permissions") or []):
                    role = p.get("role", "?")
                    pegang = per_role.setdefault(role, {})
                    pegang[jenis] = pegang.get(jenis, 0) + 1

    total = sum(sum(v.values()) for v in per_role.values())
    print(f"  tabel/view ter-track : {len(nama)}")
    for n in sorted(nama):
        print(f"    - {n}")
    print(f"  baris izin terpasang : {total}")
    for role in sorted(per_role):
        rincian = ", ".join(f"{k}={v}"
                            for k, v in sorted(per_role[role].items()))
        print(f"    {role}: {rincian}")


def cek_auth(url: str, rahasia: str) -> int:
    """Cetak bentuk schema `auth` apa adanya: kolom, nama tipe, root field, relasi.

    Dipakai kalau dashboard masih bilang `field 'x' not found`: daripada menebak
    nama satu per satu, lihat dulu kenyataannya. Yang dicetak:

      - daftar kolom tiap tabel dari database (jadi kelihatan kalau kolom yang
        diminta dashboard memang tidak ada di tabelnya)
      - nama tipe GraphQL + root field yang sedang terpasang
      - relasi object & array per tabel
    """
    md = kirim_opsional(url, rahasia, {"type": "export_metadata", "args": {}},
                        "baca metadata")
    kolom = kolom_skema(url, rahasia, "auth") or {}

    print("Kolom nyata di database (schema auth):")
    for nama in sorted(kolom):
        print(f"  {nama}: {', '.join(kolom[nama])}")

    if not isinstance(md, dict):
        print("\n(metadata tak terbaca)", file=sys.stderr)
        return 1

    print("\nYang terpasang di Hasura:")
    for s in md.get("sources", []):
        for t in s.get("tables", []):
            tb = t.get("table", {})
            if tb.get("schema") != "auth":
                continue
            cfg = t.get("configuration") or {}
            akar_ter = cfg.get("custom_root_fields") or {}
            print(f"  auth.{tb.get('name')} -> tipe `{cfg.get('custom_name') or tb.get('name')}`"
                  f"  select=`{akar_ter.get('select') or '-'}`"
                  f"  aggregate=`{akar_ter.get('select_aggregate') or '-'}`")
            obj = [(r.get("name"), r.get("remote_table", {}).get("name"))
                   for r in t.get("object_relationships") or []]
            arr = [(r.get("name"), (r.get("using") or {}).get(
                "foreign_key_constraint_on", {}).get("table", {}).get("name"))
                   for r in t.get("array_relationships") or []]
            if obj:
                print(f"      object: {obj}")
            if arr:
                print(f"      array : {arr}")
    return 0


def main() -> int:
    p = argparse.ArgumentParser(description="Pasang metadata Hasura RT 54 Super")
    p.add_argument("--subdomain",
                   default=os.environ.get("NHOST_SUBDOMAIN",
                                          "wyjrvxvmldgiijzsfvdb"))
    p.add_argument("--region",
                   default=os.environ.get("NHOST_REGION", "ap-southeast-1"))
    p.add_argument("--track-auth", action="store_true",
                   help="track ulang schema auth (dibaca dashboard Nhost "
                        "Auth -> Users). Jalankan setelah migrasi rename.")
    p.add_argument("--untrack-auth", action="store_true",
                   help="lepas tabel schema auth dari Hasura — hanya kalau "
                        "public.users BELUM diganti nama (bentrok nama)")
    p.add_argument("--cek", action="store_true",
                   help="cetak bentuk schema auth: kolom nyata, nama tipe, root "
                        "field, dan relasi yang terpasang (untuk diagnosa "
                        "dashboard: `field 'x' not found`)")
    p.add_argument("--dry-run", action="store_true",
                   help="cetak jumlah operasi tanpa mengirim")
    a = p.parse_args()

    url = endpoint(a.subdomain, a.region)
    print(f"Target : {url}")

    ops: list[tuple[str, dict]] = []
    if not a.untrack_auth and not a.track_auth and not a.cek:
        ops = bangun_bulk()
        print(f"Operasi: {len(ops)} "
              f"({len(TABLES) + len(VIEWS)} track, {len(RELATIONSHIPS)} relasi, "
              f"{len(ops) - len(TABLES) - len(VIEWS) - len(RELATIONSHIPS)} izin)")

        if a.dry_run:
            for i, (label, _) in enumerate(ops[:6], 1):
                print(f"  {i:2d}. {label}")
            print(f"  ...  ({len(ops) - 6} operasi lagi)")
            print("\n--dry-run: tidak ada yang dikirim. "
                  "Jalankan tanpa flag untuk pasang.")
            return 0

    rahasia = ambil_rahasia()
    if not rahasia:
        print("\nAdmin secret belum ada di mana pun. Pilih satu:\n"
              "  a) buat berkas .secrets di akar repo (sudah masuk .gitignore):\n"
              "       HASURA_GRAPHQL_ADMIN_SECRET = '<nilai>'\n"
              "  b) export HASURA_ADMIN_SECRET='<nilai>'\n"
              "  c) jalankan tanpa keduanya -> skrip menanyakannya (tersembunyi)\n"
              "\nNilainya kau tetapkan sendiri lewat Nhost console -> Settings ->\n"
              "Secrets -> pensil di baris HASURA_GRAPHQL_ADMIN_SECRET.",
              file=sys.stderr)
        return 2

    if a.cek:
        return cek_auth(url, rahasia)

    if a.untrack_auth:
        return bersihkan_auth(url, rahasia)

    # Entri metadata untuk tabel yang sudah tiada (mis. public.users sebelum
    # migrasi rename) dibersihkan dulu, supaya tidak jadi bentrok nama lagi.
    bersihkan_hantu(url, rahasia)

    if a.track_auth:
        return pulihkan_auth(url, rahasia)

    # bulk_keep_going: item yang gagal (mis. sudah ter-track) tidak membatalkan
    # sisanya -- ini yang bikin skrip aman dijalankan ulang.
    # Timeout BUKAN kegagalan: 107 operasi + 16 tabel auth bisa lewat 60 detik,
    # dan Hasura tetap menyelesaikan bulk-nya di server.
    jumlah_awal = len(ops)
    potret = potret_metadata(url, rahasia)
    ops = saring_ops(ops, potret)
    dilewati = jumlah_awal - len(ops)
    if ops:
        print(f"\nOperasi yang perlu dikirim: {len(ops)}"
              + (f"  ({dilewati} dilewati -- sudah terpasang)" if dilewati else ""))
    else:
        print("\nSemua operasi sudah terpasang. Tidak ada yang dikirim.")

    belum_terjawab = False
    hasil: list = kirim_berkelompok(url, rahasia, ops) if ops else []

    gagal = []
    for (label, _), r in zip(ops, hasil):
        if isinstance(r, dict) and r.get("error"):
            pesan = str(r["error"])
            # Wajar untuk skrip idempoten: drop sebelum ada, atau track ulang.
            if ("already tracked" in pesan or "already exists" in pesan
                    or "does not exist" in pesan):
                continue
            gagal.append((label, pesan))

    if belum_terjawab:
        print("\nJawaban Hasura tidak diterima utuh. Yang menentukan adalah "
              "angka verifikasi\ndi bawah -- kalau belum lengkap, jalankan "
              "skrip ini sekali lagi.")
    elif gagal:
        print(f"\n{len(gagal)} operasi bermasalah:")
        for label, pesan in gagal:
            print(f"  - {label}: {pesan[:160]}")
    else:
        print("\nSeluruh operasi diterima Hasura.")

    try:
        kirim(url, rahasia, {"type": "reload_metadata", "args": {}})
    except KirimTimeout:
        pass
    print("\nVerifikasi (export_metadata):")
    ringkas_metadata(url, rahasia)

    return 1 if gagal else 0


if __name__ == "__main__":
    sys.exit(main())
