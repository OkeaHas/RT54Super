/// Status tunggal lintas modul — inti bahasa visual Variant D.
///
/// Nama nilai di sini sengaja sama dengan nilai kolom `status`/`kategori`
/// di PostgreSQL (PRD §10), jadi baris database bisa dipetakan langsung.
/// kecuali `menunggak` yang dipetakan ke [nunggak] supaya labelnya konsisten
/// dengan istilah yang dipakai bendahara.
enum StatusKind {
  lunas('LUNAS'),
  belum('BELUM'),
  nunggak('NUNGGAK'),
  dilaporkan('DILAPORKAN'),
  diproses('DIPROSES'),
  selesai('SELESAI'),
  penting('PENTING'),
  umum('UMUM'),
  masuk('MASUK'),
  keluar('KELUAR'),
  terverifikasi('TERVERIFIKASI'),
  menunggu('MENUNGGU'),
  disetujui('DISETUJUI'),
  ditolak('DITOLAK'),
  tersedia('TERSEDIA'),
  dipinjam('DIPINJAM');

  const StatusKind(this.label);

  /// Teks yang tampil di dalam chip status.
  final String label;
}

const Map<String, StatusKind> _byPostgresValue = {
  'lunas': StatusKind.lunas,
  'belum': StatusKind.belum,
  'menunggak': StatusKind.nunggak,
  'dilaporkan': StatusKind.dilaporkan,
  'diproses': StatusKind.diproses,
  'selesai': StatusKind.selesai,
  'penting': StatusKind.penting,
  'umum': StatusKind.umum,
  'masuk': StatusKind.masuk,
  'keluar': StatusKind.keluar,
  'terverifikasi': StatusKind.terverifikasi,
  'menunggu': StatusKind.menunggu,
  'disetujui': StatusKind.disetujui,
  'ditolak': StatusKind.ditolak,
  'tersedia': StatusKind.tersedia,
  'dipinjam': StatusKind.dipinjam,
};

/// Terjemahkan nilai mentah kolom status menjadi [StatusKind].
///
/// Nilai tak dikenal jatuh ke [fallback] — UI tidak boleh pernah kosong hanya
/// karena ada satu dokumen lama dengan status di luar daftar.
StatusKind statusKindOf(Object? raw, {StatusKind fallback = StatusKind.umum}) =>
    _byPostgresValue[raw?.toString().trim().toLowerCase()] ?? fallback;
