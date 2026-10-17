import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/l10n_extension.dart';
import '../../../../design/design.dart';
import '../../../cart/presentation/providers/cart_providers.dart';
import '../providers/shop_providers.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/category_chip_bar.dart';
import '../widgets/product_card.dart';

class ShopHomeScreen extends ConsumerStatefulWidget {
  const ShopHomeScreen({super.key});

  @override
  ConsumerState<ShopHomeScreen> createState() => _ShopHomeScreenState();
}

class _ShopHomeScreenState extends ConsumerState<ShopHomeScreen> {
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;

  bool _hasSearchText = false;

  @override
  void initState() {
    super.initState();

    _searchController = TextEditingController();
    _scrollController = ScrollController();

    _searchController.addListener(_handleSearchControllerChanged);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_handleSearchControllerChanged)
      ..dispose();

    _scrollController.dispose();

    super.dispose();
  }

  void _handleSearchControllerChanged() {
    final next = _searchController.text.trim().isNotEmpty;

    if (next == _hasSearchText || !mounted) {
      return;
    }

    setState(() {
      _hasSearchText = next;
    });
  }

  void _clearSearch() {
    _searchController.clear();

    ref.read(productFilterProvider.notifier).setSearch('');
  }

  Future<void> _refresh() async {
    ref.invalidate(recommendedProductsProvider);
    ref.invalidate(catalogProductsProvider);
    ref.invalidate(categoriesProvider);

    await Future<void>.delayed(const Duration(milliseconds: 250));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ProductFilterState>(productFilterProvider, (previous, next) {
      if ((next.search == null || next.search!.isEmpty) &&
          _searchController.text.isNotEmpty) {
        _searchController.clear();
      }
    });

    final recommendedAsync = ref.watch(recommendedProductsProvider);

    final catalogAsync = ref.watch(catalogProductsProvider);

    final wishlistAsync = ref.watch(wishlistNotifierProvider);

    final cartCount = ref.watch(cartItemCountProvider);

    final wishlistCount = wishlistAsync.maybeWhen(
      data: (items) => items.length,
      orElse: () => 0,
    );

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      body: Stack(
        children: [
          const Positioned.fill(child: _CommerceAmbientLayer()),

          RefreshIndicator(
            color: AppColors.mutedOlive,
            backgroundColor: AppColors.pureWhite,
            onRefresh: _refresh,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                // Pinned Sticky Editorial Masthead (SafeArea-protected with frosted glass blur)
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickyShopMastheadDelegate(
                    topPadding: MediaQuery.paddingOf(context).top,
                    wishlistCount: wishlistCount,
                    cartCount: cartCount,
                    onFilter: () {
                      CatalogFilterSheet.show(context);
                    },
                    onWishlist: () {
                      context.push('/shop/wishlist');
                    },
                    onCart: () {
                      context.push('/cart');
                    },
                  ),
                ),

                // Editorial Title, Haute Marquee & Search
                SliverToBoxAdapter(
                  child: _CommerceEditorialHeader(
                    searchController: _searchController,
                    hasSearchText: _hasSearchText,
                    onSearchSubmitted: (value) {
                      ref
                          .read(productFilterProvider.notifier)
                          .setSearch(value.trim());
                    },
                    onClearSearch: _clearSearch,
                  ),
                ),

                if (recommendedAsync.maybeWhen(
                  data: (items) => items.isNotEmpty,
                  orElse: () => false,
                ))
                  SliverToBoxAdapter(
                    child: _RecommendedRail(asyncValue: recommendedAsync),
                  ),

                SliverToBoxAdapter(
                  child: _ShopFilterHeader(
                    onFilter: () {
                      CatalogFilterSheet.show(context);
                    },
                  ),
                ),

                SliverToBoxAdapter(
                  child: _CatalogSectionHeader(asyncValue: catalogAsync),
                ),

                catalogAsync.when(
                  loading: () {
                    return const SliverPadding(
                      padding: EdgeInsets.fromLTRB(20, 4, 20, 40),
                      sliver: _CatalogLoadingGrid(),
                    );
                  },
                  error: (error, stackTrace) {
                    return SliverToBoxAdapter(
                      child: _CatalogErrorState(
                        onRetry: () {
                          ref.invalidate(catalogProductsProvider);
                        },
                      ),
                    );
                  },
                  data: (response) {
                    final items = response.items;

                    if (items.isEmpty) {
                      return const SliverToBoxAdapter(
                        child: _CatalogEmptyState(),
                      );
                    }

                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 18,
                              childAspectRatio: 0.61,
                            ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final product = items[index];

                          return _ProductReveal(
                            index: index,
                            child: _CommerceProductCard(
                              product: product,
                              onTap: () {
                                context.push('/shop/product/${product.id}');
                              },
                            ),
                          );
                        }, childCount: items.length),
                      ),
                    );
                  },
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 126)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ──────────────────────────────────────────────
 * STICKY MASTHEAD (PINNED & SAFEAREA-AWARE)
 * ────────────────────────────────────────────── */

