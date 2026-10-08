import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/network/image_url_resolver.dart';
import '../../../../design/design.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/wardrobe_enums.dart';
import '../../data/models/wardrobe_item_model.dart';
import '../../presentation/providers/wardrobe_providers.dart';
import 'wardrobe_item_edit_screen.dart';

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
      backgroundColor: AppColors.voidBlack,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          context.l10n.itemDetailsTitle,
          style: AppType.display(
            22,
            color: AppColors.bone,
          ),
        ),
        actions: [
          _WardrobeItemActions(
            userId: resolvedUserId,
            itemId: itemId,
          ),
        ],
      ),
      body: asyncItem.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.acid,
          ),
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
      color: AppColors.raised,
      iconColor: AppColors.bone,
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
          return [
            PopupMenuItem(
              value: _WardrobeItemAction.edit,
              child: Text(context.l10n.edit, style: const TextStyle(color: AppColors.bone)),
            ),
            const PopupMenuItem(
              value: _WardrobeItemAction.restore,
              child: Text('Restore', style: TextStyle(color: AppColors.bone)),
            ),
          ];
        }

        return [
          PopupMenuItem(
            value: _WardrobeItemAction.edit,
            child: Text(context.l10n.edit, style: const TextStyle(color: AppColors.bone)),
          ),
          PopupMenuItem(
            value: _WardrobeItemAction.markAsWorn,
            child: Text(context.l10n.markAsWorn, style: const TextStyle(color: AppColors.bone)),
          ),
          PopupMenuItem(
            value: _WardrobeItemAction.archive,
            child: Text(context.l10n.archive, style: const TextStyle(color: AppColors.danger)),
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
          backgroundColor: AppColors.raised,
          title: const Text('Archive item?', style: TextStyle(color: AppColors.bone)),
          content: const Text(
            'This item will be hidden from your active wardrobe. '
            'You can restore it later.',
            style: TextStyle(color: AppColors.muted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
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
      onSuccess: () {
        if (context.mounted) {
          Navigator.of(context).pop();
        }
      },
      successMessage: 'Item archived.',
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
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return const AlertDialog(
          backgroundColor: AppColors.raised,
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.acid,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Text(
                  'Updating wardrobe...',
                  style: TextStyle(color: AppColors.bone),
                ),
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
          backgroundColor: AppColors.danger,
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
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        20,
        16,
        20,
        48,
      ),
      children: [
        TiltCard(
          maxAngle: 0.08,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.hairlineStrong),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: AspectRatio(
                aspectRatio: 1,
                child: ColoredBox(
                  color: AppColors.surface,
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
          ),
        ),
        const SizedBox(height: 24),
        Text(
          item.name,
          style: AppType.display(
            32,
            color: AppColors.bone,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppChip(
              label: _categoryLabel(item),
              selected: true,
            ),
            if (item.isFavorite)
              const AppChip(
                label: 'Favorite',
                selected: false,
              ),
          ],
        ),
        const SizedBox(height: 24),
        GlassSurface(
          radius: 20,
          borderColor: AppColors.hairline,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _DetailRow(
                label: context.l10n.primaryColorLabel,
                value: item.primaryColor,
              ),
              _DetailRow(
                label: 'Pattern',
                value: _enumLabel(item.pattern.name),
              ),
              if (item.material != null)
                _DetailRow(
                  label: context.l10n.materialLabel,
                  value: item.material!,
                ),
              if (item.style != null)
                _DetailRow(
                  label: context.l10n.styleLabel,
                  value: _enumLabel(item.style!.name),
                ),
              if (item.size != null)
                _DetailRow(
                  label: context.l10n.sizeLabel,
                  value: item.size!,
                ),
              if (item.brand != null)
                _DetailRow(
                  label: context.l10n.brandLabel,
                  value: item.brand!,
                ),
              _DetailRow(
                label: context.l10n.timesWorn,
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
        if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          GlassSurface(
            radius: 20,
            borderColor: AppColors.hairline,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notes',
                  style: AppType.label(
                    size: 11,
                    weight: FontWeight.w700,
                    tracking: 1.8,
                    color: AppColors.acid,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.notes!,
                  style: AppType.body(
                    14,
                    color: AppColors.bone,
                    height: 1.5,
                  ),
                ),
              ],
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: AppType.body(
                13,
                color: AppColors.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppType.body(
                13.5,
                weight: FontWeight.w600,
                color: AppColors.bone,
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
              color: AppColors.muted,
            ),
            const SizedBox(height: 16),
            Text(
              'Couldn\'t load this item',
              textAlign: TextAlign.center,
              style: AppType.display(
                26,
                color: AppColors.bone,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Check your connection and try again.',
              textAlign: TextAlign.center,
              style: AppType.body(13.5, color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.bone,
                foregroundColor: AppColors.voidBlack,
              ),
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
      backgroundColor: AppColors.voidBlack,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Item Details',
          style: AppType.display(22, color: AppColors.bone),
        ),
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
                color: AppColors.muted,
              ),
              const SizedBox(height: 16),
              Text(
                'Sign in to view this item',
                textAlign: TextAlign.center,
                style: AppType.display(
                  24,
                  color: AppColors.bone,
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
    return const Center(
      child: Icon(
        Icons.checkroom_outlined,
        size: 64,
        color: AppColors.hairlineStrong,
      ),
    );
  }
}