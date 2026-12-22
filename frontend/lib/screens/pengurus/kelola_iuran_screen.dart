import 'package:flutter/material.dart';

import '../../models/data_rows.dart';
import '../../models/status_kind.dart';
import '../../services/data_gateway.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_card.dart';
import '../../widgets/async_block.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/status_chip.dart';
import '../iuran_screen.dart';

/// Kelola Iuran: pilih KK → tandai lunas, tanpa mengubah angka saldo manual.
/// Saldo selalu turunan riwayat transaksi (PRD §6.2).
class KelolaIuranScreen extends StatefulWidget {
  const KelolaIuranScreen({super.key});

  @override
  State<KelolaIuranScreen> createState() => _KelolaIuranScreenState();
}

class _KelolaIuranScreenState extends State<KelolaIuranScreen> {
  int _bulan = DateTime.now().month;
  int _tahun = DateTime.now().year;
  int _versi = 0;
  String _filter = 'SEMUA';

  final _kategoriKeluar = TextEditingController(text: 'Perbaikan lampu jalan');
  final _jumlahKeluar = TextEditingController();
  final _kategoriMasuk = TextEditingController(text: 'Sumbangan warga');
  final _jumlahMasuk = TextEditingController();
  bool _menyimpan = false;

  @override
  void dispose() {
    _kategoriKeluar.dispose();
    _jumlahKeluar.dispose();
    _kategoriMasuk.dispose();
    _jumlahMasuk.dispose();
    super.dispose();
  }

  static const _filters = ['SEMUA', 'LUNAS', 'BELUM', 'NUNGGAK'];

  void _geserBulan(int delta) {
    final baru = DateTime(_tahun, _bulan + delta, 1);
    setState(() {
      _bulan = baru.month;
      _tahun = baru.year;
      _versi++;
    });
  }

  /// Nilai kolom status PostgreSQL untuk label filter yang dipilih.
  static String _nilaiFilter(String f) => switch (f) {
    'LUNAS' => 'lunas',
    'BELUM' => 'belum',
    'NUNGGAK' => 'menunggak',
    _ => '',
  };

  Future<List<KkRow>> _muat() =>
      Rt54Data.daftarKk(bulan: _bulan, tahun: _tahun);

  Future<void> _tandaiLunas(KkRow kk) async {
    try {
      await Rt54Data.tandaiLunas(
        userId: kk.userId,
        bulan: _bulan,
        tahun: _tahun,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Iuran ${kk.nama} dicatat lunas')));
      setState(() => _versi++);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencatat iuran ${kk.nama}: $e')),
      );
    }
  }

  /// Nominal rupiah tanpa titik/spasi — "150.000" tetap 150000.
  static int _angka(String teks) =>
      int.tryParse(teks.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  Future<void> _simpanPengeluaran() async {
    final jumlah = _angka(_jumlahKeluar.text);
    final kategori = _kategoriKeluar.text.trim();
    if (jumlah <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jumlah pengeluaran belum diisi.')),
      );
      return;
    }
    if (kategori.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kategori pengeluaran wajib diisi.')),
      );
      return;
    }

