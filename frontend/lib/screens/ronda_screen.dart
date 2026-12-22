import 'package:flutter/material.dart';

import '../models/data_rows.dart';
import '../services/app_session.dart' as sesi;
import '../services/data_gateway.dart';
import '../theme/app_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/async_block.dart';
import '../widgets/gradient_header.dart';

/// **Jadwal Ronda** — siapa jaga kapan.
///
/// Warga melihat seluruh jadwal RT (nama petugas ikut, lewat view
/// `v_jadwal_ronda` di server — warga memang tidak diizinkan membaca baris
/// `warga` milik orang lain). Pengurus boleh menandai kehadiran tiap shift;
/// warga hanya melihat.
class RondaScreen extends StatefulWidget {
  const RondaScreen({super.key});

  @override
  State<RondaScreen> createState() => _RondaScreenState();
}

class _RondaScreenState extends State<RondaScreen> {
  int _versi = 0;

  bool get _pengurus => sesi.AppSession.now.isPengurus;

  Future<void> _tandai(RondaRow r) async {
    final pilih = await showModalBottomSheet<String>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Text(
                'Tandai kehadiran · ${r.namaPetugas}',
                style: AppText.sectionTitle,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text('${r.tanggal} · shift ${r.shift}',
                  style: AppText.bodyMuted),
            ),
            for (final (nilai, label) in const [
              ('hadir', 'Hadir'),
              ('izin', 'Izin'),
              ('alpha', 'Tidak hadir'),
              ('hapus', 'Hapus jadwal'),
            ])
              ListTile(
                title: Text(label, style: AppText.rowTitle),
                trailing: (r.statusHadir ?? '') == nilai
                    ? const Icon(Icons.check, size: 18, color: AppColors.accent)
                    : null,
                onTap: () => Navigator.pop(sheet, nilai),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (pilih == 'hapus') {
      if (!mounted) return;
      final ya = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hapus jadwal ronda?'),
          content: Text('Hapus shift ${r.shift} (${r.namaPetugas})?'),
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
        await Rt54Data.hapusJadwalRonda(r.id);
        if (!mounted) return;
        setState(() => _versi++);
        _pesan('Jadwal ronda dihapus.');
      } catch (e) {
        if (mounted) _pesan(pesanRamah(e));
      }
      return;
    }
    if (pilih == null) return;

    try {
      await Rt54Data.tandaiHadir(id: r.id, status: pilih);
      if (!mounted) return;
      setState(() => _versi++);
      _pesan('${r.namaPetugas}: ${pilih.toUpperCase()} tersimpan.');
    } catch (e) {
      if (!mounted) return;
      _pesan(pesanRamah(e));
    }
  }

