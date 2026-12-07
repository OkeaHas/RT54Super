import 'package:flutter/material.dart';

import '../services/rt54_repository.dart';
import '../theme/app_tokens.dart';

/// Pembungkus FutureBuilder untuk blok data: keadaan memuat, gagal (dengan
/// tombol coba lagi), dan berhasil — seragam di seluruh layar.
///
/// [future] berbentuk callback, bukan Future jadi, supaya "Coba lagi" bisa
/// benar-benar menarik ulang data dari Nhost.
class AsyncBlock<T> extends StatefulWidget {
  const AsyncBlock({
    super.key,
    required this.future,
    required this.builder,
    this.placeholder,
  });

  final Future<T> Function() future;
  final Widget Function(BuildContext context, T value) builder;

  /// Tampilan pengganti saat gagal; default kartu pesan + tombol coba lagi.
  final Widget Function(BuildContext context, Object error)? placeholder;

  @override
  State<AsyncBlock<T>> createState() => _AsyncBlockState<T>();
}

class _AsyncBlockState<T> extends State<AsyncBlock<T>> {
  late Future<T> _future = widget.future();

  /// Isi ulang: setState harus sinkron — mengembalikan Future dari callback
  /// setState memicu "setState() callback argument returned a Future".
  void _muatUlang() {
    setState(() {
      _future = widget.future();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 22),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
            ),
          );
        }

        final error = snap.error;
        if (error != null) {
          if (widget.placeholder != null) {
            return widget.placeholder!(context, error);
          }
          return _PesanGagal(
            pesan: pesanRamah(error),
            onCobaLagi: _muatUlang,
          );
        }

        return widget.builder(context, snap.data as T);
      },
    );
  }
}

/// Terjemahkan galat mentah menjadi kalimat yang bisa ditindaklanjuti.
///
/// Galat Hasura paling sering muncul karena **metadata**, bukan karena bug
/// aplikasi: tabel belum di-track atau role belum punya izin. Tanpa
/// penerjemahan ini, warga hanya melihat "field ... not found in type
/// 'query_root'" dan tidak tahu harus ke mana.
String pesanRamah(Object error) {
  final teks = error is RepoException ? error.message : '$error';

  if (teks.contains("not found in type: 'query_root'") ||
      teks.contains('not found in type: "query_root"')) {
    return 'Tabel ini belum di-track di Hasura, atau role-mu belum diberi izin '
        'select. Buka Hasura → Data → track tabel, lalu tambahkan permission '
        'untuk role tersebut (panduan: nhost/hasura-permissions.md).';
  }
  if (teks.contains("not found in type: 'mutation_root'") ||
      teks.contains('not found in type: "mutation_root"') ||
      teks.contains('permission denied')) {
    return 'Role ini tidak punya izin tulis untuk tabel tersebut. Cek '
        'permission insert/update di Hasura (panduan: nhost/hasura-permissions.md).';
  }
  if (teks.contains('invalid-jwt') ||
      teks.contains('Could not verify JWT') ||
      teks.contains('JWTExpired')) {
    return 'Sesi login sudah tidak berlaku. Keluar lalu masuk kembali.';
  }
  if (teks.contains('SocketException') ||
      teks.contains('Failed host lookup') ||
      teks.contains('Connection refused')) {
    return 'Tidak bisa menghubungi server Nhost. Periksa koneksi internet, '
        'lalu pastikan project Nhost tidak sedang di-pause.';
  }
  return teks.length > 220 ? '${teks.substring(0, 220)}…' : teks;
}

class _PesanGagal extends StatelessWidget {
  const _PesanGagal({required this.pesan, required this.onCobaLagi});

  final String pesan;
  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.cardGap),
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.badSoft,
        border: Border.all(color: AppColors.bad.withValues(alpha: .25)),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Gagal memuat data', style: AppText.sectionTitle),
          const SizedBox(height: 4),
          Text(pesan, style: AppText.bodyMuted),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onCobaLagi,
            behavior: HitTestBehavior.opaque,
            child: Text('Coba lagi', style: AppText.sectionAction),
          ),
        ],
      ),
    );
  }
}

/// Kartu ringkas untuk keadaan kosong ("Tidak ada tunggakan.").
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: AppSpacing.cardGap),
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Text(text, style: AppText.bodyMuted),
      );
}
