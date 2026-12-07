import 'package:flutter/material.dart';

import '../models/data_rows.dart';
import '../models/status_kind.dart';
import '../services/data_gateway.dart';
import '../theme/app_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/async_block.dart';
import '../widgets/status_chip.dart';

/// Daftar lengkap pengumuman RT — pintu masuk dari "Lihat semua" di Beranda.
class PengumumanScreen extends StatelessWidget {
  const PengumumanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengumuman RT')),
      body: AsyncBlock<List<PengumumanRow>>(
        future: Rt54Data.pengumuman,
        builder: (context, rows) {
          if (rows.isEmpty) {
            return const EmptyNote('Belum ada pengumuman.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              12,
              AppSpacing.screen,
              28,
            ),
            children: [
              for (final p in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    onTap: () => bukaPengumuman(context, p),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(p.judul, style: AppText.rowTitle),
                            ),
                            const SizedBox(width: 8),
                            StatusChip(statusKindOf(p.kategori)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(p.preview, style: AppText.rowSubtitle),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(p.waktu, style: AppText.miniLabel),
                            const Spacer(),
                            Text(
                              'Baca',
                              style: AppText.miniLabel.copyWith(
                                color: AppColors.accent,
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: AppColors.accent,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Layar detail satu pengumuman: judul, kategori, waktu, isi utuh.
class PengumumanDetailScreen extends StatelessWidget {
  const PengumumanDetailScreen({super.key, required this.pengumuman});

  final PengumumanRow pengumuman;

  @override
  Widget build(BuildContext context) {
    final isi = pengumuman.isi.trim().isEmpty
        ? pengumuman.preview
        : pengumuman.isi;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengumuman')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          12,
          AppSpacing.screen,
          32,
        ),
        children: [
          Row(
            children: [
              StatusChip(statusKindOf(pengumuman.kategori)),
              const SizedBox(width: 8),
              Expanded(child: Text(pengumuman.waktu, style: AppText.miniLabel)),
            ],
          ),
          const SizedBox(height: 10),
          Text(pengumuman.judul, style: AppText.sectionTitle),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: AppColors.line),
          const SizedBox(height: 12),
          Text(isi, style: AppText.body.copyWith(height: 1.55)),
          const SizedBox(height: 20),
          AppCard(
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 18,
                  color: AppColors.muted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pengumuman ini dibuat oleh pengurus RT 54.',
                    style: AppText.rowSubtitle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Buka detail pengumuman — dipakai Beranda dan tab Info.
void bukaPengumuman(BuildContext context, PengumumanRow p) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PengumumanDetailScreen(pengumuman: p),
    ),
  );
}