class _StickyShopMastheadDelegate extends SliverPersistentHeaderDelegate {
  const _StickyShopMastheadDelegate({
    required this.topPadding,
    required this.wishlistCount,
    required this.cartCount,
    required this.onFilter,
    required this.onWishlist,
    required this.onCart,
  });

  final double topPadding;
  final int wishlistCount;
  final int cartCount;

  final VoidCallback onFilter;
  final VoidCallback onWishlist;
  final VoidCallback onCart;

  @override
  double get minExtent => topPadding + 52.0;

  @override
  double get maxExtent => topPadding + 52.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final isScrolled = overlapsContent || shrinkOffset > 0;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: isScrolled ? 18.0 : 0.001,
          sigmaY: isScrolled ? 18.0 : 0.001,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: isScrolled
                ? AppColors.warmIvory.withValues(alpha: 0.92)
                : Colors.transparent,
            border: Border(
              bottom: BorderSide(
                color: isScrolled
                    ? AppColors.hairlineStrong
                    : Colors.transparent,
                width: 0.8,
              ),
            ),
          ),
          padding: EdgeInsets.only(top: topPadding),
          alignment: Alignment.center,
          child: SizedBox(
            height: 52,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'WARDROBE SENSE',
                            style: AppType.label(
                              size: 10,
                              weight: FontWeight.w900,
                              tracking: 2.2,
                              color: AppColors.charcoal,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.paperRaised,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.hairline),
                            ),
                            child: Text(
                              'VOL. 04',
                              style: AppType.label(
                                size: 8,
                                weight: FontWeight.w700,
                                tracking: 1.2,
                                color: AppColors.olive,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _CommerceIconButton(
                        icon: Icons.tune_outlined,
                        tooltip: context.l10n.filterAndSortTooltip,
                        onPressed: onFilter,
                      ),
                      const SizedBox(width: 8),
                      _CommerceIconButton(
                        icon: Icons.favorite_border_rounded,
                        tooltip: context.l10n.wishlistTooltip,
                        badge: wishlistCount > 0 ? wishlistCount : null,
                        onPressed: onWishlist,
                      ),
                      const SizedBox(width: 8),
                      _CommerceIconButton(
                        icon: Icons.shopping_bag_outlined,
                        tooltip: context.l10n.shoppingBag,
                        badge: cartCount > 0 ? cartCount : null,
                        onPressed: onCart,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyShopMastheadDelegate oldDelegate) {
    return oldDelegate.topPadding != topPadding ||
        oldDelegate.wishlistCount != wishlistCount ||
        oldDelegate.cartCount != cartCount;
  }
}

/* ──────────────────────────────────────────────
 * EDITORIAL HEADER
 * ────────────────────────────────────────────── */

class _CommerceEditorialHeader extends StatelessWidget {
  const _CommerceEditorialHeader({
    required this.searchController,
    required this.hasSearchText,
    required this.onSearchSubmitted,
    required this.onClearSearch,
  });

  final TextEditingController searchController;
  final bool hasSearchText;

  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.curatedCommerceTitle,
            style: AppType.display(32, color: AppColors.charcoal),
          ),

          const SizedBox(height: 12),

          // Haute-Couture Marquee Ribbon
          Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: const BoxDecoration(
              border: Border.symmetric(
                horizontal: BorderSide(
                  color: AppColors.hairline,
                ),
              ),
            ),
            child: Marquee(
              text:
                  '✦  ARCHITECTURAL CUTS  ✦  FRENCH FLAX LINEN  ✦  SCULPTURAL KNITS  ✦  INTENTIONAL SILHOUETTES  ✦  TACTILE LUXURY  ✦  ',
              style: AppType.label(
                size: 9.5,
                color: AppColors.muted,
                tracking: 2.0,
              ),
            ),
          ),

          const SizedBox(height: 12),

          Container(
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.hairline),
              boxShadow: [
                BoxShadow(
                  color: AppColors.charcoal.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: TextField(
              controller: searchController,
              onSubmitted: onSearchSubmitted,
              textInputAction: TextInputAction.search,
              style: AppType.body(14, color: AppColors.charcoal),
              decoration: InputDecoration(
                hintText: context.l10n.searchCatalogHint,
                hintStyle: AppType.body(14, color: AppColors.muted),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.muted,
                  size: 21,
                ),
                suffixIcon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: hasSearchText
                      ? IconButton(
                          key: const ValueKey('clear'),
                          tooltip: context.l10n.clearSearch,
                          onPressed: onClearSearch,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.muted,
                          ),
                        )
                      : const SizedBox(key: ValueKey('empty'), width: 12),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommerceIconButton extends StatefulWidget {
  const _CommerceIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badge,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int? badge;

  @override
  State<_CommerceIconButton> createState() => _CommerceIconButtonState();
}

class _CommerceIconButtonState extends State<_CommerceIconButton> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) {
          setState(() {
            _hovered = true;
          });
        },
        onExit: (_) {
          setState(() {
            _hovered = false;
          });
        },
        child: GestureDetector(
          onTapDown: (_) {
            setState(() {
              _pressed = true;
            });
            HapticFeedback.lightImpact();
          },
          onTapCancel: () {
            setState(() {
              _pressed = false;
            });
          },
          onTapUp: (_) {
            setState(() {
              _pressed = false;
            });

            widget.onPressed();
          },
          child: AnimatedScale(
            scale: _pressed ? 0.90 : 1,
            duration: const Duration(milliseconds: 120),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: _hovered ? AppColors.paperRaised : AppColors.pureWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.hairline),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.charcoal.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Center(
                    child: Icon(widget.icon, color: AppColors.charcoal, size: 20),
                  ),
                  if (widget.badge != null)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: _CountBadge(value: widget.badge!),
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

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.terracotta,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.pureWhite, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        value > 99 ? '99+' : '$value',
        style: AppType.label(
          size: 7.5,
          weight: FontWeight.w900,
          tracking: 0.3,
          color: AppColors.pureWhite,
        ),
      ),
    );
  }
}

