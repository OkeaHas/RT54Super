import 'package:flutter/material.dart';

import '../models/status_kind.dart';
import '../theme/app_tokens.dart';

/// Penanda status gaya "cap tinta" — warisan Variant C.
///
/// Kotak bergaris, bukan pil warna penuh. Keunggulannya: setiap status membawa
/// teksnya sendiri, jadi tetap terbaca tanpa warna sama sekali (aman untuk
/// pengguna buta warna) dan tidak ada dua arti berbeda yang memakai warna sama.
class StatusChip extends StatelessWidget {
  const StatusChip(this.kind, {super.key, this.onDark = false});

  final StatusKind kind;

  /// Dipakai di atas GradientHeader: kaca putih tembus, bukan tinta berwarna.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final (foreground, background) =
        onDark ? (AppColors.onHeader, AppColors.headerGlass) : _palette(kind);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: foreground, width: 1.4),
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
      child: Text(kind.label, style: AppText.badge.copyWith(color: foreground)),
    );
  }
}

(Color, Color) _palette(StatusKind kind) => switch (kind) {
      StatusKind.lunas ||
      StatusKind.selesai ||
      StatusKind.masuk ||
      StatusKind.terverifikasi ||
      StatusKind.disetujui ||
      StatusKind.tersedia =>
        (AppColors.ok, AppColors.okSoft),
      StatusKind.belum ||
      StatusKind.diproses ||
      StatusKind.menunggu ||
      StatusKind.dipinjam =>
        (AppColors.warn, AppColors.warnSoft),
      StatusKind.nunggak || StatusKind.penting || StatusKind.ditolak =>
        (AppColors.bad, AppColors.badSoft),
      StatusKind.dilaporkan => (AppColors.info, AppColors.infoSoft),
      StatusKind.umum || StatusKind.keluar => (AppColors.plain, AppColors.plainSoft),
    };
