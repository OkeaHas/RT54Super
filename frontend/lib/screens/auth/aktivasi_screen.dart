import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/data_rows.dart';
import '../../services/app_session.dart';
import '../../services/auth_service.dart';
import '../../services/data_gateway.dart';
import '../../theme/app_tokens.dart';

/// Layar **Aktivasi akun** — gerbang antara "punya akun" dan "boleh memakai".
///
/// Warga yang baru mendaftar statusnya `belum_aktif`: ia sudah bisa login
/// (email + kata sandi) tetapi belum terhubung ke rumah mana pun. Di layar ini
/// ia memasukkan **kode undangan rumahnya** + **NIK-nya sendiri**.
///
/// Yang menilai kode dan NIK adalah trigger `public.proses_klaim()` di
/// PostgreSQL (lihat `nhost/migrasi-03-aktivasi.sql`), jadi layar ini tidak
/// pernah menerima galat mentah — hanya `status` + `pesan` dari server.
class AktivasiScreen extends StatefulWidget {
  const AktivasiScreen({super.key, required this.onSelesai, this.onKeluar});

  /// Dipanggil setelah aktivasi berhasil — induk memuat ulang sesi.
  final VoidCallback onSelesai;

  /// Keluar dari akun (tidak jadi memakai kode milik rumah ini).
  final VoidCallback? onKeluar;

  @override
  State<AktivasiScreen> createState() => _AktivasiScreenState();
}

class _AktivasiScreenState extends State<AktivasiScreen> {
  final _kode = TextEditingController();
  final _nama = TextEditingController();
  final _nik = TextEditingController();

  bool _sibuk = false;
  HasilAktivasi? _hasil;

  @override
  void initState() {
    super.initState();
    // Nama dari akun Auth dipakai sebagai isian awal — warga tinggal betulkan
    // kalau berbeda dari yang tertulis di buku RT.
    final nama = AuthService().user?.displayName ?? '';
    if (nama.isNotEmpty) _nama.text = nama;
  }

  @override
  void dispose() {
    _kode.dispose();
    _nama.dispose();
    _nik.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    FocusScope.of(context).unfocus();

    final kode = _kode.text.trim();
    final nama = _nama.text.trim();
    final nik = _nik.text.trim();

    if (kode.isEmpty) {
      setState(
        () => _hasil = const HasilAktivasi(
          status: 'gagal',
          pesan: 'Kode undangan wajib diisi.',
        ),
      );
      return;
    }
    if (nik.isNotEmpty && nik.length != 16) {
      setState(
        () => _hasil = const HasilAktivasi(
          status: 'gagal',
          pesan: 'NIK harus 16 angka.',
        ),
      );
      return;
    }

    setState(() {
      _sibuk = true;
      _hasil = null;
    });

    try {
      final hasil = await Rt54Data.aktivasi(kode: kode, nama: nama, nik: nik);
      if (!mounted) return;

      if (hasil.berhasil) {
        await muatSesi();
        if (!mounted) return;
        setState(() {
          _sibuk = false;
          _hasil = hasil;
        });
        widget.onSelesai();
        return;
      }

      setState(() {
        _sibuk = false;
        _hasil = hasil;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sibuk = false;
        _hasil = HasilAktivasi(status: 'gagal', pesan: _rapikan(e));
      });
    }
  }

  String _rapikan(Object e) {
    final teks = e.toString();
    if (teks.contains('permission') || teks.contains('denied')) {
      return 'Belum bisa menyimpan. Pastikan sudah masuk dengan akun yang '
          'baru kamu daftarkan.';
    }
    return teks.length > 180 ? '${teks.substring(0, 180)}…' : teks;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            const SizedBox(height: 20),
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                gradient: AppColors.headerWarga,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: const Icon(Icons.key_outlined, color: AppColors.onHeader),
            ),
            const SizedBox(height: 16),
            const Text('Aktivasi akun', style: AppText.headerName),
            const SizedBox(height: 6),
            Text(
              'Masukkan kode undangan yang dikirim pengurus RT. Kode itu milik '
              'rumahmu — satu kode untuk satu rumah (KK).',
              style: AppText.rowSubtitle,
            ),
            const SizedBox(height: 20),
            const Text('KODE UNDANGAN', style: AppText.fieldLabel),
            const SizedBox(height: 6),
            _Field(
              controller: _kode,
              hint: 'ABCD-EFGH',
              kapital: TextCapitalization.characters,
            ),
            const SizedBox(height: 14),
            const Text(
              'NAMA LENGKAP (SIAPA YANG AKTIF)',
              style: AppText.fieldLabel,
            ),
            const SizedBox(height: 6),
            _Field(controller: _nama, hint: 'Budi Santoso'),
            const SizedBox(height: 14),
            const Text('NIK — 16 ANGKA', style: AppText.fieldLabel),
            const SizedBox(height: 6),
            _Field(controller: _nik, hint: '6471xxxxxxxxxxxx', angka: true),
            const SizedBox(height: 8),
            Text(
              'NIK diketik pemiliknya sendiri, bukan oleh pengurus. NIK dipakai '
              'sekali untuk menandai siapa di rumah itu yang memakai akun ini — '
              'anggota lain boleh punya akun sendiri dengan NIK masing-masing.',
              style: AppText.rowSubtitle,
            ),
            if (_hasil != null) ..._kotakPesan(_hasil!),
            const SizedBox(height: 18),
            SizedBox(
              height: 46,
              child: FilledButton(
                onPressed: _sibuk ? null : _kirim,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                ),
                child: _sibuk
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.onHeader,
                        ),
                      )
                    : const Text(
                        'Aktifkan',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Belum punya kode? Hubungi pengurus RT 54 — mereka menerbitkan '
              'kode per rumah dari data buku RT.',
              style: AppText.rowSubtitle,
            ),
            if (widget.onKeluar != null) ...[
              const SizedBox(height: 14),
              Center(
                child: TextButton(
                  onPressed: _sibuk ? null : widget.onKeluar,
                  child: const Text(
                    'Keluar dari akun ini',
                    style: AppText.sectionAction,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _kotakPesan(HasilAktivasi h) {
    final sukses = h.berhasil;
    final warna = sukses ? AppColors.ok : AppColors.bad;
    return [
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: sukses ? AppColors.okSoft : AppColors.badSoft,
          border: Border.all(color: warna.withValues(alpha: .28)),
          borderRadius: BorderRadius.circular(AppRadius.field),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              sukses ? Icons.check_circle_outline : Icons.info_outline,
              size: 18,
              color: warna,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                h.pesan.isEmpty
                    ? (sukses ? 'Aktivasi berhasil.' : 'Aktivasi gagal.')
                    : h.pesan,
                style: AppText.body,
              ),
            ),
          ],
        ),
      ),
    ];
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    this.angka = false,
    this.kapital = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String hint;
  final bool angka;
  final TextCapitalization kapital;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textCapitalization: kapital,
      maxLength: angka ? 16 : null,
      keyboardType: angka ? TextInputType.number : null,
      inputFormatters: angka ? [FilteringTextInputFormatter.digitsOnly] : null,
      style: AppText.body,
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        hintStyle: AppText.rowSubtitle,
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
      ),
    );
  }
}
