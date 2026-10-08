import 'package:flutter/material.dart';

import '../../../../design/design.dart';
import '../../../wardrobe/data/models/wardrobe_enums.dart';

/// Interactive tactile card for a style archetype in onboarding.
class StyleArchetypeCard extends StatelessWidget {
  const StyleArchetypeCard({
    super.key,
    required this.style,
    required this.title,
    required this.vibe,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final WardrobeStyle style;
  final String title;
  final String vibe;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: AppMotion.expoOut,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.surface.withValues(alpha: 0.95)
              : AppColors.raised.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.acid : AppColors.hairline,
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.acid.withValues(alpha: 0.12),
                    blurRadius: 16,
                    spreadRadius: -2,
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.acid.withValues(alpha: 0.15)
                        : AppColors.voidBlack,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.acid.withValues(alpha: 0.5)
                          : AppColors.hairlineStrong,
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: isSelected ? AppColors.acid : AppColors.boneDim,
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? AppColors.acid : Colors.transparent,
                    border: Border.all(
                      color: isSelected ? AppColors.acid : AppColors.faint,
                      width: 1.5,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check,
                          size: 14,
                          color: AppColors.voidBlack,
                        )
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              vibe.toUpperCase(),
              style: AppType.label(
                size: 9,
                weight: FontWeight.w700,
                color: isSelected ? AppColors.acid : AppColors.muted,
                tracking: 1.6,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: AppType.body(
                15,
                weight: FontWeight.w700,
                color: isSelected ? AppColors.bone : AppColors.boneDim,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppType.body(
                12,
                color: AppColors.muted,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

