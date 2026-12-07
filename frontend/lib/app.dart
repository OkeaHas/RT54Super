import 'package:flutter/material.dart';

import 'screens/aksi_peran.dart';
import 'screens/app_shell.dart';
import 'screens/auth/aktivasi_screen.dart';
import 'screens/auth/masuk_screen.dart';
import 'screens/pengurus/papan_pengurus_screen.dart';
import 'services/app_session.dart' as sesi;
import 'services/nhost_config.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

class Rt54App extends StatefulWidget {
  const Rt54App({super.key, required this.mode});

  final AppMode mode;

  @override
  State<Rt54App> createState() => _Rt54AppState();
}

class _Rt54AppState extends State<Rt54App> {
  /// Di mode data contoh peran ditukar manual dari layar profil (tanpa login).
  bool _pengurusDummy = false;

  /// Pengurus yang sedang melihat **tampilan** warga. Ini preferensi tampilan,
  /// bukan pergantian peran: sesi dan hak akses Hasura tidak berubah.
  bool _lihatSebagaiWarga = false;

  bool _siap = false;

  @override
  void initState() {
    super.initState();
    if (widget.mode.isNhost) {
      _tarikSesi();
    } else {
      _siap = true;
    }
  }

  @override
  void didUpdateWidget(Rt54App oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) _tarikSesi();
  }

  Future<void> _tarikSesi() async {
    try {
      await sesi.muatSesi();
      if (mounted) setState(() => _siap = true);
    } catch (e) {
      // Gagal membaca profil bukan alasan menolak masuk: layar masuk tetap
      // tampil, dan pesannya dicatat supaya bisa ditelusuri.
      debugPrint('[RT54] gagal memuat profil sesi: $e');
      if (mounted) setState(() => _siap = true);
    }
  }

  Future<void> _keluar() async {
    await sesi.keluarSesi();
    if (mounted) setState(() => _lihatSebagaiWarga = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RT 54 Super',
      debugShowCheckedModeBanner: false,
      theme: buildRt54Theme(),
      home: _rumah(),
    );
  }

  Widget _rumah() {
    if (!_siap) {
      return const Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
        ),
      );
    }

    // Mode data contoh — tanpa login, peran ditukar manual untuk demo.
    if (!widget.mode.isNhost) {
      if (_pengurusDummy) {
        return PengurusShell(mode: widget.mode, onKeluar: _keluar);
      }
      return AppShell(
        mode: widget.mode,
        onKeluar: _keluar,
        aksiPeran: (
          label: 'Mode pengurus (data contoh)',
          aksi: () => setState(() => _pengurusDummy = true),
        ),
      );
    }

    // Mode Nhost — gerbang login, lalu peran dibaca dari database.
    return ValueListenableBuilder<sesi.SessionState>(
      valueListenable: sesi.AppSession.state,
      builder: (context, s, _) {
        if (!s.isSignedIn) {
          return MasukScreen(onSignedIn: _tarikSesi);
        }

        // Sudah login tapi belum terhubung ke rumah mana pun → aktivasi dulu.
        // Pengurus dikecualikan: akunnya dibuat DEV di Console, bukan lewat
        // kode undangan.
        if (s.perluAktivasi && !s.isPengurus) {
          return AktivasiScreen(onSelesai: _tarikSesi, onKeluar: _keluar);
        }

        if (s.isPengurus && !_lihatSebagaiWarga) {
          return PengurusShell(
            mode: widget.mode,
            onKeluar: _keluar,
            aksiLihatWarga: (
              label: 'Lihat sebagai warga',
              aksi: () => setState(() => _lihatSebagaiWarga = true),
            ),
          );
        }

        final AksiPeran? kembali = s.isPengurus
            ? (
                label: 'Kembali ke tampilan pengurus',
                aksi: () => setState(() => _lihatSebagaiWarga = false),
              )
            : null;

        return AppShell(
          mode: widget.mode,
          onKeluar: _keluar,
          aksiPeran: kembali,
        );
      },
    );
  }
}