  void _pesan(String teks) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _tambahShift() async {
    List<Map<String, String>> warga;
    try {
      warga = await Rt54Data.daftarPetugas();
    } catch (e) {
      if (mounted) _pesan('Gagal memuat daftar warga: $e');
      return;
    }
    if (!mounted) return;
    if (warga.isEmpty) {
      _pesan('Belum ada akun warga aktif.');
      return;
    }

    var tanggal = DateTime.now().add(const Duration(days: 1));
    var shift = 'Malam 1 (22:00 - 01:00)';
    var petugasId = warga.first['id'] ?? '';

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Tambah jadwal ronda'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final pilih = await showDatePicker(
                      context: ctx,
                      initialDate: tanggal,
                      firstDate: DateTime.now().subtract(const Duration(days: 7)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (pilih != null) setModal(() => tanggal = pilih);
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(
                    'Tanggal: ${tanggal.day}/${tanggal.month}/${tanggal.year}',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: shift,
                  decoration: const InputDecoration(labelText: 'Shift'),
                  items: const [
                    DropdownMenuItem(
                      value: 'Malam 1 (22:00 - 01:00)',
                      child: Text('Malam 1 (22:00 - 01:00)'),
                    ),
                    DropdownMenuItem(
                      value: 'Malam 2 (01:00 - 04:00)',
                      child: Text('Malam 2 (01:00 - 04:00)'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModal(() => shift = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: petugasId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Petugas'),
                  items: [
                    for (final w in warga)
                      DropdownMenuItem(
                        value: w['id'],
                        child: Text(
                          '${w['nama']}${(w['rumah'] ?? '').isEmpty ? '' : ' · ${w['rumah']}'}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModal(() => petugasId = v);
                  },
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
    if (simpan != true || petugasId.isEmpty) return;

    try {
      await Rt54Data.tambahJadwalRonda(
        tanggal: tanggal,
        shift: shift,
        userId: petugasId,
      );
      if (!mounted) return;
      setState(() => _versi++);
      _pesan('Jadwal ronda ditambahkan.');
    } catch (e) {
      if (mounted) _pesan('Gagal: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            pengurus: _pengurus,
            greeting: 'Jadwal ronda',
            name: 'SHIFT JAGA LINGKUNGAN',
            child: AsyncBlock<List<RondaRow>>(
              future: Rt54Data.jadwalRonda,
              builder: (context, list) {
                final depan = list.where((r) => !r.sudahDitandai).length;
                return SaldoCard(
                  label: 'Belum ditandai',
                  value: '$depan shift',
                  trailingLabel: 'Total',
                  trailingValue: '${list.length} shift',
                );
              },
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
                const SizedBox(height: 16),
                AppCard(
                  child: Text(
                    _pengurus
                        ? 'Tekan satu baris untuk menandai hadir, izin, atau '
                              'tidak hadir. Warga hanya melihat jadwal ini.'
                        : 'Jadwal ini dibagi rata oleh pengurus RT. Kalau '
                              'kamu tidak bisa di shift-mu, kabari ketua RT '
                              'lewat WhatsApp.',
                    style: AppText.bodyMuted,
                  ),
                ),
                if (_pengurus) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _tambahShift,
                    icon: const Icon(Icons.add_alarm_outlined, size: 18),
                    label: const Text('Tambah jadwal ronda'),
                  ),
                ],
                KeyedSubtree(
                  key: ValueKey('ronda-$_versi'),
                  child: AsyncBlock<List<RondaRow>>(
                    future: Rt54Data.jadwalRonda,
                    builder: (context, list) {
                      if (list.isEmpty) {
                        return const EmptyNote('Belum ada jadwal ronda.');
                      }
                      final perTanggal = <String, List<RondaRow>>{};
                      for (final r in list) {
                        perTanggal.putIfAbsent(r.tanggal, () => []).add(r);
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final e in perTanggal.entries)
                            SectionCard(
                              title: e.key,
                              badge: _hadirRingkas(e.value),
                              children: [
                                for (final r in e.value)
                                  _barisShift(r),
                              ],
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hadirRingkas(List<RondaRow> isi) {
    final sudah = isi.where((r) => r.sudahDitandai).length;
    return Text('$sudah/${isi.length}', style: AppText.miniLabel);
  }

  Widget _barisShift(RondaRow r) {
    return AppListRow(
      title: '${r.namaPetugas}${r.nomorRumah.isEmpty ? '' : ' · ${r.nomorRumah}'}',
      subtitle: 'Shift ${r.shift}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _HadirChip(r.statusHadir),
          if (_pengurus) ...[
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Tandai kehadiran',
              onPressed: () => _tandai(r),
              icon: const Icon(Icons.check_circle_outline, size: 20),
              color: AppColors.accent,
            ),
          ],
        ],
      ),
      onTap: _pengurus ? () => _tandai(r) : null,
    );
  }
}

/// Penanda kehadiran — kecil, teks selalu ada (aman untuk buta warna).
class _HadirChip extends StatelessWidget {
  const _HadirChip(this.status);

  final String? status;

  @override
  Widget build(BuildContext context) {
    final (teks, tinta, latar) = switch ((status ?? '').toLowerCase()) {
      'hadir' => ('HADIR', AppColors.ok, AppColors.okSoft),
      'izin' => ('IZIN', AppColors.warn, AppColors.warnSoft),
      'alpha' => ('ALPA', AppColors.bad, AppColors.badSoft),
      _ => ('BELUM', AppColors.plain, AppColors.plainSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: latar,
        border: Border.all(color: tinta, width: 1.4),
        borderRadius: BorderRadius.circular(AppRadius.badge),
      ),
      child: Text(teks, style: AppText.badge.copyWith(color: tinta)),
    );
  }
}