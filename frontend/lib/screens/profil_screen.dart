import 'package:flutter/material.dart';

import '../models/data_rows.dart';
import '../models/status_kind.dart';
import '../services/app_session.dart' as sesi;
import '../services/data_gateway.dart';
import '../services/nhost_config.dart';
import '../theme/app_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/async_block.dart';
import '../widgets/gradient_header.dart';
import '../widgets/status_chip.dart';
import 'aksi_peran.dart';
import 'inventaris_screen.dart';
import 'ronda_screen.dart';

/// Profil warga: identitas, kontak, ubah data, keluar.
///
/// Tidak ada istilah dapur ("Nhost", "kNhostEnabled", "data live") di layar ini
/// — warga tidak perlu tahu backend mana yang menyalakan datanya. Peran warga
/// juga tidak ditukar dari sini: peran datang dari database saat login.
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({
    super.key,
    required this.onKeluar,
    this.aksiPeran,
    required this.mode,
  });

  /// Keluar dari sesi. Layar ini menanyakan konfirmasi dulu.
  final VoidCallback onKeluar;

  /// Tombol peran opsional ([AksiPeran]) — `null` untuk warga biasa.
  final AksiPeran? aksiPeran;

  final AppMode mode;

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  /// Naik setiap profil tersimpan → [AsyncBlock] menarik ulang dari database.
  int _versi = 0;

  /// Data terakhir yang tampil di kartu identitas. Diisi oleh builder
  /// [AsyncBlock] supaya tombol "Ubah profil" membuka formulir berisi data
  /// yang sama — bukan formulir kosong. `null` selama data belum termuat.
  ProfilRow? _terakhir;

  Future<void> _ubah(ProfilRow profil) async {
    final isian = await showModalBottomSheet<_IsianProfil>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _FormProfil(awal: profil),
    );
    if (isian == null || !mounted) return;

    try {
      await Rt54Data.simpanProfil(
        nama: isian.nama,
        nomorRumah: isian.nomorRumah,
        nomorKk: isian.nomorKk,
        kontak: isian.kontak,
        kontakDarurat: isian.kontakDarurat,
      );
      if (!mounted) return;
      setState(() => _versi++);
      _pesan(
        widget.mode.isNhost
            ? 'Profil tersimpan.'
            : 'Mode data contoh — perubahan tidak disimpan.',
      );
    } catch (e) {
      if (!mounted) return;
      _pesan(pesanRamah(e));
    }
  }

  Future<void> _konfirmasiKeluar() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk lagi dengan email dan kata sandi untuk membuka '
          'aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ya == true) widget.onKeluar();
  }

  void _pesan(String teks) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));

  @override
  Widget build(BuildContext context) {
    final nama = Rt54Data.sapaanNama().trim();
    final rumah = Rt54Data.nomorRumah().trim();
    final identitas = [
      nama.isEmpty ? 'Warga' : nama,
      if (rumah.isNotEmpty) rumah,
    ].join(' · ');
    final pengurus = sesi.AppSession.now.isPengurus;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        GradientHeader(
          greeting: 'Profil',
          name: identitas,
          child: SaldoCard(
            label: 'Peran',
            value: pengurus ? 'Pengurus RT' : 'Warga RT',
            badge: StatusChip(
              pengurus ? StatusKind.terverifikasi : StatusKind.umum,
              onDark: true,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            0,
            AppSpacing.screen,
            28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AsyncBlock<ProfilRow>(
                key: ValueKey(_versi),
                future: Rt54Data.profil,
                builder: (context, profil) {
                  // Simpan untuk tombol "Ubah profil" di kartu Akun; tanpa
                  // setState — nilainya dibaca saat tombol ditekan.
                  _terakhir = profil;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Caption('Data warga'),
                      SectionCard(
                        title: 'Identitas',
                        action: 'Ubah',
                        onAction: () => _ubah(profil),
                        children: [
                          AppListRow(
                            title: 'Nama',
                            trailing: Text(
                              _teks(profil.nama),
                              style: AppText.rowTitle,
                            ),
                          ),
                          AppListRow(
                            title: 'Nomor rumah',
                            trailing: Text(
                              _teks(profil.nomorRumah),
                              style: AppText.rowTitle,
                            ),
                          ),
                          if (_terisi(profil.nomorKk))
                            AppListRow(
                              title: 'Nomor KK',
                              trailing: Text(
                                _teks(profil.nomorKk),
                                style: AppText.rowTitle,
                              ),
                            ),
                          AppListRow(
                            title: 'Kontak',
                            trailing: Text(
                              _teks(profil.kontak),
                              style: AppText.rowTitle,
                            ),
                          ),
                          AppListRow(
                            title: 'Kontak darurat',
                            trailing: Text(
                              _teks(profil.kontakDarurat),
                              style: AppText.rowTitle,
                            ),
                          ),
                        ],
                      ),
                      if (!_terisi(profil.kontakDarurat))
                        const _Catatan(
                          'Nomor kontak darurat belum diisi. Nomor ini dipakai '
                          'pengurus kalau ada keadaan darurat di rumahmu.',
                        ),
                    ],
                  );
                },
              ),

              const _Caption('Rumah & kegiatan'),
              AsyncBlock<KeluargaRow?>(
                future: Rt54Data.rumahSaya,
                builder: (context, kk) {
                  if (kk == null) {
                    return const _Catatan(
                      'Akunmu belum terhubung ke rumah mana pun. Minta kode '
                      'undangan rumahmu ke ketua RT lewat WhatsApp, lalu '
                      'buka layar Aktivasi.',
                    );
                  }
                  final rumah = kk.rumah;
                  return SectionCard(
                    title: rumah.nomorRumah.isEmpty
                        ? 'Rumah saya'
                        : 'Rumah ${rumah.nomorRumah}',
                    badge: Text(
                      '${kk.anggota.length} orang',
                      style: AppText.miniLabel,
                    ),
                    children: [
                      AppListRow(
                        title: 'Kepala keluarga',
                        trailing: Text(
                          _teks(rumah.namaKepala),
                          style: AppText.rowTitle,
                        ),
                      ),
                      if (rumah.punyaKode)
                        AppListRow(
                          title: 'Kode undangan rumah',
                          subtitle: 'Bagikan ke anggota keluargamu sendiri '
                              'yang belum punya akun',
                          trailing: Text(
                            rumah.kode,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                              color: AppColors.accentDark,
                            ),
                          ),
                        ),
                      for (final a in kk.anggota)
                        AppListRow(
                          title: a.nama,
                          subtitle: '${a.labelHubungan} · NIK ${a.nikSamar}',
                          trailing: a.punyaAkun
                              ? const Icon(
                                  Icons.verified_outlined,
                                  size: 17,
                                  color: AppColors.ok,
                                )
                              : const Icon(
                                  Icons.person_outline,
                                  size: 17,
                                  color: AppColors.hint,
                                ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const RondaScreen()),
                ),
                icon: const Icon(Icons.nightlight_outlined, size: 18),
                label: const Text('Jadwal ronda'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const InventarisScreen(),
                  ),
                ),
                icon: const Icon(Icons.handshake_outlined, size: 18),
                label: const Text('Inventaris & peminjaman'),
              ),

              const _Caption('Akun'),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.aksiPeran != null) ...[
                      OutlinedButton(
                        onPressed: widget.aksiPeran!.aksi,
                        child: Text(widget.aksiPeran!.label),
                      ),
                      const SizedBox(height: 10),
                    ],
                    FilledButton(
                      onPressed: _terakhir == null
                          ? null
                          : () => _ubah(_terakhir!),
                      child: const Text('Ubah profil'),
                    ),
                    const SizedBox(height: 10),
                    if (widget.mode.isNhost)
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.danger,
                        ),
                        onPressed: _konfirmasiKeluar,
                        child: const Text('Keluar'),
                      ),
                  ],
                ),
              ),

              if (!widget.mode.isNhost)
                const _Catatan(
                  'Aplikasi sedang berjalan dengan data contoh (offline). '
                  'Perubahan profil belum tersimpan ke database.',
                ),
            ],
          ),
        ),
      ],
    );
  }

  static bool _terisi(String? nilai) => (nilai ?? '').trim().isNotEmpty;

  static String _teks(String? nilai) => _terisi(nilai) ? nilai!.trim() : '—';
}

