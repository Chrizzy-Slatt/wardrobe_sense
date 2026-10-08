import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/image_url_resolver.dart';
import '../../../../design/design.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../../core/localization/l10n_extension.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/models/wardrobe_enums.dart';
import '../../data/models/wardrobe_item_model.dart';
import '../providers/wardrobe_list_controller.dart';
import '../providers/wardrobe_list_state.dart';

enum _WardrobeSortOption {
  recent('createdAt', 'desc'),
  mostWorn('wearCount', 'desc'),
  nameAsc('name', 'asc'),
  leastWorn('wearCount', 'asc');

  const _WardrobeSortOption(this.sortBy, this.sortOrder);
  final String sortBy;
  final String sortOrder;

  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      _WardrobeSortOption.recent => l10n.recentlyAdded,
      _WardrobeSortOption.mostWorn => l10n.mostWorn,
      _WardrobeSortOption.nameAsc => l10n.nameAsc,
      _WardrobeSortOption.leastWorn => l10n.leastWorn,
    };
  }
}

class WardrobeScreen extends ConsumerStatefulWidget {
  const WardrobeScreen({this.userId, super.key});

  final String? userId;

  @override
  ConsumerState<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends ConsumerState<WardrobeScreen> {
  late final TextEditingController _searchController;

  Timer? _searchDebounce;
  WardrobeCategory? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  String? get _effectiveUserId =>
      widget.userId ?? ref.read(authControllerProvider).userId;

  void _onSearchChanged(String value) {
    final userId = _effectiveUserId;

    if (userId == null) {
      return;
    }

    _searchDebounce?.cancel();

    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      final query = value.trim().isEmpty ? null : value.trim();

      ref
          .read(wardrobeListControllerProvider(userId).notifier)
          .applyFilters(
            q: query,
            category: _selectedCategory?.name.toUpperCase(),
            status: null,
            isFavorite: null,
          );
    });
  }

  Future<void> _selectCategory(WardrobeCategory? category) async {
    final userId = _effectiveUserId;

    if (userId == null) {
      return;
    }

    setState(() {
      _selectedCategory = category;
    });

    await ref
        .read(wardrobeListControllerProvider(userId).notifier)
        .applyFilters(
          q: _searchController.text.trim().isEmpty
              ? null
              : _searchController.text.trim(),
          category: category?.name.toUpperCase(),
          status: null,
          isFavorite: null,
        );
  }

  void _onSortSelected(_WardrobeSortOption option) {
    final userId = _effectiveUserId;
    if (userId == null) return;
    ref.read(wardrobeListControllerProvider(userId).notifier).setSort(
          sortBy: option.sortBy,
          sortOrder: option.sortOrder,
        );
  }

  @override
  Widget build(BuildContext context) {
    final userId =
        widget.userId ?? ref.watch(authControllerProvider).userId;

    if (userId == null) {
      return const _SessionRequiredView();
    }

    final asyncState = ref.watch(wardrobeListControllerProvider(userId));

    return asyncState.when(
      loading: () => const _WardrobeLoadingView(),
      error: (error, stackTrace) {
        return _WardrobeErrorView(
          onRetry: () {
            ref.read(wardrobeListControllerProvider(userId).notifier).refresh();
          },
        );
      },
      data: (data) {
        return _WardrobeListView(
          state: data,
          userId: userId,
          searchController: _searchController,
          selectedCategory: _selectedCategory,
          onSearchChanged: _onSearchChanged,
          onCategorySelected: _selectCategory,
          onSortSelected: _onSortSelected,
          onRefresh: () {
            return ref
                .read(wardrobeListControllerProvider(userId).notifier)
                .refresh();
          },
          onLoadMore: () {
            return ref
                .read(wardrobeListControllerProvider(userId).notifier)
                .loadMore();
          },
        );
      },
    );
  }
}

class _WardrobeListView extends StatelessWidget {
  const _WardrobeListView({
    required this.state,
    required this.userId,
    required this.searchController,
    required this.selectedCategory,
    required this.onSearchChanged,
    required this.onCategorySelected,
    required this.onSortSelected,
    required this.onRefresh,
    required this.onLoadMore,
  });

  final WardrobeListState state;
  final String? userId;
  final TextEditingController searchController;
  final WardrobeCategory? selectedCategory;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<WardrobeCategory?> onCategorySelected;
  final ValueChanged<_WardrobeSortOption> onSortSelected;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onLoadMore;

