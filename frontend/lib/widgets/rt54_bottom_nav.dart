import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class Rt54NavItem {
  const Rt54NavItem({required this.label, this.icon, this.activeIcon});

  final String label;

  /// Kalau null, item digambar sebagai titik — bentuk placeholder yang dipakai
  /// di file sketch (di sketch tidak ada aset ikon). Aplikasi asli lewatkan ikon.
  final IconData? icon;
  final IconData? activeIcon;
}

/// Navigasi bawah: putih, garis atas tipis, tab aktif berwarna aksen dan tebal.
class Rt54BottomNav extends StatelessWidget {
  const Rt54BottomNav({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
  });

  final List<Rt54NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _NavButton(
                  item: items[i],
                  selected: i == index,
                  onTap: () => onSelect(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.selected, required this.onTap});

  final Rt54NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.muted;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item.icon != null)
              Icon(
                selected ? (item.activeIcon ?? item.icon) : item.icon,
                size: 22,
                color: color,
              )
            else
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: selected ? 22 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: selected ? AppColors.accent : AppColors.lineStrong,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            const SizedBox(height: 3),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.navLabel.copyWith(
                color: color,
                fontWeight: selected ? AppFonts.semibold : AppFonts.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
