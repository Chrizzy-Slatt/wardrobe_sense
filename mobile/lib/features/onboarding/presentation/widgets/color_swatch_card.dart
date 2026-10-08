import 'package:flutter/material.dart';

import '../../../../design/design.dart';

/// A sensory luxury color swatch tile with tactile depth and 3D border lighting.
class ColorSwatchCard extends StatelessWidget {
  const ColorSwatchCard({
    super.key,
    required this.name,
    required this.color,
    required this.shadeDescription,
    required this.isSelected,
    required this.onTap,
  });

  final String name;
  final Color color;
  final String shadeDescription;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLightColor = color.computeLuminance() > 0.55;

    return Pressable(
      onTap: onTap,
      scale: 0.96,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: AppMotion.expoOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.surface.withValues(alpha: 0.95)
              : AppColors.raised.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.acid : AppColors.hairline,
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.acid.withValues(alpha: 0.12),
                    blurRadius: 14,
                    spreadRadius: -2,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            // Tactile 3D Color Disc
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(
                  color: isSelected
                      ? AppColors.acid
                      : (isLightColor
                          ? const Color(0x33000000)
                          : const Color(0x33FFFFFF)),
                  width: isSelected ? 2.0 : 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: isSelected
                  ? Center(
                      child: Icon(
                        Icons.check,
                        size: 18,
                        color: isLightColor
                            ? AppColors.voidBlack
                            : AppColors.acid,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.body(
                      13,
                      weight: FontWeight.w700,
                      color: isSelected ? AppColors.bone : AppColors.boneDim,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    shadeDescription,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.body(
                      11,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