/// Isian dari formulir ubah profil.
class _IsianProfil {
  const _IsianProfil({
    required this.nama,
    required this.nomorRumah,
    this.nomorKk,
    this.kontak,
    this.kontakDarurat,
  });

  final String nama;
  final String nomorRumah;
  final String? nomorKk;
  final String? kontak;
  final String? kontakDarurat;
}

class _FormProfil extends StatefulWidget {
  const _FormProfil({required this.awal});

  final ProfilRow awal;

  @override
  State<_FormProfil> createState() => _FormProfilState();
}

class _FormProfilState extends State<_FormProfil> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _rumah;
  late final TextEditingController _kk;
  late final TextEditingController _kontak;
  late final TextEditingController _darurat;

  @override
  void initState() {
    super.initState();
    final a = widget.awal;
    _nama = TextEditingController(text: a.nama);
    _rumah = TextEditingController(text: a.nomorRumah);
    _kk = TextEditingController(text: a.nomorKk ?? '');
    _kontak = TextEditingController(text: a.kontak ?? '');
    _darurat = TextEditingController(text: a.kontakDarurat ?? '');
  }

  @override
  void dispose() {
    for (final c in [_nama, _rumah, _kk, _kontak, _darurat]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Ubah profil', style: AppText.sectionTitle),
              const SizedBox(height: 4),
              Text(
                'Peran, status verifikasi, dan data iuran tidak bisa diubah '
                'dari sini.',
                style: AppText.rowSubtitle,
              ),
              const SizedBox(height: 20),
              _Field(
                label: 'Nama lengkap',
                controller: _nama,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Nama tidak boleh kosong' : null,
              ),
              _Field(
                label: 'Nomor rumah',
                hint: 'contoh: A-07',
                controller: _rumah,
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Nomor rumah tidak boleh kosong'
                    : null,
              ),
              _Field(label: 'Nomor KK (opsional)', controller: _kk),
              _Field(
                label: 'Nomor kontak',
                hint: 'contoh: 0812xxxxxxx',
                controller: _kontak,
                keyboardType: TextInputType.phone,
                validator: _cekNomor,
              ),
              _Field(
                label: 'Kontak darurat',
                hint: 'nomor yang bisa dihubungi pengurus',
                controller: _darurat,
                keyboardType: TextInputType.phone,
                validator: _cekNomor,
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: _simpan, child: const Text('Simpan')),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _cekNomor(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null; // opsional
    final angka = t.replaceAll(RegExp(r'[^0-9]'), '');
    if (angka.length < 8) return 'Nomor terlalu pendek';
    return null;
  }

  void _simpan() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _IsianProfil(
        nama: _nama.text.trim(),
        nomorRumah: _rumah.text.trim(),
        nomorKk: _kk.text.trim(),
        kontak: _kontak.text.trim(),
        kontakDarurat: _darurat.text.trim(),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.hint,
    this.validator,
    this.keyboardType,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.fieldLabel),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            validator: validator,
            keyboardType: keyboardType,
            style: AppText.body,
            decoration: InputDecoration(hintText: hint),
          ),
        ],
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(text.toUpperCase(), style: AppText.miniLabel),
    );
  }
}

/// Catatan kecil berlatar tipis — bukan kartu, bukan peringatan.
class _Catatan extends StatelessWidget {
  const _Catatan(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: AppText.rowSubtitle)),
        ],
      ),
    );
  }
}
