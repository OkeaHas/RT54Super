import 'package:flutter/material.dart';

import '../models/data_rows.dart';
import '../models/status_kind.dart';
import '../services/data_gateway.dart';
import '../theme/app_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/async_block.dart';
import '../widgets/gradient_header.dart';
import '../widgets/status_chip.dart';
import 'pengumuman_screen.dart';

/// Info: daftar lengkap pengumuman RT, chip PENTING di depan.
class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const GradientHeader(greeting: 'Info RT', name: 'Pengumuman resmi'),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            0,
            AppSpacing.screen,
            28,
          ),
          child: AsyncBlock<List<PengumumanRow>>(
            future: Rt54Data.pengumuman,
            builder: (context, rows) {
              if (rows.isEmpty) {
                return const EmptyNote('Belum ada pengumuman.');
              }

              final penting = rows
                  .where((a) => a.kategori.toLowerCase() == 'penting')
                  .toList();
              final umum = rows
                  .where((a) => a.kategori.toLowerCase() == 'umum')
                  .toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (penting.isNotEmpty) ...[
                    const _Caption('Penting'),
                    for (final a in penting)
                      _AnnouncementCard(
                        title: a.judul,
                        body: a.preview,
                        meta: a.waktu,
                        kind: StatusKind.penting,
                        onTap: () => bukaPengumuman(context, a),
                      ),
                  ],
                  if (umum.isNotEmpty) ...[
                    const _Caption('Umum'),
                    for (final a in umum)
                      _AnnouncementCard(
                        title: a.judul,
                        body: a.preview,
                        meta: a.waktu,
                        kind: StatusKind.umum,
                        onTap: () => bukaPengumuman(context, a),
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.title,
    required this.body,
    required this.meta,
    required this.kind,
    required this.onTap,
  });

  final String title;
  final String body;
  final String meta;
  final StatusKind kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppText.rowTitle)),
              const SizedBox(width: 8),
              StatusChip(kind),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            body,
            style: AppText.bodyMuted,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 5),
          Text(meta, style: AppText.miniLabel),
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
