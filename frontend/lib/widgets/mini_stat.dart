import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Tiga angka ringkas berdampingan (Masuk / Keluar / Saldo).
///
/// Lebarnya dibatasi FittedBox: angka rupiah panjang tidak boleh memaksa
/// kolom lain menyusut dan merusak kesejajaran antar-kartu.
class MiniStat extends StatelessWidget {
  const MiniStat({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.stat),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label.toUpperCase(), style: AppText.miniLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppText.miniValue.copyWith(color: valueColor)),
          ),
        ],
      ),
    );
  }
}
