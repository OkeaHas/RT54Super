import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/data_rows.dart';
import '../models/status_kind.dart';
import '../services/data_gateway.dart';
import '../theme/app_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/async_block.dart';
import '../widgets/gradient_header.dart';
import '../widgets/status_chip.dart';

/// Lapor Masalah: form kirim laporan + riwayat "Laporan saya".
///
/// Daftar dan aksi kirim membaca/menulis lewat [Rt54Data] — Nhost saat ada
/// sesi aktif, data contoh saat belum ada.
class LaporScreen extends StatefulWidget {
  const LaporScreen({super.key});

  @override
  State<LaporScreen> createState() => _LaporScreenState();
}

class _LaporScreenState extends State<LaporScreen> {
  final _kategori = TextEditingController(text: 'Lampu jalan mati');
  final _deskripsi = TextEditingController();
  final _lokasi = TextEditingController(text: 'No. 12');

  /// Dinaikkan setelah kirim sukses supaya daftar dimuat ulang.
  int _versi = 0;
  bool _mengirim = false;

  /// Foto lampiran opsional: byte mentah + nama berkas asal.
  Uint8List? _fotoBytes;
  String? _fotoNama;

  Future<void> _pilihFoto() async {
    final picker = ImagePicker();
    final berkas = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (berkas == null) return;
    final bytes = await berkas.readAsBytes();
    if (!mounted) return;
    setState(() {
      _fotoBytes = bytes;
      _fotoNama = berkas.name;
    });
  }

  @override
  void dispose() {
    _kategori.dispose();
    _deskripsi.dispose();
    _lokasi.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (_deskripsi.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Deskripsi laporan wajib diisi.')),
      );
      return;
    }

    setState(() => _mengirim = true);
    try {
      String? fotoId;
      if (_fotoBytes != null) {
        fotoId = await Rt54Data.unggahBukti(
          bytes: _fotoBytes!,
          namaFile: _fotoNama ?? 'bukti-laporan.jpg',
        );
      }
      await Rt54Data.kirimLaporan(
        kategori: _kategori.text.trim(),
        deskripsi: _deskripsi.text.trim(),
        lokasi: _lokasi.text.trim(),
        fotoId: fotoId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Laporan terkirim.')));
      _deskripsi.clear();
      setState(() {
        _versi++;
        _fotoBytes = null;
        _fotoNama = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengirim laporan: $e')));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const GradientHeader(
          greeting: 'Lapor Masalah',
          name: 'Bantu lingkungan lebih cepat',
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
              const _Caption('Form laporan'),
              AppCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FieldLabel('Kategori'),
                    TextField(
                      controller: _kategori,
                      enabled: !_mengirim,
                      decoration: const InputDecoration(
                        suffixIcon: Icon(Icons.expand_more),
                      ),
                    ),
                    const _FieldLabel('Deskripsi'),
                    TextField(
                      controller: _deskripsi,
                      enabled: !_mengirim,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Tulis keterangan singkat',
                      ),
                    ),
                    const _FieldLabel('Lokasi'),
                    TextField(
                      controller: _lokasi,
                      enabled: !_mengirim,
                      decoration: const InputDecoration(
                        hintText: 'No. rumah / titik acuan',
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: _mengirim ? null : _pilihFoto,
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: Text(
                        _fotoNama == null
                            ? 'Lampirkan foto (opsional)'
                            : 'Ganti foto',
                      ),
                    ),
                    if (_fotoNama != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.image_outlined,
                            size: 16,
                            color: AppColors.ok,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _fotoNama!,
                              style: AppText.miniLabel,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          TextButton(
                            onPressed: _mengirim
                                ? null
                                : () => setState(() {
                                    _fotoBytes = null;
                                    _fotoNama = null;
                                  }),
                            child: const Text('Hapus'),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: _mengirim ? null : _kirim,
                      child: _mengirim
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                              ),
                            )
                          : const Text('Kirim laporan'),
                    ),
                  ],
                ),
              ),

              const _Caption('Laporan saya'),
              KeyedSubtree(
                key: ValueKey(_versi),
                child: AsyncBlock<List<LaporanRow>>(
                  future: Rt54Data.laporanSaya,
                  builder: (context, daftar) {
                    if (daftar.isEmpty) {
                      return const EmptyNote('Belum ada laporan.');
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final l in daftar)
                          SectionCard(
                            title: l.judul,
                            action: l.kode,
                            badge: StatusChip(statusKindOf(l.status)),
                            children: [
                              AppListRow(
                                title: 'Status',
                                trailing: Text(
                                  l.waktu,
                                  style: AppText.rowSubtitle,
                                ),
                              ),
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