  @override
  Widget build(BuildContext context) {
    final hasItems = state.items.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.acid,
            backgroundColor: AppColors.raised,
            onRefresh: onRefresh,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverAppBar.large(
                  backgroundColor: AppColors.voidBlack,
                  expandedHeight: 140,
                  title: Text(
                    context.l10n.myWardrobe,
                    style: AppType.display(
                      34,
                      color: AppColors.bone,
                    ),
                  ),
                  actions: [
                    PopupMenuButton<_WardrobeSortOption>(
                      icon: const Icon(Icons.sort_rounded, color: AppColors.bone),
                      tooltip: context.l10n.sortWardrobeTooltip,
                      color: AppColors.raised,
                      onSelected: onSortSelected,
                      itemBuilder: (context) => [
                        CheckedPopupMenuItem(
                          value: _WardrobeSortOption.recent,
                          checked: state.sortBy == 'createdAt' &&
                              state.sortOrder == 'desc',
                          child: Text(_WardrobeSortOption.recent.localizedLabel(context.l10n), style: AppType.body(13)),
                        ),
                        CheckedPopupMenuItem(
                          value: _WardrobeSortOption.mostWorn,
                          checked: state.sortBy == 'wearCount' &&
                              state.sortOrder == 'desc',
                          child: Text(_WardrobeSortOption.mostWorn.localizedLabel(context.l10n), style: AppType.body(13)),
                        ),
                        CheckedPopupMenuItem(
                          value: _WardrobeSortOption.nameAsc,
                          checked:
                              state.sortBy == 'name' && state.sortOrder == 'asc',
                          child: Text(_WardrobeSortOption.nameAsc.localizedLabel(context.l10n), style: AppType.body(13)),
                        ),
                        CheckedPopupMenuItem(
                          value: _WardrobeSortOption.leastWorn,
                          checked: state.sortBy == 'wearCount' &&
                              state.sortOrder == 'asc',
                          child: Text(_WardrobeSortOption.leastWorn.localizedLabel(context.l10n), style: AppType.body(13)),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_rounded, color: AppColors.acid),
                      tooltip: context.l10n.addGarment,
                      onPressed: () => context.push('/wardrobe/add', extra: userId),
                    ),
                    const SizedBox(width: 8),
                  ],
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(4),
                    child: state.isRefreshing
                        ? const LinearProgressIndicator(
                            minHeight: 2,
                            color: AppColors.acid,
                            backgroundColor: Colors.transparent,
                          )
                        : const SizedBox.shrink(),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.total == 1
                              ? '1 ${context.l10n.itemInWardrobe}'
                              : '${state.total} ${context.l10n.itemsInWardrobe}',
                          style: AppType.label(
                            size: 11,
                            color: AppColors.muted,
                            tracking: 0.5,
                          ),
                        ),
                        const SizedBox(height: 14),
                        GlassSurface(
                          radius: 16,
                          blur: 16,
                          borderColor: AppColors.hairline,
                          child: TextField(
                            controller: searchController,
                            onChanged: onSearchChanged,
                            textInputAction: TextInputAction.search,
                            style: AppType.body(14, color: AppColors.bone),
                            decoration: InputDecoration(
                              hintText: context.l10n.searchWardrobeHint,
                              hintStyle: AppType.body(14, color: AppColors.muted),
                              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.muted),
                              suffixIcon: searchController.text.isNotEmpty
                                   ? IconButton(
                                      tooltip: context.l10n.clearSearch,
                                      onPressed: () {
                                        searchController.clear();
                                        onSearchChanged('');
                                      },
                                      icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 42,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: WardrobeCategory.values.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final category = index == 0
                            ? null
                            : WardrobeCategory.values[index - 1];

                        final label = category == null ? context.l10n.categoryAll : _categoryLabel(category, context.l10n);
                        final isSelected = selectedCategory == category;

                        return AppChip(
                          label: label,
                          selected: isSelected,
                          onTap: () => onCategorySelected(category),
                        );
                      },
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 20)),

                if (!hasItems)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _WardrobeEmptyView(
                      onAddItem: () => context.push('/wardrobe/add', extra: userId),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        if (index >= state.items.length) {
                          return null;
                        }

                        final item = state.items[index];

                        return _WardrobeItemCard(item: item, userId: userId);
                      }, childCount: state.items.length),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.65,
                          ),
                    ),
                  ),

                if (hasItems && state.hasMore)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
                      child: AppButton(
                        label: context.l10n.loadMore,
                        variant: AppButtonVariant.outline,
                        isLoading: state.isLoadingMore,
                        onPressed: state.isLoadingMore ? null : onLoadMore,
                      ),
                    ),
                  ),

                if (state.operationError != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      child: _OperationError(message: state.operationError!),
                    ),
                  ),

                // Space for floating nav bar
                const SliverToBoxAdapter(child: SizedBox(height: 110)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _categoryLabel(WardrobeCategory category, AppLocalizations l10n) {
    return switch (category) {
      WardrobeCategory.tops => l10n.categoryTops,
      WardrobeCategory.bottoms => l10n.categoryBottoms,
      WardrobeCategory.outerwear => l10n.categoryOuterwear,
      WardrobeCategory.footwear => l10n.categoryFootwear,
      WardrobeCategory.accessories => l10n.categoryAccessories,
    };
  }
}

