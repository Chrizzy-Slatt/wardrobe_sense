import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:wardrobe_sense/features/wardrobe/data/models/wardrobe_item_model.dart';
import 'package:wardrobe_sense/features/wardrobe/presentation/screens/wardrobe_item_edit_screen.dart';
import 'package:wardrobe_sense/features/wardrobe/data/models/wardrobe_enums.dart';
import 'package:wardrobe_sense/features/wardrobe/presentation/providers/wardrobe_providers.dart';
import '../../../../core/network/image_url_resolver.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

final class WardrobeItemDetailArgs {
  const WardrobeItemDetailArgs({
    required this.userId,
    required this.itemId,
  });

  final String userId;
  final String itemId;

  @override
  bool operator ==(Object other) {
    return other is WardrobeItemDetailArgs &&
        other.userId == userId &&
        other.itemId == itemId;
  }

  @override
  int get hashCode => Object.hash(userId, itemId);
}

final wardrobeItemDetailProvider =
    FutureProvider.autoDispose.family<
      WardrobeItemModel,
      WardrobeItemDetailArgs
    >((ref, args) {
      final repository = ref.read(wardrobeRepositoryProvider);
      return repository.getItem(userId: args.userId, itemId: args.itemId);
    });

class WardrobeItemDetailScreen extends ConsumerWidget {
  const WardrobeItemDetailScreen({
    super.key,
    required this.itemId,
    this.userId,
  });

  final String itemId;
  final String? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolvedUserId =
        userId ?? ref.watch(authControllerProvider).userId;

    if (resolvedUserId == null) {
      return const _SessionRequiredView();
    }

    final args = WardrobeItemDetailArgs(
      userId: resolvedUserId,
      itemId: itemId,
    );

    final asyncItem = ref.watch(
      wardrobeItemDetailProvider(args),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Item Details'),
        actions: [
          _WardrobeItemActions(
              userId: resolvedUserId,
              itemId: itemId,
            ),
        ],
      ),
      body: asyncItem.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stackTrace) {
          return _DetailErrorView(
            onRetry: () {
              ref.invalidate(
                wardrobeItemDetailProvider(args),
              );
            },
          );
        },
        data: (item) {
          return _WardrobeItemDetailContent(
            item: item,
          );
        },
      ),
    );
  }
}

enum _WardrobeItemAction {
  edit,
  markAsWorn,
  archive,
  restore,
}

class _WardrobeItemActions extends ConsumerWidget {
  const _WardrobeItemActions({
    required this.userId,
    required this.itemId,
  });

  final String userId;
  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemAsync = ref.watch(
      wardrobeItemDetailProvider(
        WardrobeItemDetailArgs(
          userId: userId,
          itemId: itemId,
        ),
      ),
    );

    if (itemAsync is! AsyncData<WardrobeItemModel>) {
      return const SizedBox.shrink();
    }

    final item = itemAsync.value;

