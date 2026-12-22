import 'package:flutter/material.dart';

import '../../services/app_session.dart';
import '../../services/auth_service.dart';
import '../../theme/app_tokens.dart';

/// Layar masuk — hanya muncul di mode Nhost saat belum ada sesi.
///
/// Satu layar dua peran: **Masuk** (email + kata sandi) dan **Daftar** baru.
/// Pendaftaran memakai role `warga`; pengurus ditetapkan lewat kolom
/// `users.role` + role Hasura (lihat `nhost/hasura-permissions.md`).
class MasukScreen extends StatefulWidget {
  const MasukScreen({super.key, this.onSignedIn});

  final VoidCallback? onSignedIn;

  @override
  State<MasukScreen> createState() => _MasukScreenState();
}

class _MasukScreenState extends State<MasukScreen> {
  final _auth = AuthService();
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  final _nama = TextEditingController();

  bool _daftar = false;
  bool _sibuk = false;
  String? _pesan;

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    _nama.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (_email.text.trim().isEmpty || _sandi.text.isEmpty) {
      setState(() => _pesan = 'Email dan kata sandi wajib diisi.');
      return;
    }

    setState(() {
      _sibuk = true;
      _pesan = null;
    });

    try {
      if (_daftar) {
        await _auth.daftar(
          email: _email.text.trim(),
          password: _sandi.text,
          nama: _nama.text.trim().isEmpty ? null : _nama.text.trim(),
        );
      } else {
        await _auth.masuk(email: _email.text.trim(), password: _sandi.text);
      }
      await muatSesi();
      if (!mounted) return;
      widget.onSignedIn?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() => _pesan = _rapikan(e));
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  String _rapikan(Object e) {
    final teks = e.toString();
    if (teks.contains('invalid-email-password')) {
      return 'Email atau kata sandi salah.';
    }
    if (teks.contains('email-already-in-use')) {
      return 'Email ini sudah terdaftar — coba masuk.';
    }
    if (teks.contains('password-too-short')) {
      return 'Kata sandi minimal 8 karakter.';
    }
    if (teks.contains('unverified-user')) {
      return 'Email belum diverifikasi. Cek kotak masukmu.';
    }
    if (teks.contains('SocketException') ||
        teks.contains('Failed host lookup') ||
        teks.contains('ClientException') ||
        teks.contains('TimeoutException')) {
      return 'Server tidak bisa dihubungi. Periksa koneksi internet lalu coba lagi.';
    }
    return teks.length > 160 ? '${teks.substring(0, 160)}…' : teks;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            const SizedBox(height: 28),
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                gradient: AppColors.headerWarga,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: const Icon(
                Icons.home_work_outlined,
                color: AppColors.onHeader,
              ),
            ),
            const SizedBox(height: 16),
            const Text('RT 54 Super', style: AppText.headerName),
            const SizedBox(height: 4),
            Text(
              _daftar
                  ? 'Buat akun warga — pakai email aktif.'
                  : 'Masuk untuk melihat iuran, kas, dan laporan.',
              style: AppText.rowSubtitle,
            ),
            const SizedBox(height: 22),
            if (_daftar) ...[
              const Text('NAMA LENGKAP', style: AppText.fieldLabel),
              const SizedBox(height: 6),
              _Field(controller: _nama, hint: 'Budi Santoso'),
              const SizedBox(height: 14),
            ],
            const Text('EMAIL', style: AppText.fieldLabel),
            const SizedBox(height: 6),
            _Field(
              controller: _email,
              hint: 'nama@email.com',
              keyboard: TextInputType.emailAddress,
            ),
            const SizedBox(height: 14),
            const Text('KATA SANDI', style: AppText.fieldLabel),
            const SizedBox(height: 6),
            _Field(
              controller: _sandi,
              hint: 'minimal 8 karakter',
              obscure: true,
            ),
            if (_pesan != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.badSoft,
                  border: Border.all(
                    color: AppColors.bad.withValues(alpha: .25),
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.field),
                ),
                child: Text(_pesan!, style: AppText.rowSubtitle),
              ),
            ],
            const SizedBox(height: 20),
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
                    : Text(
                        _daftar ? 'Daftar' : 'Masuk',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: GestureDetector(
                onTap: _sibuk
                    ? null
                    : () => setState(() {
                        _daftar = !_daftar;
                        _pesan = null;
                      }),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    _daftar
                        ? 'Sudah punya akun? Masuk'
                        : 'Belum punya akun? Daftar',
                    style: AppText.sectionAction,
                  ),
                ),
              ),
            ),
            if (!_daftar) ...[
              const SizedBox(height: 4),
              Center(
                child: Text(
                  'Sudah daftar? Setelah masuk, masukkan kode undangan rumahmu '
                  'untuk mengaktifkan akun.',
                  textAlign: TextAlign.center,
                  style: AppText.rowSubtitle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    this.obscure = false,
    this.keyboard,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      style: AppText.body,
      decoration: InputDecoration(
        hintText: hint,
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
