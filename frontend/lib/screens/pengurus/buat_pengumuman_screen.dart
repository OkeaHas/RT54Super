import 'package:flutter/material.dart';

import '../../models/status_kind.dart';
import '../../services/data_gateway.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/status_chip.dart';

/// Buat Pengumuman: judul, isi, kategori penting/umum + pratinjau kartu warga.
class BuatPengumumanScreen extends StatefulWidget {
  const BuatPengumumanScreen({super.key});

  @override
  State<BuatPengumumanScreen> createState() => _BuatPengumumanScreenState();
}

class _BuatPengumumanScreenState extends State<BuatPengumumanScreen> {
  final _judul = TextEditingController();
  final _isi = TextEditingController();
  String _kategori = 'UMUM';
  bool _loading = false;

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (_judul.text.trim().isEmpty || _isi.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Judul dan isi pengumuman wajib diisi.')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await Rt54Data.buatPengumuman(
        judul: _judul.text.trim(),
        isi: _isi.text.trim(),
        kategori: _kategori.toLowerCase(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengumuman terkirim')),
      );
      _judul.clear();
      _isi.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim pengumuman: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = statusKindOf(_kategori);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const GradientHeader(
          pengurus: true,
          greeting: 'Pengurus · Sekretaris',
          name: 'Buat pengumuman',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Caption('Isi pengumuman'),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FieldLabel('Judul'),
                    TextField(
                      controller: _judul,
                      maxLength: 60,
                      decoration: const InputDecoration(
                        hintText: 'Kerja bakti Minggu 07.00',
                        counterText: '',
                      ),
                    ),
                    const _FieldLabel('Isi'),
                    TextField(
                      controller: _isi,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Warga no. rumah 5–25 ikut kerja bakti…',
                      ),
                    ),
                  ],
                ),
              ),

              const _Caption('Kategori'),
              Row(
                children: [
                  for (final k in ['PENTING', 'UMUM']) ...[
                    if (k != 'PENTING') const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _kategori = k),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _kategori == k ? AppColors.accent : AppColors.surface,
                            border: Border.all(
                              color: _kategori == k ? AppColors.accent : AppColors.line,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.button),
                          ),
                          child: Text(
                            k,
                            style: AppText.badge.copyWith(
                              color: _kategori == k ? Colors.white : AppColors.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              const _Caption('Pratinjau di layar warga'),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _judul.text.trim().isEmpty ? 'Judul pengumuman' : _judul.text,
                            style: AppText.rowTitle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(kind),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _isi.text.trim().isEmpty ? 'Isi pengumuman…' : _isi.text,
                      style: AppText.bodyMuted,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              FilledButton(
                onPressed: _loading ? null : _kirim,
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : const Text('Kirim pengumuman'),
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
