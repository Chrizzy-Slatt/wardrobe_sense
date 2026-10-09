import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/network/image_url_resolver.dart';
import '../../../../design/design.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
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
    if (userId == null) {
      return;
    }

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

class _WardrobeListView extends StatefulWidget {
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
  State<_WardrobeListView> createState() => _WardrobeListViewState();
}

class _WardrobeListViewState extends State<_WardrobeListView> {
  late final ScrollController _scrollController;
  bool _autoLoading = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController(debugLabel: 'wardrobe-scroll');
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients ||
        _autoLoading ||
        !widget.state.hasMore ||
        widget.state.isLoadingMore) {
      return;
    }

    final remaining = _scrollController.position.maxScrollExtent -
        _scrollController.position.pixels;

    if (remaining < 380) {
      _loadMoreAutomatically();
    }
  }

  Future<void> _loadMoreAutomatically() async {
    if (_autoLoading) {
      return;
    }

    _autoLoading = true;
    try {
      await widget.onLoadMore();
    } finally {
      if (mounted) {
        _autoLoading = false;
      }
    }
  }

  Future<void> _showSortSheet(BuildContext context) async {
    final selected = await showModalBottomSheet<_WardrobeSortOption>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (_) => _WardrobeSortSheet(
        current: switch (widget.state.sortBy) {
          'wearCount' when widget.state.sortOrder == 'desc' =>
            _WardrobeSortOption.mostWorn,
          'wearCount' when widget.state.sortOrder == 'asc' =>
            _WardrobeSortOption.leastWorn,
          'name' => _WardrobeSortOption.nameAsc,
          _ => _WardrobeSortOption.recent,
        },
      ),
    );

    if (selected != null) {
      widget.onSortSelected(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasItems = widget.state.items.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      body: RefreshIndicator(
        color: AppColors.acid,
        backgroundColor: AppColors.raised,
        onRefresh: widget.onRefresh,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            // Top Safe Inset
            const SliverToBoxAdapter(child: SizedBox(height: 28)),

            // Editorial Masthead
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PERSONAL ARCHIVE',
                            style: AppType.label(
                              size: 9.5,
                              weight: FontWeight.w900,
                              tracking: 2.2,
                              color: AppColors.acid,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.l10n.myWardrobe,
                            style: AppType.display(34, color: AppColors.bone),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            widget.state.total == 0
                                ? 'Curate your personal collection.'
                                : (widget.state.total == 1
                                    ? '1 ${context.l10n.itemInWardrobe}'
                                    : '${widget.state.total} ${context.l10n.itemsInWardrobe}'),
                            style: AppType.body(13, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Row(
                      children: [
                        _GlassCircleButton(
                          icon: Icons.tune_rounded,
                          tooltip: context.l10n.sortWardrobeTooltip,
                          onPressed: () => _showSortSheet(context),
                        ),
                        const SizedBox(width: 8),
                        _GlassCircleButton(
                          icon: Icons.add_rounded,
                          tooltip: context.l10n.addGarment,
                          accent: true,
                          onPressed: () => context.push(
                            '/wardrobe/add',
                            extra: widget.userId,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Frosted Search Field
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: GlassSurface(
                  radius: 16,
                  borderColor: AppColors.hairline,
                  child: TextField(
                    controller: widget.searchController,
                    onChanged: widget.onSearchChanged,
                    textInputAction: TextInputAction.search,
                    style: AppType.body(14, color: AppColors.bone),
                    decoration: InputDecoration(
                      hintText: context.l10n.searchWardrobeHint,
                      hintStyle: AppType.body(14, color: AppColors.muted),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.muted,
                        size: 20,
                      ),
                      suffixIcon: widget.searchController.text.isNotEmpty
                          ? IconButton(
                              tooltip: context.l10n.clearSearch,
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AppColors.muted,
                                size: 18,
                              ),
                              onPressed: () {
                                widget.searchController.clear();
                                widget.onSearchChanged('');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Horizontal Category Filter Pills
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 18),
                child: SizedBox(
                  height: 38,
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

                      final label = category == null
                          ? context.l10n.categoryAll
                          : _categoryLabel(category, context.l10n);
                      final isSelected = widget.selectedCategory == category;

                      return _CategoryChip(
                        label: label,
                        selected: isSelected,
                        onTap: () => widget.onCategorySelected(category),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Garment Content or Empty View
            if (!hasItems)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _WardrobeEmptyView(
                  onAddItem: () => context.push(
                    '/wardrobe/add',
                    extra: widget.userId,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index >= widget.state.items.length) {
                        return null;
                      }

                      final item = widget.state.items[index];
                      return _WardrobeItemCard(
                        item: item,
                        userId: widget.userId,
                      );
                    },
                    childCount: widget.state.items.length,
                  ),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.65,
                      ),
                ),
              ),

            // Load More Indicator
            if (hasItems && widget.state.hasMore)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: AppButton(
                    label: context.l10n.loadMore,
                    variant: AppButtonVariant.outline,
                    isLoading: widget.state.isLoadingMore,
                    onPressed: widget.state.isLoadingMore
                        ? null
                        : widget.onLoadMore,
                  ),
                ),
              ),

            // Operation Error Banner
            if (widget.state.operationError != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: _OperationError(
                    message: widget.state.operationError!,
                  ),
                ),
              ),

            // Bottom Safe Inset for Navigation
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }
}

String _categoryLabel(WardrobeCategory category, AppLocalizations l10n) {
  return switch (category) {
    WardrobeCategory.tops => l10n.categoryTops,
    WardrobeCategory.bottoms => l10n.categoryBottoms,
    WardrobeCategory.outerwear => l10n.categoryOuterwear,
    WardrobeCategory.footwear => l10n.categoryFootwear,
    WardrobeCategory.accessories => l10n.categoryAccessories,
  };
}

class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.accent = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: accent
              ? AppColors.acid
              : Colors.white.withValues(alpha: 0.06),
          child: InkWell(
            onTap: onPressed,
            child: Container(
              height: 44,
              width: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: accent
                      ? AppColors.acid
                      : Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Icon(
                icon,
                size: 20,
                color: accent ? AppColors.voidBlack : AppColors.bone,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Material(
        color: selected ? AppColors.bone : AppColors.surface,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppColors.bone : AppColors.hairline,
              ),
            ),
            child: Text(
              label,
              style: AppType.label(
                size: 11.5,
                weight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? AppColors.voidBlack : AppColors.muted,
                tracking: 0.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WardrobeItemCard extends StatelessWidget {
  const _WardrobeItemCard({
    required this.item,
    required this.userId,
  });

  final WardrobeItemModel item;
  final String? userId;

  String? get _imageUrl {
    if (item.images.isEmpty) {
      return null;
    }
    final image = item.images.first;
    final rawUrl = image.url ??
        ((image.objectKey.startsWith('http://') ||
                image.objectKey.startsWith('https://'))
            ? image.objectKey
            : null);
    return resolveImageUrl(rawUrl);
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = _imageUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Material(
        color: AppColors.surface,
        child: InkWell(
          onTap: userId == null
              ? null
              : () {
                  context.push(
                    '/wardrobe/${item.id}',
                    extra: userId,
                  );
                },
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: AppColors.voidBlack,
                        child: imageUrl != null
                            ? Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const _ImagePlaceholder(),
                              )
                            : const _ImagePlaceholder(),
                      ),
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: [0.0, 0.45, 1.0],
                              colors: [
                                Colors.transparent,
                                Colors.transparent,
                                Color(0x99000000),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 10,
                        top: 10,
                        child: _ImageBadge(
                          label: _categoryLabel(
                            item.category,
                            context.l10n,
                          ).toUpperCase(),
                        ),
                      ),
                      if (item.isFavorite)
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Container(
                            height: 28,
                            width: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.acid,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.acid.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.favorite_rounded,
                              size: 14,
                              color: AppColors.voidBlack,
                            ),
                          ),
                        ),
                      if (item.wearCount > 0)
                        Positioned(
                          left: 10,
                          bottom: 10,
                          child: _WearBadge(count: item.wearCount),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.body(
                          13.5,
                          weight: FontWeight.w700,
                          color: AppColors.bone,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _ColorDot(colorName: item.primaryColor),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.brand ?? item.primaryColor,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.body(11, color: AppColors.muted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageBadge extends StatelessWidget {
  const _ImageBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
        color: Colors.black.withValues(alpha: 0.55),
        child: Text(
          label,
          style: AppType.label(
            size: 8.5,
            weight: FontWeight.w800,
            tracking: 1.2,
            color: AppColors.bone,
          ),
        ),
      ),
    );
  }
}

class _WearBadge extends StatelessWidget {
  const _WearBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
        color: Colors.black.withValues(alpha: 0.6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.repeat_rounded, size: 10, color: AppColors.acid),
            const SizedBox(width: 4),
            Text(
              '$count×',
              style: AppType.label(
                size: 9,
                weight: FontWeight.w800,
                color: AppColors.acid,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.colorName});

  final String colorName;

  Color _resolveColor(String name) {
    final lower = name.toLowerCase().trim();
    if (lower.contains('black')) return const Color(0xFF141414);
    if (lower.contains('white')) return const Color(0xFFF0EFEA);
    if (lower.contains('blue') || lower.contains('navy')) {
      return const Color(0xFF294E78);
    }
    if (lower.contains('red') || lower.contains('burgundy')) {
      return const Color(0xFF8B2635);
    }
    if (lower.contains('green') || lower.contains('olive')) {
      return const Color(0xFF385E38);
    }
    if (lower.contains('gray') || lower.contains('grey')) {
      return const Color(0xFF7A7A7A);
    }
    if (lower.contains('brown') ||
        lower.contains('beige') ||
        lower.contains('tan')) {
      return const Color(0xFF8B6B4F);
    }
    if (lower.contains('yellow') || lower.contains('gold')) {
      return const Color(0xFFD4A017);
    }
    if (lower.contains('purple') || lower.contains('violet')) {
      return const Color(0xFF6B3E75);
    }
    return AppColors.muted;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 7,
      width: 7,
      decoration: BoxDecoration(
        color: _resolveColor(colorName),
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 0.8,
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
        size: 44,
        color: AppColors.hairlineStrong,
      ),
    );
  }
}

class _WardrobeSortSheet extends StatelessWidget {
  const _WardrobeSortSheet({required this.current});

  final _WardrobeSortOption current;

  @override
  Widget build(BuildContext context) {
    final options = _WardrobeSortOption.values;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: ColoredBox(
            color: AppColors.raised,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 4,
                    width: 38,
                    decoration: BoxDecoration(
                      color: AppColors.hairlineStrong,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'CURATE ARCHIVE',
                      style: AppType.label(
                        size: 9.5,
                        weight: FontWeight.w900,
                        tracking: 1.8,
                        color: AppColors.acid,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Sort your collection',
                      style: AppType.display(24, color: AppColors.bone),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...options.map((option) {
                    final selected = option == current;
                    return _SortOptionTile(
                      label: option.localizedLabel(context.l10n),
                      selected: selected,
                      onTap: () => Navigator.of(context).pop(option),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SortOptionTile extends StatelessWidget {
  const _SortOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: selected
              ? AppColors.bone.withValues(alpha: 0.08)
              : Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected
                      ? AppColors.acid.withValues(alpha: 0.4)
                      : AppColors.hairline,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: AppType.body(
                      14,
                      weight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AppColors.bone : AppColors.muted,
                    ),
                  ),
                  if (selected)
                    const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: AppColors.acid,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WardrobeEmptyView extends StatelessWidget {
  const _WardrobeEmptyView({required this.onAddItem});

  final VoidCallback onAddItem;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 84,
              width: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surface,
                border: Border.all(color: AppColors.hairline),
              ),
              child: const Icon(
                Icons.checkroom_outlined,
                size: 38,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              context.l10n.wardrobeEmptyTitle,
              textAlign: TextAlign.center,
              style: AppType.display(24, color: AppColors.bone),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.wardrobeEmptyDesc,
              textAlign: TextAlign.center,
              style: AppType.body(13.5, color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 26),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.bone,
                foregroundColor: AppColors.voidBlack,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: onAddItem,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                context.l10n.addGarment,
                style: AppType.body(14, weight: FontWeight.w700),
              ),
            ),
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
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 80,
                width: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.hairline),
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  size: 36,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                context.l10n.wardrobeErrorTitle,
                textAlign: TextAlign.center,
                style: AppType.display(24, color: AppColors.bone),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.wardrobeErrorDesc,
                textAlign: TextAlign.center,
                style: AppType.body(13.5, color: AppColors.muted, height: 1.4),
              ),
              const SizedBox(height: 26),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.bone,
                  foregroundColor: AppColors.voidBlack,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: onRetry,
                child: Text(
                  context.l10n.tryAgain,
                  style: AppType.body(14, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.danger.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.danger,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppType.body(12.5, color: AppColors.bone),
            ),
          ),
        ],
      ),
    );
  }
}

class _WardrobeLoadingView extends StatelessWidget {
  const _WardrobeLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.voidBlack,
      body: Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.acid,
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
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 84,
                  width: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 36,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Sign in to view your wardrobe',
                  textAlign: TextAlign.center,
                  style: AppType.display(24, color: AppColors.bone),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your curated digital wardrobe will appear here once authenticated.',
                  textAlign: TextAlign.center,
                  style: AppType.body(13.5, color: AppColors.muted, height: 1.4),
                ),
                const SizedBox(height: 26),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.bone,
                    foregroundColor: AppColors.voidBlack,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 26,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => context.go('/auth/login'),
                  child: Text(
                    'Go to sign in',
                    style: AppType.body(14, weight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