    setState(() => _menyimpan = true);
    try {
      await Rt54Data.catatPengeluaran(kategori: kategori, jumlah: jumlah);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pengeluaran ${rupiah(jumlah)} dicatat.')),
      );
      _jumlahKeluar.clear();
      setState(() => _versi++);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mencatat pengeluaran: $e')));
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  Future<void> _simpanPemasukan() async {
    final jumlah = _angka(_jumlahMasuk.text);
    final kategori = _kategoriMasuk.text.trim();
    if (jumlah <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jumlah pemasukan belum diisi.')),
      );
      return;
    }
    if (kategori.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kategori pemasukan wajib diisi.')),
      );
      return;
    }

    setState(() => _menyimpan = true);
    try {
      await Rt54Data.catatPemasukan(kategori: kategori, jumlah: jumlah);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pemasukan ${rupiah(jumlah)} dicatat.')),
      );
      _jumlahMasuk.clear();
      setState(() => _versi++);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mencatat pemasukan: $e')));
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: ValueKey(_versi),
      child: AsyncBlock<List<KkRow>>(
        future: _muat,
        builder: (context, kk) {
          final nilai = _nilaiFilter(_filter);
          final tampil = _filter == 'SEMUA'
              ? kk
              : kk.where((k) => k.status == nilai).toList();
          final lunas = kk.where((k) => k.status == 'lunas').length;
          final terkumpul = lunas * 50000;

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              GradientHeader(
                pengurus: true,
                greeting: 'Bendahara · ${bulanPanjang(_bulan)} $_tahun',
                name: 'Catat pembayaran iuran',
                child: SaldoCard(
                  label: 'Terkumpul ${bulanSingkat(_bulan)}',
                  value: rupiah(terkumpul),
                  trailingLabel: 'Lunas',
                  trailingValue: '$lunas/${kk.length} KK',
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
                    const _Caption('Filter status'),
                    SizedBox(
                      height: 32,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _filters.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (context, i) {
                          final f = _filters[i];
                          final aktif = f == _filter;
                          return GestureDetector(
                            onTap: () => setState(() => _filter = f),
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: aktif
                                    ? AppColors.accent
                                    : AppColors.surface,
                                border: Border.all(
                                  color: aktif
                                      ? AppColors.accent
                                      : AppColors.line,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.badge + 6,
                                ),
                              ),
                              child: Text(
                                f,
                                style: AppText.badge.copyWith(
                                  color: aktif ? Colors.white : AppColors.muted,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const _Caption('Daftar KK'),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 2,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < tampil.length; i++) ...[
                            if (i > 0)
                              const Divider(
                                height: 1,
                                thickness: 1,
                                color: AppColors.lineSoft,
                              ),
                            AppListRow(
                              title: tampil[i].nama,
                              subtitle:
                                  'KK ${tampil[i].kode} · '
                                  'No. ${tampil[i].nomorRumah} · '
                                  '${rupiah(50000)}',
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  StatusChip(statusKindOf(tampil[i].status)),
                                  if (tampil[i].status != 'lunas') ...[
                                    const SizedBox(width: 6),
                                    TextButton(
                                      onPressed: () => _tandaiLunas(tampil[i]),
                                      child: const Text('Tandai lunas'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const _Caption('Periode'),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Bulan sebelumnya',
                          onPressed: () => _geserBulan(-1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: Text(
                            '${bulanPanjang(_bulan)} $_tahun',
                            textAlign: TextAlign.center,
                            style: AppText.rowTitle,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Bulan berikutnya',
                          onPressed: () => _geserBulan(1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    const _Caption('Catat pemasukan lain'),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _FieldLabel('Kategori'),
                          TextField(
                            controller: _kategoriMasuk,
                            enabled: !_menyimpan,
                            decoration: const InputDecoration(
                              hintText: 'Sumbangan warga',
                            ),
                          ),
                          const _FieldLabel('Jumlah (Rp)'),
                          TextField(
                            controller: _jumlahMasuk,
                            enabled: !_menyimpan,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(
                              fontSize: 13,
                              fontFeatures: kTabularFigures,
                            ),
                            decoration: const InputDecoration(
                              hintText: '100000',
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.tonal(
                            onPressed: _menyimpan ? null : _simpanPemasukan,
                            child: Text(
                              _menyimpan ? 'Menyimpan...' : 'Simpan pemasukan',
                            ),
                          ),
                        ],
                      ),
                    ),

                    const _Caption('Catat pengeluaran'),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _FieldLabel('Kategori'),
                          TextField(
                            controller: _kategoriKeluar,
                            enabled: !_menyimpan,
                            decoration: const InputDecoration(
                              hintText: 'Perbaikan lampu jalan',
                              suffixIcon: Icon(Icons.expand_more),
                            ),
                          ),
                          const _FieldLabel('Jumlah (Rp)'),
                          TextField(
                            controller: _jumlahKeluar,
                            enabled: !_menyimpan,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(
                              fontSize: 13,
                              fontFeatures: kTabularFigures,
                            ),
                            decoration: const InputDecoration(
                              hintText: '150000',
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: _menyimpan ? null : _simpanPengeluaran,
                            child: _menyimpan
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                    ),
                                  )
                                : const Text('Simpan transaksi'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(text.toUpperCase(), style: AppText.fieldLabel),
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
