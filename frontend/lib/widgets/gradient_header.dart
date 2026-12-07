import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Header utama: identitas warga + saldo kas paling depan.
///
/// Mode pengurus memakai gradien lebih gelap supaya peran langsung terbaca
/// dari warna, bukan hanya dari teks.
class GradientHeader extends StatelessWidget {
  const GradientHeader({
    super.key,
    required this.greeting,
    required this.name,
    this.pengurus = false,
    this.child,
  });

  final String greeting;
  final String name;
  final bool pengurus;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: pengurus ? AppColors.headerPengurus : AppColors.headerWarga,
        // Baris aksen 2px — penanda "layanan publik" khas IDDS.
        border: const Border(
          bottom: BorderSide(color: AppColors.headerBar, width: 2),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(greeting, style: AppText.headerGreeting),
          Text(name, style: AppText.headerName),
          if (child != null) Padding(padding: const EdgeInsets.only(top: 14), child: child!),
        ],
      ),
    );
  }
}

/// Kartu kaca tembus di dalam header: angka besar di kiri, penanda di kanan.
/// Isi kanan bebas — boleh label + angka, boleh label + chip status.
class SaldoCard extends StatelessWidget {
  const SaldoCard({
    super.key,
    required this.label,
    required this.value,
    this.trailingLabel,
    this.trailingValue,
    this.badge,
  });

  final String label;
  final String value;
  final String? trailingLabel;
  final String? trailingValue;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final hasTrailing = trailingLabel != null || trailingValue != null || badge != null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.headerGlass,
        border: Border.all(color: AppColors.headerGlassLine),
        borderRadius: BorderRadius.circular(AppRadius.saldo),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label.toUpperCase(), style: AppText.saldoLabel),
                Text(value, style: AppText.saldoValue),
              ],
            ),
          ),
          if (hasTrailing)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (trailingLabel != null) Text(trailingLabel!.toUpperCase(), style: AppText.saldoLabel),
                if (badge != null) Padding(padding: const EdgeInsets.only(top: 3), child: badge!),
                if (trailingValue != null)
                  Text(trailingValue!, style: AppText.saldoValue.copyWith(fontSize: 15)),
              ],
            ),
        ],
      ),
    );
  }
}
