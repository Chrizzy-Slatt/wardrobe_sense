import 'package:flutter/material.dart';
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
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recommendedAsync = ref.watch(recommendedProductsProvider);
    final catalogAsync = ref.watch(catalogProductsProvider);
    final wishlistAsync = ref.watch(wishlistNotifierProvider);
    final cartCount = ref.watch(cartItemCountProvider);

    final wishlistCount = wishlistAsync.maybeWhen(
      data: (items) => items.length,
      orElse: () => 0,
    );

    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.acid,
          backgroundColor: AppColors.raised,
          onRefresh: () async {
            ref.invalidate(recommendedProductsProvider);
            ref.invalidate(catalogProductsProvider);
            ref.invalidate(categoriesProvider);
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              // Editorial Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'WARDROBE SENSE',
                                  style: AppType.label(
                                    size: 10,
                                    weight: FontWeight.w700,
                                    color: AppColors.muted,
                                    tracking: 2.0,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  context.l10n.curatedCommerceTitle,
                                  style: AppType.display(
                                    34,
                                    color: AppColors.bone,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              // Filter action
                              GlassIconButton(
                                icon: Icons.tune_outlined,
                                tooltip: context.l10n.filterAndSortTooltip,
                                size: 42,
                                onPressed: () => CatalogFilterSheet.show(context),
                              ),
                              const SizedBox(width: 8),

                              // Wishlist action
                              GlassIconButton(
                                icon: Icons.favorite_border_outlined,
                                tooltip: context.l10n.wishlistTooltip,
                                size: 42,
                                badge: wishlistCount > 0 ? wishlistCount : null,
                                onPressed: () => context.push('/shop/wishlist'),
                              ),
                              const SizedBox(width: 8),

                              // Cart action
                              GlassIconButton(
                                icon: Icons.shopping_bag_outlined,
                                tooltip: context.l10n.shoppingBag,
                                size: 42,
                                badge: cartCount > 0 ? cartCount : null,
                                onPressed: () => context.push('/cart'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Search Bar
                      GlassSurface(
                        radius: 16,
                        blur: 16,
                        borderColor: AppColors.hairline,
                        child: TextField(
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          style: AppType.body(14, color: AppColors.bone),
                          decoration: InputDecoration(
                            hintText: context.l10n.searchCatalogHint,
                            hintStyle: AppType.body(
                              14,
                              color: AppColors.muted,
                            ),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: AppColors.muted,
                              size: 20,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? Pressable(
                                    onTap: () {
                                      _searchController.clear();
                                      ref
                                          .read(productFilterProvider.notifier)
                                          .setSearch('');
                                    },
                                    child: const Icon(
                                      Icons.clear,
                                      size: 18,
                                      color: AppColors.muted,
                                    ),
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                          onSubmitted: (value) {
                            ref
                                .read(productFilterProvider.notifier)
                                .setSearch(value);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Curated for Your Wardrobe Section
              recommendedAsync.maybeWhen(
                data: (recommended) {
                  if (recommended.isEmpty) {
                    return const SliverToBoxAdapter(child: SizedBox.shrink());
                  }

                  return SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome,
                                size: 14,
                                color: AppColors.acid,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                context.l10n.curatedForYourWardrobe,
                                style: AppType.label(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: AppColors.bone,
                                  tracking: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            'Pieces that bridge gaps and complement your owned items',
                            style: AppType.body(
                              12,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 280,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: recommended.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 14),
                            itemBuilder: (context, index) {
                              final item = recommended[index];
                              return SizedBox(
                                width: 170,
                                child: ProductCard(
                                  product: item,
                                  onTap: () => context.push('/shop/product/${item.id}'),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  );
                },
                orElse: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
              ),

              // Category Chip Bar
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: CategoryChipBar(),
                ),
              ),

              // Section Title: Catalog Collection
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                  child: Text(
                    context.l10n.collectionTitle,
                    style: AppType.label(
                      size: 11,
                      weight: FontWeight.w700,
                      color: AppColors.boneDim,
                      tracking: 1.5,
                    ),
                  ),
                ),
              ),

              // Product Grid
              catalogAsync.when(
                data: (response) {
                  final items = response.items;

                  if (items.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 60),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.search_off_outlined,
                              size: 48,
                              color: AppColors.muted,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'No matching pieces found',
                              style: AppType.display(
                                20,
                                color: AppColors.bone,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Try clearing filters or search terms',
                              style: AppType.body(
                                12.5,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 20,
                        childAspectRatio: 0.60,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final item = items[index];
                          return ProductCard(
                            product: item,
                            onTap: () => context.push('/shop/product/${item.id}'),
                          );
                        },
                        childCount: items.length,
                      ),
                    ),
                  );
                },
                loading: () => SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 64),
                    child: const Center(
                      child: CircularProgressIndicator(color: AppColors.acid),
                    ),
                  ),
                ),
                error: (error, _) => SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 44,
                          color: AppColors.danger,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Unable to load commerce catalog',
                          style: AppType.body(14, color: AppColors.bone),
                        ),
                        const SizedBox(height: 16),
                        AppButton(
                          label: 'Try Again',
                          variant: AppButtonVariant.outline,
                          expand: false,
                          onPressed: () {
                            ref.invalidate(catalogProductsProvider);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Space for floating nav bar
              const SliverToBoxAdapter(child: SizedBox(height: 110)),
            ],
          ),
        ),
      ),
    );
  }
}
