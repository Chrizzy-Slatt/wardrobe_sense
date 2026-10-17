import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../shared/widgets/floating_glass_container.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_motion.dart';

class FloatingNavItem {
  const FloatingNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.isAccent = false,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool isAccent;
}

/// ANTIGRAVITY Floating Navigation Dock.
///
/// Weightless frosted glass pill dock hovering 24px above bottom safe area:
/// - FloatingGlassContainer with 16px blur, translucent white veil, and ultra-soft shadow.
/// - Gliding obsidian pill active indicator (#111111).
/// - Minimal icons and JetBrains Mono typographic labels and active indicators.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    required this.items,
    required this.currentIndex,
    required this.onSelected,
    super.key,
  });

  final List<FloatingNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + bottom),
      child: FloatingGlassContainer(
        borderRadius: BorderRadius.circular(999),
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final segment = constraints.maxWidth / items.length;
            return Stack(
              children: [
                // Gliding obsidian pill active indicator
                AnimatedPositioned(
                  duration: AppMotion.slow,
                  curve: AppMotion.expoOut,
                  left: segment * currentIndex,
                  top: 0,
                  width: segment,
                  height: constraints.maxHeight,
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryInkLight,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: _NavButton(
                          item: items[i],
                          selected: i == currentIndex,
                          isStylist: i == 3,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onSelected(i);
                          },
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
    this.isStylist = false,
  });

  final FloatingNavItem item;
  final bool selected;
  final VoidCallback onTap;
  final bool isStylist;

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? AppColors.lightCanvas : AppColors.secondaryMutedText;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.05 : 1.0,
                    duration: AppMotion.slow,
                    curve: AppMotion.backOut,
                    child: Icon(
                      selected ? item.selectedIcon : item.icon,
                      size: 20,
                      color: color,
                    ),
                  ),
                  if (isStylist && !selected)
                    Positioned(
                      top: -1,
                      right: -3,
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: AppColors.acidVolt,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.label,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 9.5,
                      letterSpacing: 0.5,
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 3),
                    Container(
                      width: 3,
                      height: 3,
                      decoration: BoxDecoration(
                        color: isStylist
                            ? AppColors.acidVolt
                            : AppColors.lightCanvas,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