    return PopupMenuButton<_WardrobeItemAction>(
      tooltip: 'Item actions',
      onSelected: (action) {
        switch (action) {
          case _WardrobeItemAction.edit:
            _edit(context, ref, item);
          case _WardrobeItemAction.markAsWorn:
            _markAsWorn(context, ref);
          case _WardrobeItemAction.archive:
            _archive(context, ref);
          case _WardrobeItemAction.restore:
            _restore(context, ref);
        }
      },
      itemBuilder: (context) {
        if (item.status == WardrobeItemStatus.archived) {
          return const [
            PopupMenuItem(
              value: _WardrobeItemAction.edit,
              child: Text('Edit'),
            ),
            PopupMenuItem(
              value: _WardrobeItemAction.restore,
              child: Text('Restore'),
            ),
          ];
        }

        return const [
          PopupMenuItem(
            value: _WardrobeItemAction.edit,
            child: Text('Edit'),
          ),
          PopupMenuItem(
            value: _WardrobeItemAction.markAsWorn,
            child: Text('Mark as worn'),
          ),
          PopupMenuItem(
            value: _WardrobeItemAction.archive,
            child: Text('Archive'),
          ),
        ];
      },
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    WardrobeItemModel item,
  ) async {
    final updatedItem = await Navigator.of(context).push<WardrobeItemModel>(
      MaterialPageRoute(
        builder: (_) {
          return WardrobeItemEditScreen(
            item: item,
            userId: userId,
          );
        },
      ),
    );

    if (updatedItem == null) {
      return;
    }

    ref.invalidate(
      wardrobeItemDetailProvider(
        WardrobeItemDetailArgs(
          userId: userId,
          itemId: itemId,
        ),
      ),
    );

    ref.invalidate(
      wardrobeListControllerProvider(userId),
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Item updated.'),
      ),
    );
  }
  Future<void> _markAsWorn(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await _runWithProgress(
      context: context,
      operation: () async {
        final repository = ref.read(wardrobeRepositoryProvider);

        await repository.recordWear(
          userId: userId,
          itemId: itemId,
        );

        ref.invalidate(
          wardrobeItemDetailProvider(
            WardrobeItemDetailArgs(
              userId: userId,
              itemId: itemId,
            ),
          ),
        );

        ref.invalidate(
          wardrobeListControllerProvider(userId),
        );
      },
      successMessage: 'Item marked as worn.',
    );
  }

  Future<void> _archive(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Archive item?'),
          content: const Text(
            'This item will be hidden from your active wardrobe. '
            'You can restore it later.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Archive'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    await _runWithProgress(
      context: context,
      operation: () async {
        final repository = ref.read(wardrobeRepositoryProvider);

        await repository.archiveItem(
          userId: userId,
          itemId: itemId,
        );

        ref.invalidate(
          wardrobeListControllerProvider(userId),
        );
      },
      successMessage: 'Item archived.',
      onSuccess: () {
        if (context.mounted) {
          Navigator.of(context).pop();
        }
      },
    );
  }

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await _runWithProgress(
      context: context,
      operation: () async {
        final repository = ref.read(wardrobeRepositoryProvider);

        await repository.restoreItem(
          userId: userId,
          itemId: itemId,
        );

        ref.invalidate(
          wardrobeItemDetailProvider(
            WardrobeItemDetailArgs(
              userId: userId,
              itemId: itemId,
            ),
          ),
        );

        ref.invalidate(
          wardrobeListControllerProvider(userId),
        );
      },
      successMessage: 'Item restored.',
    );
  }

  Future<void> _runWithProgress({
    required BuildContext context,
    required Future<void> Function() operation,
    required String successMessage,
    VoidCallback? onSuccess,
  }) async {
    if (!context.mounted) {
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return const AlertDialog(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Text('Updating wardrobe...'),
              ),
            ],
          ),
        );
      },
    );

    try {
      await operation();

      if (!context.mounted) {
        return;
      }

      Navigator.of(context).pop();

      if (onSuccess != null) {
        onSuccess();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    } catch (_) {
      if (!context.mounted) {
        return;
      }

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update this wardrobe item.'),
        ),
      );
    }
  }
}
class _WardrobeItemDetailContent extends StatelessWidget {
  const _WardrobeItemDetailContent({
    required this.item,
  });

  final WardrobeItemModel item;

  @override
  Widget build(BuildContext context) {
    final image = item.images.isNotEmpty
        ? item.images.first
        : null;

    final rawUrl = image?.url ??
        (image?.objectKey.startsWith('http://') == true ||
         image?.objectKey.startsWith('https://') == true
            ? image?.objectKey
            : null);
    final imageUrl = resolveImageUrl(rawUrl);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        20,
        20,
        20,
        32,
      ),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 1,
            child: ColoredBox(
              color: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest,
              child: imageUrl != null
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) {
                        return const _ImagePlaceholder();
                      },
                    )
                  : const _ImagePlaceholder(),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          item.name,
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              label: Text(
                _categoryLabel(item),
              ),
            ),
            if (item.isFavorite)
              const Chip(
                avatar: Icon(
                  Icons.favorite_rounded,
                  size: 16,
                ),
                label: Text('Favorite'),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _DetailRow(
                  label: 'Color',
                  value: item.primaryColor,
                ),
                _DetailRow(
                  label: 'Pattern',
                  value: _enumLabel(item.pattern.name),
                ),
                if (item.material != null)
                  _DetailRow(
                    label: 'Material',
                    value: item.material!,
                  ),
                if (item.style != null)
                  _DetailRow(
                    label: 'Style',
                    value: _enumLabel(item.style!.name),
                  ),
                if (item.size != null)
                  _DetailRow(
                    label: 'Size',
                    value: item.size!,
                  ),
                if (item.brand != null)
                  _DetailRow(
                    label: 'Brand',
                    value: item.brand!,
                  ),
                _DetailRow(
                  label: 'Times worn',
                  value: item.wearCount.toString(),
                ),
                _DetailRow(
                  label: 'Status',
                  value: _enumLabel(item.status.name),
                  isLast: true,
                ),
              ],
            ),
          ),
        ),
        if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notes',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(item.notes!),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  static String _categoryLabel(
    WardrobeItemModel item,
  ) {
    return _enumLabel(item.category.name);
  }

  static String _enumLabel(String value) {
    return value
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}'
                  '${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: isLast ? 0 : 14,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(
                    color: Colors.black54,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailErrorView extends StatelessWidget {
  const _DetailErrorView({
    required this.onRetry,
  });

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 56,
            ),
            const SizedBox(height: 16),
            Text(
              'Couldn\'t load this item',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Check your connection and try again.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionRequiredView extends StatelessWidget {
  const _SessionRequiredView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Item Details'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                'Sign in to view this item',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        Icons.checkroom_outlined,
        size: 64,
        color: Theme.of(context)
            .colorScheme
            .onSurfaceVariant,
      ),
    );
  }
}