class _WardrobeItemCard extends StatelessWidget {
  const _WardrobeItemCard({
    required this.item,
    this.userId,
  });

  final WardrobeItemModel item;
  final String? userId;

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

    return InkWell(
      onTap: userId == null
          ? null
          : () {
              context.push(
                '/wardrobe/${item.id}',
                extra: userId,
              );
            },
      child: Pressable(
        onTap: userId == null
            ? null
            : () {
                context.push(
                  '/wardrobe/${item.id}',
                  extra: userId,
                );
              },
        child: GlassSurface(
        radius: 18,
        blur: 16,
        borderColor: AppColors.hairline,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.overlay,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                ),
                clipBehavior: Clip.antiAlias,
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
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.body(
                            13,
                            weight: FontWeight.w600,
                            color: AppColors.bone,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _categoryLabel(item.category),
                          style: AppType.label(
                            size: 9.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (item.isFavorite)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Icon(
                        Icons.favorite_rounded,
                        color: AppColors.acid,
                        size: 16,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  static String _categoryLabel(WardrobeCategory category) {
    return category.name
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.checkroom_outlined,
        size: 36,
        color: AppColors.muted,
      ),
    );
  }
}

class _WardrobeLoadingView extends StatelessWidget {
  const _WardrobeLoadingView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            backgroundColor: AppColors.voidBlack,
            title: Text(
              'My Wardrobe',
              style: AppType.display(34, color: AppColors.bone),
            ),
          ),
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.acid),
            ),
          ),
        ],
      ),
    );
  }
}

class _WardrobeEmptyView extends StatelessWidget {
  const _WardrobeEmptyView({this.onAddItem});

  final VoidCallback? onAddItem;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.overlay,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.hairline),
              ),
              child: const Icon(
                Icons.checkroom_outlined,
                size: 32,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              context.l10n.wardrobeEmptyTitle,
              textAlign: TextAlign.center,
              style: AppType.display(24, color: AppColors.bone),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.wardrobeEmptyDesc,
              textAlign: TextAlign.center,
              style: AppType.body(13, color: AppColors.muted, height: 1.5),
            ),
            if (onAddItem != null) ...[
              const SizedBox(height: 24),
              AppButton(
                onPressed: onAddItem,
                icon: Icons.add_rounded,
                label: context.l10n.addGarment,
                variant: AppButtonVariant.accent,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WardrobeErrorView extends StatelessWidget {
  const _WardrobeErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            backgroundColor: AppColors.voidBlack,
            title: Text(
              context.l10n.myWardrobe,
              style: AppType.display(34, color: AppColors.bone),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 56,
                      color: AppColors.danger,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      context.l10n.wardrobeErrorTitle,
                      textAlign: TextAlign.center,
                      style: AppType.display(22, color: AppColors.bone),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.wardrobeErrorDesc,
                      textAlign: TextAlign.center,
                      style: AppType.body(13, color: AppColors.muted),
                    ),
                    const SizedBox(height: 24),
                    AppButton(
                      onPressed: onRetry,
                      label: context.l10n.tryAgain,
                      variant: AppButtonVariant.outline,
                      expand: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OperationError extends StatelessWidget {
  const _OperationError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x26FF5555),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x4DFF5555)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 20, color: AppColors.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: AppType.body(12, color: AppColors.bone)),
          ),
        ],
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
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            backgroundColor: AppColors.voidBlack,
            title: Text(
              context.l10n.myWardrobe,
              style: AppType.display(34, color: AppColors.bone),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 56,
                      color: AppColors.muted,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      context.l10n.signInToViewWardrobe,
                      textAlign: TextAlign.center,
                      style: AppType.display(22, color: AppColors.bone),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.signInToViewWardrobeDesc,
                      textAlign: TextAlign.center,
                      style: AppType.body(13, color: AppColors.muted, height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    AppButton(
                      onPressed: () {
                        context.go('/auth/login');
                      },
                      label: context.l10n.goToSignIn,
                      variant: AppButtonVariant.filled,
                      expand: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
