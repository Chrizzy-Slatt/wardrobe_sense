import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/image_url_resolver.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/wardrobe_enums.dart';
import '../../data/models/wardrobe_item_model.dart';
import '../providers/wardrobe_list_controller.dart';
import '../providers/wardrobe_list_state.dart';

enum _WardrobeSortOption {
  recent('createdAt', 'desc', 'Recently Added'),
  mostWorn('wearCount', 'desc', 'Most Worn'),
  nameAsc('name', 'asc', 'Name (A–Z)'),
  leastWorn('wearCount', 'asc', 'Least Worn');

  const _WardrobeSortOption(this.sortBy, this.sortOrder, this.label);
  final String sortBy;
  final String sortOrder;
  final String label;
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
      return _SessionRequiredView();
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

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: onRefresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar.large(
                title: const Text(
                  'My Wardrobe',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),
                actions: [
                  PopupMenuButton<_WardrobeSortOption>(
                    icon: const Icon(Icons.sort_rounded),
                    tooltip: 'Sort wardrobe',
                    onSelected: onSortSelected,
                    itemBuilder: (context) => [
                      CheckedPopupMenuItem(
                        value: _WardrobeSortOption.recent,
                        checked: state.sortBy == 'createdAt' &&
                            state.sortOrder == 'desc',
                        child: const Text('Recently Added'),
                      ),
                      CheckedPopupMenuItem(
                        value: _WardrobeSortOption.mostWorn,
                        checked: state.sortBy == 'wearCount' &&
                            state.sortOrder == 'desc',
                        child: const Text('Most Worn'),
                      ),
                      CheckedPopupMenuItem(
                        value: _WardrobeSortOption.nameAsc,
                        checked:
                            state.sortBy == 'name' && state.sortOrder == 'asc',
                        child: const Text('Name (A–Z)'),
                      ),
                      CheckedPopupMenuItem(
                        value: _WardrobeSortOption.leastWorn,
                        checked: state.sortBy == 'wearCount' &&
                            state.sortOrder == 'asc',
                        child: const Text('Least Worn'),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_rounded),
                    tooltip: 'Add garment',
                    onPressed: () => context.push('/wardrobe/add', extra: userId),
                  ),
                  const SizedBox(width: 4),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(12),
                  child: state.isRefreshing
                      ? const LinearProgressIndicator(minHeight: 2)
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
                            ? '1 item in your wardrobe'
                            : '${state.total} items in your wardrobe',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: Colors.black54),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: searchController,
                        onChanged: onSearchChanged,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search your wardrobe',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: searchController.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    searchController.clear();
                                    onSearchChanged('');
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: SizedBox(
                  height: 48,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: WardrobeCategory.values.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final category = index == 0
                          ? null
                          : WardrobeCategory.values[index - 1];

                      return ChoiceChip(
                        label: Text(
                          category == null ? 'All' : _categoryLabel(category),
                        ),
                        selected: selectedCategory == category,
                        onSelected: (_) {
                          onCategorySelected(category);
                        },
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
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                  ),
                ),

              if (hasItems && state.hasMore)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
                    child: FilledButton.tonal(
                      onPressed: state.isLoadingMore ? null : onLoadMore,
                      child: state.isLoadingMore
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Load more'),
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
            ],
          ),
        ),
        Positioned(
          right: 20,
          bottom: 24,
          child: FloatingActionButton.extended(
            heroTag: 'wardrobe_add_item_fab',
            onPressed: () => context.push('/wardrobe/add', extra: userId),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Garment'),
          ),
        ),
      ],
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
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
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
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 14),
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
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _categoryLabel(item.category),
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  if (item.isFavorite)
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(
                        Icons.favorite_rounded,
                        size: 18,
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
    return Center(
      child: Icon(
        Icons.checkroom_outlined,
        size: 42,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _WardrobeLoadingView extends StatelessWidget {
  const _WardrobeLoadingView();

  @override
  Widget build(BuildContext context) {
    return const CustomScrollView(
      slivers: [
        SliverAppBar.large(
          title: Text(
            'My Wardrobe',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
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
            const Icon(Icons.checkroom_outlined, size: 56),
            const SizedBox(height: 20),
            Text(
              'Your wardrobe is empty',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first clothing item to start building your digital wardrobe.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: Colors.black54, height: 1.5),
            ),
            if (onAddItem != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onAddItem,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Garment'),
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
    return CustomScrollView(
      slivers: [
        const SliverAppBar.large(
          title: Text(
            'My Wardrobe',
            style: TextStyle(fontWeight: FontWeight.w700),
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
                  const Icon(Icons.cloud_off_rounded, size: 56),
                  const SizedBox(height: 20),
                  Text(
                    "Couldn't load your wardrobe",
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Check your connection and try again.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: Colors.black54),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: onRetry,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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
        color: Colors.red.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: Theme.of(context).textTheme.bodySmall),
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
    return CustomScrollView(
      slivers: [
        const SliverAppBar.large(
          title: Text(
            'My Wardrobe',
            style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.6),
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
                  const Icon(Icons.lock_outline_rounded, size: 56),
                  const SizedBox(height: 20),
                  Text(
                    'Sign in to view your wardrobe',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your wardrobe is private and will be connected to your authenticated account.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: Colors.black54, height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () {
                      context.go('/auth/login');
                    },
                    child: const Text('Go to sign in'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
