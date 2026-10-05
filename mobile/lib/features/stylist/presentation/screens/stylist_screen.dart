import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/image_url_resolver.dart';
import '../../../../shared/widgets/buttons/primary_button.dart';
import '../../../../shared/widgets/buttons/secondary_button.dart';
import '../../../../shared/widgets/feedback/empty_state.dart';
import '../../../../shared/widgets/feedback/loading_state.dart';
import '../providers/stylist_providers.dart';

class StylistScreen extends ConsumerStatefulWidget {
  const StylistScreen({super.key});

  @override
  ConsumerState<StylistScreen> createState() => _StylistScreenState();
}

class _StylistScreenState extends ConsumerState<StylistScreen> {
  final _occasions = const [
    ('CASUAL', 'Casual'),
    ('CAMPUS', 'Campus'),
    ('WORK', 'Work'),
    ('DINNER', 'Dinner'),
    ('PARTY', 'Party'),
    ('SPORT', 'Sport'),
  ];

  final _styles = const [
    ('CASUAL', 'Casual'),
    ('STREETWEAR', 'Streetwear'),
    ('SMART_CASUAL', 'Smart Casual'),
    ('FORMAL', 'Formal'),
    ('MINIMAL', 'Minimal'),
    ('VINTAGE', 'Vintage'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(outfitGeneratorProvider);
      if (!state.hasOutfits && !state.isLoading) {
        ref.read(outfitGeneratorProvider.notifier).generate();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final state = ref.watch(outfitGeneratorProvider);
    final notifier = ref.read(outfitGeneratorProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'WARDROBE INTELLIGENCE',
              style: theme.textTheme.labelSmall?.copyWith(
                letterSpacing: 1.5,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            Text(
              'Stylist & Outfits',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmarks_outlined),
            tooltip: 'Saved Outfits',
            onPressed: () => context.push('/stylist/saved'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Context Controls Header
              _buildContextSelector(theme, colorScheme, state, notifier),
              const SizedBox(height: 20),

              // Generator Results
              if (state.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: LoadingState(message: 'Assembling optimal looks...'),
                )
              else if (state.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 48,
                          color: colorScheme.error,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          state.error!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        PrimaryButton(
                          label: 'Retry',
                          onPressed: () => notifier.generate(),
                        ),
                      ],
                    ),
                  ),
                )
              else if (!state.hasOutfits)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: EmptyState(
                    title: 'No Matching Outfits',
                    message: state.selectedStyle != null || state.temperatureC <= 18
                        ? 'No outfits matched your current filters (such as style "${state.selectedStyle ?? 'current'}" or cold weather requiring outerwear). Try resetting filters!'
                        : 'Add more tops, bottoms, and footwear to your digital wardrobe so our stylist can create complete outfits.',
                    actionLabel: state.selectedStyle != null || state.temperatureC <= 18
                        ? 'Reset Filters'
                        : 'Add Garment',
                    onAction: () {
                      if (state.selectedStyle != null || state.temperatureC <= 18) {
                        notifier.setStyle(null);
                        notifier.setTemperature(25.0);
                        notifier.setOccasion('CASUAL');
                        notifier.generate();
                      } else {
                        context.push('/wardrobe/add');
                      }
                    },
                  ),
                )
              else
                _buildOutfitDisplay(theme, colorScheme, state, notifier),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContextSelector(
    ThemeData theme,
    ColorScheme colorScheme,
    OutfitGeneratorState state,
    OutfitGeneratorNotifier notifier,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'OCCASION',
                style: theme.textTheme.labelSmall?.copyWith(
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              Text(
                '${state.temperatureC.round()}°C',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _occasions.map((occ) {
                final isSelected = state.selectedOccasion == occ.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(occ.$2),
                    selected: isSelected,
                    onSelected: (val) {
                      notifier.setOccasion(val ? occ.$1 : null);
                      notifier.generate();
                    },
                    selectedColor: colorScheme.onSurface,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? colorScheme.surface
                          : colorScheme.onSurface,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'STYLE TARGET',
            style: theme.textTheme.labelSmall?.copyWith(
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _styles.map((sty) {
                final isSelected = state.selectedStyle == sty.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(sty.$2),
                    selected: isSelected,
                    onSelected: (val) {
                      notifier.setStyle(val ? sty.$1 : null);
                      notifier.generate();
                    },
                    selectedColor: colorScheme.onSurface,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? colorScheme.surface
                          : colorScheme.onSurface,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutfitDisplay(
    ThemeData theme,
    ColorScheme colorScheme,
    OutfitGeneratorState state,
    OutfitGeneratorNotifier notifier,
  ) {
    final outfit = state.currentOutfit!;
    final total = state.recommendations.length;
    final current = state.currentIndex + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Navigation & Score row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.onSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${outfit.score.round()}% MATCH',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.surface,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Look $current of $total',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.6),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: state.currentIndex > 0
                      ? () => notifier.selectOutfit(state.currentIndex - 1)
                      : null,
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: state.currentIndex < total - 1
                      ? () => notifier.selectOutfit(state.currentIndex + 1)
                      : null,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Garments Grid
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: outfit.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final item = outfit.items[index];
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(alpha: 0.2),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: resolveImageUrl(item.imageUrl) != null
                        ? Image.network(
                            resolveImageUrl(item.imageUrl)!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) {
                              return Center(
                                child: Icon(
                                  _categoryIcon(item.category),
                                  color: colorScheme.onSurface
                                      .withValues(alpha: 0.4),
                                  size: 24,
                                ),
                              );
                            },
                          )
                        : Center(
                            child: Icon(
                              _categoryIcon(item.category),
                              color: colorScheme.onSurface
                                  .withValues(alpha: 0.4),
                              size: 24,
                            ),
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.category.toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                            color:
                                colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.name,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            item.primaryColor,
                            if (item.style != null) item.style,
                          ].join(' • '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color:
                                colorScheme.onSurface.withValues(alpha: 0.6),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),

        // Editorial Explanation Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.onSurface.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'STYLIST RATIONALE',
                style: theme.textTheme.labelSmall?.copyWith(
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                outfit.explanation,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                  color: colorScheme.onSurface.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Visual Breakdown Percentages
        _buildBreakdownSection(theme, colorScheme, outfit.matchPercentages),
        const SizedBox(height: 24),

        // Actions: Save / Wear Today / Regenerate
        PrimaryButton(
          label: 'Save This Look',
          icon: Icons.bookmark_add_outlined,
          onPressed: () async {
            try {
              await ref.read(savedOutfitsProvider.notifier).saveOutfit(
                    name: '${state.selectedOccasion ?? 'Casual'} Look',
                    signature: outfit.signature,
                    score: outfit.score,
                    matchPercentages: {
                      'styleMatch': outfit.matchPercentages.styleMatch,
                      'colorHarmony': outfit.matchPercentages.colorHarmony,
                      'occasionMatch': outfit.matchPercentages.occasionMatch,
                      'weatherMatch': outfit.matchPercentages.weatherMatch,
                      'personalPreference':
                          outfit.matchPercentages.personalPreference,
                    },
                    explanation: outfit.explanation,
                    occasion: state.selectedOccasion,
                    style: state.selectedStyle,
                    items: outfit.items
                        .map((i) => {
                              'itemId': i.id,
                              'slot': i.category,
                            })
                        .toList(),
                  );
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Outfit saved to your looks!')),
              );
            } catch (e) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to save outfit: $e')),
              );
            }
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Regenerate',
                icon: Icons.refresh_outlined,
                onPressed: () => notifier.generate(isRegenerate: true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildBreakdownSection(
    ThemeData theme,
    ColorScheme colorScheme,
    dynamic match,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'COMPATIBILITY METRICS',
          style: theme.textTheme.labelSmall?.copyWith(
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: 10),
        _buildMetricBar(
            theme, colorScheme, 'Style Affinity', match.styleMatch),
        const SizedBox(height: 6),
        _buildMetricBar(
            theme, colorScheme, 'Color Harmony', match.colorHarmony),
        const SizedBox(height: 6),
        _buildMetricBar(
            theme, colorScheme, 'Occasion Fit', match.occasionMatch),
        const SizedBox(height: 6),
        _buildMetricBar(
            theme, colorScheme, 'Weather Match', match.weatherMatch),
        const SizedBox(height: 6),
        _buildMetricBar(
            theme, colorScheme, 'Personal Taste', match.personalPreference),
      ],
    );
  }

  Widget _buildMetricBar(
    ThemeData theme,
    ColorScheme colorScheme,
    String label,
    int percentage,
  ) {
    return Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.7),
              fontSize: 12,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: percentage / 100.0,
              minHeight: 6,
              backgroundColor:
                  colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              valueColor: AlwaysStoppedAnimation<Color>(
                percentage >= 80
                    ? colorScheme.onSurface
                    : colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 36,
          child: Text(
            '$percentage%',
            textAlign: TextAlign.end,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  IconData _categoryIcon(String category) {
    switch (category.toUpperCase()) {
      case 'TOPS':
        return Icons.checkroom_outlined;
      case 'BOTTOMS':
        return Icons.airline_seat_legroom_extra_outlined;
      case 'FOOTWEAR':
        return Icons.roller_skating_outlined;
      case 'OUTERWEAR':
        return Icons.dry_cleaning_outlined;
      case 'ACCESSORIES':
        return Icons.watch_outlined;
      default:
        return Icons.checkroom_outlined;
    }
  }
}
