import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../design/design.dart';
import '../providers/shop_providers.dart';

class CatalogFilterSheet extends ConsumerWidget {
  const CatalogFilterSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: AppColors.primaryCanvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.md)),
      ),
      builder: (context) => const CatalogFilterSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(productFilterProvider);

    final sortOptions = [
      ('featured', 'Featured'),
      ('newest', 'Newest Arrivals'),
      ('price_asc', 'Price: Low to High'),
      ('price_desc', 'Price: High to Low'),
      ('rating', 'Top Rated'),
    ];

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24,
              14,
              24,
              MediaQuery.viewInsetsOf(context).bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Single accessible drag handle
                Center(
                  child: Semantics(
                    hidden: true,
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.hairlineStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'FILTER & SORT',
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryTypographyInk,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        ref.read(productFilterProvider.notifier).reset();
                        Navigator.of(context).pop();
                      },
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: Text(
                        'Reset All',
                        style: GoogleFonts.dmMono(
                          fontSize: 11.5,
                          color: AppColors.deepLuxuryAccent,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Text(
                  'Sort By',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondaryMutedText,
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

                const SizedBox(height: 24),

                AppButton(
                  label: 'Apply Filters',
                  variant: AppButtonVariant.filled,
                  showArrow: false,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
