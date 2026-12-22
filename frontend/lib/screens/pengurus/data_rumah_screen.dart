import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/data_rows.dart';
import '../../services/data_gateway.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/async_block.dart';
import '../../widgets/gradient_header.dart';

/// **Data Rumah** — daftar rumah (KK) beserta kode undangannya.
///
/// Inti alur onboarding: pengurus menyalin data dari buku RT **satu baris per
/// rumah**, bukan satu baris per orang. Kode undangan terbit otomatis di
/// database dan dibagikan lewat WA; warga yang memakai kode itu mendaftarkan
/// akunnya sendiri (dan NIK-nya sendiri) di layar Aktivasi.
class DataRumahScreen extends StatefulWidget {
  const DataRumahScreen({super.key});

  @override
  State<DataRumahScreen> createState() => _DataRumahScreenState();
}

class _DataRumahScreenState extends State<DataRumahScreen> {
  /// Dinaikkan setiap kali data perlu ditarik ulang; `ValueKey` pada
  /// [AsyncBlock] memaksa state-nya dibangun ulang dengan future yang baru.
  int _versi = 0;

  void _muatUlang() => setState(() => _versi++);

  Future<void> _salin(String kode) async {
    await Clipboard.setData(ClipboardData(text: kode));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kode $kode disalin — kirim ke warga lewat WA.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _ubahRumah(RumahRow r) async {
    final nomor = TextEditingController(text: r.nomorRumah);
    final kepala = TextEditingController(text: r.namaKepala);
    final kk = TextEditingController(text: r.nomorKk ?? '');

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah data rumah'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomor,
                style: AppText.body,
                decoration: const InputDecoration(labelText: 'Nomor rumah'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: kepala,
                style: AppText.body,
                decoration:
                    const InputDecoration(labelText: 'Nama kepala keluarga'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: kk,
                style: AppText.body,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nomor KK (16 angka, boleh dikosongkan)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (simpan != true) return;
    if (nomor.text.trim().isEmpty || kepala.text.trim().isEmpty) return;

    try {
      await Rt54Data.ubahRumah(
        id: r.id,
        nomorRumah: nomor.text.trim(),
        namaKepala: kepala.text.trim(),
        nomorKk: kk.text.trim(),
      );
      if (!mounted) return;
      _muatUlang();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data rumah diperbarui.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  Future<void> _hapusRumah(RumahRow r) async {
    final label = r.nomorRumah.isEmpty ? 'rumah ini' : r.nomorRumah;
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus rumah?'),
        content: Text(
          'Data rumah $label (termasuk daftar anggota & kode undangannya) '
          'akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.bad),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya != true) return;

    try {
      await Rt54Data.hapusRumah(r.id);
      if (!mounted) return;
      _muatUlang();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Rumah $label dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  Future<void> _kodeBaru(RumahRow r) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Terbitkan kode baru?'),
        content: Text(
          'Kode lama untuk ${r.nomorRumah.isEmpty ? 'rumah ini' : r.nomorRumah} '
          'langsung tidak berlaku, jadi warga yang belum aktivasi harus '
          'dikirimi kode yang baru.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Terbitkan'),
          ),
        ],
      ),
    );
    if (ya != true) return;

    try {
      await Rt54Data.kodeBaru(r.id);
      if (!mounted) return;
      _muatUlang();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  Future<void> _tambahRumah() async {
    final nomor = TextEditingController();
    final kepala = TextEditingController();
    final kk = TextEditingController();

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah rumah'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomor,
                style: AppText.body,
                decoration: const InputDecoration(
                  labelText: 'Nomor rumah',
                  hintText: 'A-12',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: kepala,
                style: AppText.body,
                decoration: const InputDecoration(
                  labelText: 'Nama kepala keluarga',
                  hintText: 'Budi Santoso',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: kk,
                style: AppText.body,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nomor KK (16 angka, boleh dikosongkan)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (simpan != true) return;
    if (nomor.text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Nomor rumah wajib diisi.')));
      return;
    }

    try {
      await Rt54Data.tambahRumah(
        nomorRumah: nomor.text.trim(),
        namaKepala: kepala.text.trim(),
        nomorKk: kk.text.trim(),
      );
      if (!mounted) return;
      _muatUlang();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rumah ditambahkan — kodenya sudah terbit.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  /// Lengkapi satu orang (NIK) di sebuah KK — istri/anak yang sudah ada di
  /// buku RT tetapi belum punya akun aplikasi. Tanpa ini, data anggota hanya
  /// bisa diisi lewat Console.
  Future<void> _tambahAnggota(RumahRow r) async {
    final nama = TextEditingController();
    final nik = TextEditingController();
    var hubungan = 'lain';

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text(
            'Tambah anggota · ${r.nomorRumah.isEmpty ? 'rumah ini' : r.nomorRumah}',
            style: AppText.sectionTitle,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nama,
                  style: AppText.body,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama lengkap',
                    hintText: 'Siti Aminah',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: nik,
                  style: AppText.body,
                  keyboardType: TextInputType.number,
                  maxLength: 16,
                  decoration: const InputDecoration(
                    labelText: 'NIK (16 angka, boleh dikosongkan)',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: hubungan,
                  decoration: const InputDecoration(labelText: 'Hubungan'),
                  items: const [
                    DropdownMenuItem(value: 'kepala', child: Text('Kepala keluarga')),
                    DropdownMenuItem(value: 'istri', child: Text('Istri')),
                    DropdownMenuItem(value: 'anak', child: Text('Anak')),
                    DropdownMenuItem(value: 'lain', child: Text('Anggota lain')),
                  ],
                  onChanged: (v) => setDialog(() => hubungan = v ?? 'lain'),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Anak di bawah 13 tahun tidak perlu akun aplikasi — cukup '
                  'tercatat di sini.',
                  style: AppText.rowSubtitle,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (simpan != true) return;
    if (nama.text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama anggota wajib diisi.')),
      );
      return;
    }
    final nikBersih = nik.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (nikBersih.isNotEmpty && nikBersih.length != 16) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('NIK harus 16 angka.')),
      );
      return;
    }

    try {
      await Rt54Data.tambahAnggota(
        keluargaId: r.id,
        nama: nama.text.trim(),
        nik: nikBersih,
        hubungan: hubungan,
      );
      if (!mounted) return;
      _muatUlang();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${nama.text.trim()} ditambahkan ke KK ini.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const GradientHeader(
            pengurus: true,
            greeting: 'Data Rumah',
            name: 'KK · KODE UNDANGAN · ANGGOTA',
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
                const SizedBox(height: 20),
                const AppCard(
                  child: Text(
                    'Satu baris = satu rumah. Kode undangan di bawah dikirim ke '
                    'keluarga lewat WA; mereka yang mendaftarkan akun dan '
                    'mengisi NIK masing-masing.',
                    style: AppText.bodyMuted,
                  ),
                ),
                const SizedBox(height: 14),
                AsyncBlock<List<RumahRow>>(
                  key: ValueKey(_versi),
                  future: Rt54Data.daftarRumah,
                  builder: (context, list) {
                    if (list.isEmpty) {
                      return const AppCard(
                        child: Text(
                          'Belum ada rumah terdaftar. Tekan "Tambah rumah" '
                          'untuk memasukkan data pertama dari buku RT.',
                          style: AppText.bodyMuted,
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [for (final r in list) _kartuRumah(r)],
                    );
                  },
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _tambahRumah,
                  icon: const Icon(Icons.add_home_outlined, size: 18),
                  label: const Text('Tambah rumah'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuRumah(RumahRow r) {
    final judul = [
      if (r.nomorRumah.isNotEmpty) r.nomorRumah,
      if (r.namaKepala.isNotEmpty) r.namaKepala,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        title: judul.isEmpty ? 'Rumah tanpa nomor' : judul,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.field),
              border: Border.all(color: AppColors.accentSoftLine),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    r.punyaKode ? r.kode : 'kode belum terbit',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                      color: AppColors.accentDark,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Salin kode',
                  onPressed: r.punyaKode ? () => _salin(r.kode) : null,
                  icon: const Icon(Icons.copy_all_outlined, size: 20),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          AppListRow(
            title: 'Anggota terdaftar',
            trailing: Text(
              '${r.jumlahAnggota} orang · ${r.jumlahAktif} akun aktif',
              style: AppText.rowTitle,
            ),
          ),
          AppListRow(
            title: 'Kode berlaku sampai',
            trailing: Text(
              r.kodeKedaluwarsa == null
                  ? '—'
                  : '${r.kodeKedaluwarsa!.day}/${r.kodeKedaluwarsa!.month}/'
                        '${r.kodeKedaluwarsa!.year}',
              style: AppText.rowTitle,
            ),
          ),
          AppListRow(
            title: 'Nomor KK',
            trailing: Text(
              (r.nomorKk ?? '').trim().isEmpty ? '—' : r.nomorKk!,
              style: AppText.rowTitle,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _kodeBaru(r),
                  child: const Text('Kode baru'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () => _tambahAnggota(r),
                  child: const Text('+ Anggota'),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Ubah rumah',
                onPressed: () => _ubahRumah(r),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Hapus rumah',
                onPressed: () => _hapusRumah(r),
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.bad,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
