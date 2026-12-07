/// Pemformatan angka rupiah tanpa dependensi `intl`.
///
/// `intl` akan masuk nanti bersama `flutter_localizations`, tapi format rupiah
/// di aplikasi ini terlalu sederhana untuk menunggu itu: ribuan dipisah titik,
/// tanpa desimal, tanda minus memakai U+2212 supaya lebarnya sama dengan digit.
String rupiah(num value, {bool symbol = true}) {
  final rounded = value.round();
  final digits = rounded.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  final sign = rounded < 0 ? '\u2212' : '';
  return '$sign${symbol ? 'Rp ' : ''}$buffer';
}

/// Bentuk pendek untuk kartu sempit: 4,25 jt · 620 rb · 1,8 M.
String rupiahShort(num value) {
  final magnitude = value.abs();
  final sign = value < 0 ? '\u2212' : '';
  if (magnitude >= 1000000000) return '$sign${_trim(magnitude / 1000000000)} M';
  if (magnitude >= 1000000) return '$sign${_trim(magnitude / 1000000)} jt';
  if (magnitude >= 1000) return '$sign${_trim(magnitude / 1000)} rb';
  return '$sign${magnitude.round()}';
}

String _trim(double value) {
  final text = value.toStringAsFixed(value >= 100 ? 0 : 2);
  if (!text.contains('.')) return text;
  return text.replaceFirst(RegExp(r'\.?0+$'), '').replaceFirst('.', ',');
}

/// Waktu relatif Indonesia dari stempel waktu database: `3 hari lalu`.
///
/// Dipakai untuk semua baris yang punya `created_at`/`tanggal` supaya layar
/// tidak pernah menampilkan format jam mentah ke warga.
String waktuRelatif(DateTime? waktu, {DateTime? sekarang}) {
  if (waktu == null) return '-';

  final acuan = (sekarang ?? DateTime.now()).toUtc();
  final selisih = acuan.difference(waktu.toUtc());
  if (selisih.isNegative || selisih.inMinutes < 1) return 'baru saja';
  if (selisih.inMinutes < 60) return '${selisih.inMinutes} menit lalu';
  if (selisih.inHours < 24) return '${selisih.inHours} jam lalu';
  if (selisih.inDays < 30) return '${selisih.inDays} hari lalu';
  if (selisih.inDays < 365) return '${(selisih.inDays / 30).floor()} bulan lalu';
  return '${(selisih.inDays / 365).floor()} tahun lalu';
}
