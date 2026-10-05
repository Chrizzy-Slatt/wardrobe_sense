import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/image_url_resolver.dart';
import '../../../../shared/widgets/dialogs/confirm_dialog.dart';
import '../../../../shared/widgets/feedback/empty_state.dart';
import '../../../../shared/widgets/feedback/loading_state.dart';
import '../providers/stylist_providers.dart';

class SavedOutfitsScreen extends ConsumerWidget {
  const SavedOutfitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final savedState = ref.watch(savedOutfitsProvider);
    final notifier = ref.read(savedOutfitsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Looks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => notifier.refresh(),
          ),
        ],
      ),
      body: savedState.when(
        loading: () => const LoadingState(message: 'Loading saved looks...'),
        error: (err, _) => Center(
          child: Text('Failed to load looks: $err'),
        ),
        data: (outfits) {
          if (outfits.isEmpty) {
            return const EmptyState(
              title: 'No Saved Looks Yet',
              message:
                  'Use the AI Stylist to generate tailored outfits and save your favorites here.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            itemCount: outfits.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final outfit = outfits[index];

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            outfit.name ?? 'Custom Look',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            outfit.isFavorite
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                            color: outfit.isFavorite
                                ? colorScheme.onSurface
                                : colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                          onPressed: () {
                            notifier.toggleFavorite(
                                outfit.id, !outfit.isFavorite);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final confirmed = await ConfirmDialog.show(
                              context,
                              title: 'Delete Saved Look',
                              message:
                                  'Are you sure you want to remove this look from your saved collection?',
                              confirmLabel: 'Delete',
                              isDestructive: true,
                            );
                            if (confirmed) {
                              await notifier.deleteOutfit(outfit.id);
                            }
                          },
                        ),
                      ],
                    ),
                    if (outfit.explanation != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        outfit.explanation!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    // Horizontal Garment Thumbnails
                    SizedBox(
                      height: 52,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: outfit.items.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, iIndex) {
                          final item = outfit.items[iIndex];
                          return Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: colorScheme.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: colorScheme.outlineVariant
                                    .withValues(alpha: 0.2),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: resolveImageUrl(item.imageUrl) != null
                                ? Image.network(
                                    resolveImageUrl(item.imageUrl)!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) {
                                      return Center(
                                        child: Text(
                                          item.slot.substring(0, 1),
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: colorScheme.onSurface
                                                .withValues(alpha: 0.5),
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                : Center(
                                    child: Text(
                                      item.slot.substring(0, 1),
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: colorScheme.onSurface
                                            .withValues(alpha: 0.5),
                                      ),
                                    ),
                                  ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Wear stats & Wear Today button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Worn ${outfit.wearCount} ${outfit.wearCount == 1 ? 'time' : 'times'}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () async {
                            await notifier.recordWear(outfit.id);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Logged outfit wear for today! Wardrobe wear counts updated.'),
                                ),
                              );
                            }
                          },
                          child: const Text('Wear Today'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
