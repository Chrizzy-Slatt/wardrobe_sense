import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/design.dart';
import '../providers/shop_providers.dart';

class CatalogFilterSheet extends ConsumerWidget {
  const CatalogFilterSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.raised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => const CatalogFilterSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(productFilterProvider);

    final sortOptions = [
      ('featured', 'Featured & Curated'),
      ('newest', 'Newest Arrivals'),
      ('price_asc', 'Price: Low to High'),
      ('price_desc', 'Price: High to Low'),
      ('rating', 'Top Customer Rated'),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.hairlineStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'FILTER & SORT',
                style: AppType.label(
                  size: 13,
                  weight: FontWeight.w800,
                  color: AppColors.bone,
                  tracking: 1.5,
                ),
              ),
              Pressable(
                onTap: () {
                  ref.read(productFilterProvider.notifier).reset();
                  Navigator.of(context).pop();
                },
                child: Text(
                  'Reset All',
                  style: AppType.label(
                    size: 11,
                    color: AppColors.acid,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          Text(
            'Sort By',
            style: AppType.body(
              13.5,
              weight: FontWeight.w600,
              color: AppColors.boneDim,
            ),
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: sortOptions.map((opt) {
              final isSelected = filter.sort == opt.$1;
              return AppChip(
                label: opt.$2,
                selected: isSelected,
                onTap: () {
                  ref.read(productFilterProvider.notifier).setSort(opt.$1);
                },
              );
            }).toList(),
          ),

          const SizedBox(height: 28),

          AppButton(
            label: 'Apply Filters',
            variant: AppButtonVariant.filled,
            expand: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