/* ──────────────────────────────────────────────
 * RECOMMENDED 3D KINETIC CAROUSEL
 * ────────────────────────────────────────────── */

class _RecommendedRail extends StatefulWidget {
  const _RecommendedRail({required this.asyncValue});

  final AsyncValue<dynamic> asyncValue;

  @override
  State<_RecommendedRail> createState() => _RecommendedRailState();
}

class _RecommendedRailState extends State<_RecommendedRail> {
  late final ScrollController _scrollController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    const itemStride = 210.0 + 14.0;
    final page = (_scrollController.offset / itemStride).round();
    if (page != _currentPage) {
      setState(() {
        _currentPage = page;
      });
      HapticFeedback.selectionClick();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.asyncValue.when(
      loading: () =>
          const SizedBox(height: 360, child: _RecommendedLoadingRail()),
      error: (_, _) => const SizedBox.shrink(),
      data: (recommended) {
        if (recommended.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      height: 26,
                      width: 26,
                      decoration: BoxDecoration(
                        color: AppColors.raised,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.acid.withValues(alpha: 0.5),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.acid.withValues(alpha: 0.12),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.diamond_outlined,
                        size: 13,
                        color: AppColors.acid,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.l10n.curatedForYourWardrobe,
                        style: AppType.label(
                          size: 11,
                          weight: FontWeight.w800,
                          tracking: 1.4,
                          color: AppColors.bone,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.raised,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Text(
                        '${recommended.length} CURATED',
                        style: AppType.label(
                          size: 8,
                          weight: FontWeight.w800,
                          tracking: 1.0,
                          color: AppColors.acid,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 275,
                child: ListView.separated(
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: recommended.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    final product = recommended[index];

                    return SizedBox(
                      width: 210,
                      child: _CommerceProductCard(
                        product: product,
                        onTap: () {
                          context.push('/shop/product/${product.id}');
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    recommended.length.clamp(0, 7),
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 4,
                      width: i == _currentPage ? 18 : 5,
                      decoration: BoxDecoration(
                        color: i == _currentPage
                            ? AppColors.acid
                            : AppColors.hairlineStrong,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RecommendedLoadingRail extends StatelessWidget {
  const _RecommendedLoadingRail();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SkeletonLine(width: 170, height: 14),
          const SizedBox(height: 10),
          const _SkeletonLine(width: 250, height: 11),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              children: const [
                Expanded(child: _ProductSkeleton()),
                SizedBox(width: 12),
                Expanded(child: _ProductSkeleton()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ──────────────────────────────────────────────
 * FILTER HEADER
 * ────────────────────────────────────────────── */

class _ShopFilterHeader extends StatelessWidget {
  const _ShopFilterHeader({required this.onFilter});

  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
      child: Row(
        children: [
          const Expanded(child: SizedBox(height: 42, child: CategoryChipBar())),
          const SizedBox(width: 8),
          _CompactFilterButton(onPressed: onFilter),
        ],
      ),
    );
  }
}

class _CompactFilterButton extends StatelessWidget {
  const _CompactFilterButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () {
        HapticFeedback.lightImpact();
        onPressed();
      },
      scale: 0.92,
      child: Container(
        height: 42,
        width: 42,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairlineStrong),
        ),
        child: const Icon(
          Icons.filter_list_rounded,
          color: AppColors.bone,
          size: 18,
        ),
      ),
    );
  }
}

/* ──────────────────────────────────────────────
 * CATALOG HEADER
 * ────────────────────────────────────────────── */

class _CatalogSectionHeader extends StatelessWidget {
  const _CatalogSectionHeader({required this.asyncValue});

  final AsyncValue<dynamic> asyncValue;

  @override
  Widget build(BuildContext context) {
    final itemCount = asyncValue.maybeWhen(
      data: (response) => response.items.length,
      orElse: () => 0,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              context.l10n.collectionTitle,
              style: AppType.label(
                size: 11,
                weight: FontWeight.w800,
                tracking: 1.8,
                color: AppColors.boneDim,
              ),
            ),
          ),
          if (itemCount > 0)
            Text(
              '$itemCount PIECES',
              style: AppType.label(
                size: 8.5,
                weight: FontWeight.w800,
                tracking: 1.2,
                color: AppColors.muted,
              ),
            ),
        ],
      ),
    );
  }
}

/* ──────────────────────────────────────────────
 * PRODUCT CARD MOTION
 * ────────────────────────────────────────────── */

class _CommerceProductCard extends StatefulWidget {
  const _CommerceProductCard({required this.product, required this.onTap});

  final dynamic product;
  final VoidCallback onTap;

  @override
  State<_CommerceProductCard> createState() => _CommerceProductCardState();
}

class _CommerceProductCardState extends State<_CommerceProductCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final transform = Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..rotateX(_hovered ? -0.009 : 0)
      ..rotateY(_hovered ? 0.010 : 0);

    if (_pressed) {
      transform
        ..multiply(Matrix4.translationValues(0.0, 2.0, 0.0))
        ..multiply(Matrix4.diagonal3Values(0.985, 0.985, 1.0));
    }

    return MouseRegion(
      onEnter: (_) {
        setState(() {
          _hovered = true;
        });
      },
      onExit: (_) {
        setState(() {
          _hovered = false;
        });
      },
      child: GestureDetector(
        onTapDown: (_) {
          setState(() {
            _pressed = true;
          });
          HapticFeedback.lightImpact();
        },
        onTapCancel: () {
          setState(() {
            _pressed = false;
          });
        },
        onTapUp: (_) {
          setState(() {
            _pressed = false;
          });

          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: transform,
          transformAlignment: Alignment.center,
          child: ProductCard(product: widget.product, onTap: null),
        ),
      ),
    );
  }
}

/* ──────────────────────────────────────────────
 * REVEAL MOTION
 * ────────────────────────────────────────────── */

class _ProductReveal extends StatefulWidget {
  const _ProductReveal({
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<_ProductReveal> createState() => _ProductRevealState();
}

class _ProductRevealState extends State<_ProductReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
      child: widget.child,
      builder: (context, child) {
        final value = _controller.value;

        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }
}

/* ──────────────────────────────────────────────
 * LOADING
 * ────────────────────────────────────────────── */

class _CatalogLoadingGrid extends SliverGrid {
  const _CatalogLoadingGrid()
    : super(
        delegate: const SliverChildBuilderDelegate(_builder, childCount: 6),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 18,
          childAspectRatio: 0.61,
        ),
      );

  static Widget _builder(BuildContext context, int index) {
    return _ProductSkeleton();
  }
}

class _ProductSkeleton extends StatelessWidget {
  const _ProductSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(flex: 8, child: _SkeletonBlock(radius: 20)),
        const SizedBox(height: 10),
        const Align(
          alignment: Alignment.centerLeft,
          child: _SkeletonLine(width: 110, height: 12),
        ),
        const SizedBox(height: 7),
        const Align(
          alignment: Alignment.centerLeft,
          child: _SkeletonLine(width: 72, height: 10),
        ),
      ],
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: AppColors.hairline.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

/* ──────────────────────────────────────────────
 * EMPTY / ERROR
 * ────────────────────────────────────────────── */

class _CatalogEmptyState extends StatelessWidget {
  const _CatalogEmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 48, 28, 56),
      child: Column(
        children: [
          Container(
            height: 94,
            width: 94,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.hairlineStrong),
            ),
            child: const Icon(
              Icons.search_off_rounded,
              size: 36,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'No matching pieces',
            textAlign: TextAlign.center,
            style: AppType.display(25, color: AppColors.bone),
          ),
          const SizedBox(height: 9),
          Text(
            'Try a different search or loosen your filters.',
            textAlign: TextAlign.center,
            style: AppType.body(13.5, color: AppColors.muted, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _CatalogErrorState extends StatelessWidget {
  const _CatalogErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 50, 24, 50),
      child: Column(
        children: [
          Container(
            height: 88,
            width: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(color: AppColors.hairline),
            ),
            child: const Icon(
              Icons.cloud_off_rounded,
              size: 34,
              color: AppColors.danger,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Unable to load the collection',
            textAlign: TextAlign.center,
            style: AppType.display(23, color: AppColors.bone),
          ),
          const SizedBox(height: 8),
          Text(
            'Something interrupted the catalog request.',
            textAlign: TextAlign.center,
            style: AppType.body(13, color: AppColors.muted),
          ),
          const SizedBox(height: 20),
          AppButton(
            label: 'Try Again',
            variant: AppButtonVariant.outline,
            expand: false,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

/* ──────────────────────────────────────────────
 * BACKGROUND
 * ────────────────────────────────────────────── */

class _CommerceAmbientLayer extends StatelessWidget {
  const _CommerceAmbientLayer();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _CommerceAmbientPainter());
  }
}

class _CommerceAmbientPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Upper-right champagne atmospheric radiance
    final champagnePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.85, -0.85),
        radius: 1.1,
        colors: [
          const Color(0x16F5E6D3),
          const Color(0x06F5E6D3),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, champagnePaint);

    // Center-left subtle acid lime aura
    final acidAuraPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.85, 0.35),
        radius: 0.9,
        colors: [
          AppColors.acid.withValues(alpha: 0.045),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, acidAuraPaint);

    // Lower-right subtle terracotta warmth
    final warmthPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.75, 0.85),
        radius: 0.85,
        colors: [
          AppColors.terracotta.withValues(alpha: 0.025),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, warmthPaint);

    // Artisanal archival watermark ("L'ATELIER · 2026")
    final watermarkPainter = TextPainter(
      text: TextSpan(
        text: "L'ATELIER · ÉDITION VINGT-SIX",
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w900,
          letterSpacing: 12,
          color: AppColors.charcoal.withValues(alpha: 0.025),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    canvas.save();
    canvas.translate(size.width * 0.92, size.height * 0.28);
    canvas.rotate(math.pi * 0.5);
    watermarkPainter.paint(canvas, Offset(-watermarkPainter.width / 2, 0));
    canvas.restore();
    watermarkPainter.dispose();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
