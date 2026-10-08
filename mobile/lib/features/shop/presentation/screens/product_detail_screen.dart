import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/l10n_extension.dart';
import '../../../../core/network/image_url_resolver.dart';
import '../../../../design/design.dart';
import '../../../../shared/widgets/buttons/primary_button.dart';
import '../../../../shared/widgets/feedback/error_state.dart';
import '../../../../shared/widgets/feedback/loading_state.dart';
import '../../data/models/product_compatibility_model.dart';
import '../../data/models/product_model.dart';
import '../../data/models/product_variant_model.dart';
import '../../../cart/presentation/providers/cart_providers.dart';
import '../providers/shop_providers.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({
    required this.idOrSlug,
    super.key,
  });

  final String idOrSlug;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  final PageController _imagePageController = PageController();
  int _activeImageIndex = 0;
  String? _selectedVariantId;

  @override
  void dispose() {
    _imagePageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailProvider(widget.idOrSlug));

    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: GlassIconButton(
          icon: Icons.arrow_back,
          tooltip: context.l10n.backButton,
          size: 40,
          onPressed: () => context.pop(),
        ),
        title: productAsync.maybeWhen(
          data: (p) => Text(
            p.brand?.name.toUpperCase() ?? 'WARDROBE SENSE',
            style: AppType.label(
              size: 11,
              tracking: 1.5,
              weight: FontWeight.w700,
              color: AppColors.bone,
            ),
          ),
          orElse: () => const SizedBox.shrink(),
        ),
        actions: [
          productAsync.maybeWhen(
            data: (product) {
              final isWishlisted = ref.watch(wishlistNotifierProvider).maybeWhen(
                    data: (items) =>
                        items.any((i) => i.productId == product.id),
                    orElse: () => product.isWishlisted,
                  );

              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GlassIconButton(
                  icon: isWishlisted
                      ? Icons.favorite
                      : Icons.favorite_border_outlined,
                  active: isWishlisted,
                  tooltip: context.l10n.wishlistTooltip,
                  size: 40,
                  onPressed: () {
                    ref
                        .read(wishlistNotifierProvider.notifier)
                        .toggleWishlist(product);
                  },
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: productAsync.when(
        data: (product) => _buildProductContent(context, product),
        loading: () => const Center(
          child: LoadingState(message: 'Fetching piece details...'),
        ),
        error: (error, _) => Center(
          child: ErrorState(
            title: 'Unable to load product',
            message: error.toString(),
            onRetry: () =>
                ref.refresh(productDetailProvider(widget.idOrSlug)),
          ),
        ),
      ),
      bottomNavigationBar: productAsync.maybeWhen(
        data: (product) => _buildBottomActionBar(context, product),
        orElse: () => null,
      ),
    );
  }

  Widget _buildProductContent(BuildContext context, ProductModel product) {
    // Default select first available variant if not set
    if (_selectedVariantId == null && product.variants.isNotEmpty) {
      final firstAvailable = product.variants
          .firstWhere((v) => v.isAvailable && v.inventoryQuantity > 0,
              orElse: () => product.variants.first);
      _selectedVariantId = firstAvailable.id;
    }

    final images = product.images.isNotEmpty
        ? product.images.map((img) => img.imageUrl).toList()
        : [product.primaryImageUrl];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. High-Resolution Editorial Image Carousel
          Stack(
            children: [
              SizedBox(
                height: 420,
                width: double.infinity,
                child: PageView.builder(
                  controller: _imagePageController,
                  itemCount: images.length,
                  onPageChanged: (index) {
                    setState(() => _activeImageIndex = index);
                  },
                  itemBuilder: (context, index) {
                    return Hero(
                      tag: index == 0
                          ? 'product-image-${product.id}'
                          : 'product-image-${product.id}-$index',
                      child: CachedNetworkImage(
                        imageUrl: images[index],
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: AppColors.raised,
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: AppColors.raised,
                          child: const Icon(
                            Icons.image_not_supported_outlined,
                            size: 40,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Page Indicator
              if (images.length > 1)
                Positioned(
                  bottom: 16,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(images.length, (idx) {
                      final isActive = idx == _activeImageIndex;
                      return AnimatedContainer(
                        duration: AppMotion.fast,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isActive ? 22 : 6,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isActive ? AppColors.acid : AppColors.hairlineStrong,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      );
                    }),
                  ),
                ),
            ],
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 2. Brand & Name
                if (product.brand != null)
                  Text(
                    product.brand!.name.toUpperCase(),
                    style: AppType.label(
                      size: 11,
                      tracking: 1.5,
                      weight: FontWeight.w700,
                      color: AppColors.acid,
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  product.name,
                  style: AppType.display(
                    32,
                    color: AppColors.bone,
                  ),
                ),
                const SizedBox(height: 12),

                // 3. Price & Discount Badges
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            product.formattedPrice,
                            style: AppType.label(
                              size: 18,
                              weight: FontWeight.w800,
                              color: AppColors.bone,
                              tracking: 0.5,
                            ),
                          ),
                          if (product.formattedCompareAtPrice != null)
                            Text(
                              product.formattedCompareAtPrice!,
                              style: AppType.label(
                                size: 14,
                                color: AppColors.muted,
                              ).copyWith(
                                decoration: TextDecoration.lineThrough,
                                decorationColor: AppColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Rating
                    if (product.rating > 0)
                      Row(
                        children: [
                          const Icon(Icons.star, size: 15, color: AppColors.acid),
                          const SizedBox(width: 4),
                          Text(
                            product.rating.toStringAsFixed(1),
                            style: AppType.label(
                              size: 12,
                              weight: FontWeight.w700,
                              color: AppColors.bone,
                            ),
                          ),
                          if (product.reviewCount > 0) ...[
                            const SizedBox(width: 2),
                            Text(
                              ' (${product.reviewCount})',
                              style: AppType.label(
                                size: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 24),

                // 4. Variant / Size Selector
                if (product.variants.isNotEmpty) ...[
                  Text(
                    'SELECT SIZE',
                    style: AppType.label(
                      size: 10.5,
                      weight: FontWeight.w700,
                      tracking: 1.5,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: product.variants.map((v) {
                      final isSelected = v.id == _selectedVariantId;
                      final isOutOfStock =
                          !v.isAvailable || v.inventoryQuantity <= 0;

                      return AppChip(
                        label: v.size,
                        selected: isSelected,
                        onTap: isOutOfStock
                            ? null
                            : () {
                                setState(() => _selectedVariantId = v.id);
                              },
                      );
                    }).toList(),
                  ),
                  _buildStockHint(product),
                  const SizedBox(height: 28),
                ],

                // 5. Wardrobe Compatibility Engine Breakdown
                _buildWardrobeCompatibilitySection(context, product),
                const SizedBox(height: 28),

                // 6. Product Description & Specifications
                Text(
                  'ABOUT THIS PIECE',
                  style: AppType.label(
                    size: 10.5,
                    weight: FontWeight.w700,
                    tracking: 1.5,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  product.description,
                  style: AppType.body(
                    14,
                    height: 1.6,
                    color: AppColors.boneDim,
                  ),
                ),
                const SizedBox(height: 20),

                _buildSpecsGrid(context, product),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockHint(ProductModel product) {
    if (_selectedVariantId == null) return const SizedBox.shrink();

    final selectedVariant = product.variants
        .firstWhere((v) => v.id == _selectedVariantId, orElse: () => product.variants.first);

    if (selectedVariant.inventoryQuantity <= 3 &&
        selectedVariant.inventoryQuantity > 0) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            const Icon(Icons.flash_on, size: 14, color: AppColors.acid),
            const SizedBox(width: 4),
            Text(
              'Only ${selectedVariant.inventoryQuantity} left in stock — order soon',
              style: AppType.label(
                size: 11,
                weight: FontWeight.w600,
                color: AppColors.acid,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildWardrobeCompatibilitySection(
      BuildContext context, ProductModel product) {
    final compatAsync = ref.watch(productCompatibilityProvider(product.id));

    return compatAsync.when(
      data: (compat) => _buildCompatibilityCard(context, product, compat),
      loading: () => GlassSurface(
        radius: 20,
        blur: 16,
        padding: const EdgeInsets.all(24),
        child: const Center(
          child: Column(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.acid,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Analyzing compatibility with your wardrobe...',
                style: TextStyle(fontSize: 13, color: AppColors.boneDim),
              ),
            ],
          ),
        ),
      ),
      error: (_, _) => const SizedBox.shrink(),
    );
  }

  Widget _buildCompatibilityCard(BuildContext context, ProductModel product,
      ProductCompatibilityModel compat) {
    return GlassSurface(
      radius: 20,
      blur: 20,
      borderColor: AppColors.hairlineStrong,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Logo / Match score
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: AppColors.acid,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'WARDROBE COMPATIBILITY',
                        style: AppType.label(
                          size: 11,
                          weight: FontWeight.w800,
                          tracking: 1.0,
                          color: AppColors.bone,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.acid,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${compat.overallScore}% MATCH',
                  style: AppType.label(
                    size: 10,
                    weight: FontWeight.w800,
                    color: AppColors.voidBlack,
                    tracking: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Natural Language Rationale
          Text(
            compat.explanation,
            style: AppType.body(
              13.5,
              height: 1.5,
              weight: FontWeight.w500,
              color: AppColors.bone,
            ),
          ),
          const SizedBox(height: 16),

          // Wardrobe Gap Recommendation Pill (if applicable)
          if (compat.gapRecommendation != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0x1AD2FF4D),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0x40D2FF4D),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline,
                      size: 16, color: AppColors.acid),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Fills Gap: ${compat.gapRecommendation!}',
                      style: AppType.body(
                        12,
                        weight: FontWeight.w600,
                        color: AppColors.bone,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Duplicate Penalty Warning (if applicable)
          if (compat.duplicatePenalty > 0) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0x26FF5555),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0x4DFF5555),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      size: 16, color: AppColors.danger),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Duplicate Silhouette: You already own several similar ${product.primaryColor.toLowerCase()} items (-${compat.duplicatePenalty}%)',
                      style: AppType.body(
                        12,
                        weight: FontWeight.w600,
                        color: AppColors.bone,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // 3 Metric Breakdown Bars
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  title: 'Color Harmony',
                  score: compat.colorScore,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  title: 'Style Fit',
                  score: compat.styleScore,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  title: 'Occasion',
                  score: compat.occasionScore,
                ),
              ),
            ],
          ),

          // Pairs With Your Owned Items Horizontal Rail
          if (compat.pairedItems.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'PAIRS SEAMLESSLY WITH YOUR CLOSET',
              style: AppType.label(
                size: 10,
                weight: FontWeight.w700,
                tracking: 1.0,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 116,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: compat.pairedItems.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final owned = compat.pairedItems[index];
                  return Pressable(
                    onTap: () => context.push('/wardrobe/${owned.id}'),
                    child: Container(
                      width: 92,
                      decoration: BoxDecoration(
                        color: AppColors.overlay,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(11),
                              ),
                              child: resolveImageUrl(owned.imageUrl) != null
                                  ? CachedNetworkImage(
                                      imageUrl:
                                          resolveImageUrl(owned.imageUrl)!,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      placeholder: (_, _) => Container(
                                        color: AppColors.raised,
                                        child: const Center(
                                          child: Icon(
                                            Icons.checkroom_outlined,
                                            size: 20,
                                            color: AppColors.faint,
                                          ),
                                        ),
                                      ),
                                      errorWidget: (_, _, _) => const Icon(
                                        Icons.checkroom_outlined,
                                        size: 24,
                                        color: AppColors.muted,
                                      ),
                                    )
                                  : Container(
                                      color: AppColors.raised,
                                      child: const Center(
                                        child: Icon(
                                          Icons.checkroom_outlined,
                                          size: 24,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 5,
                            ),
                            child: Text(
                              owned.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppType.label(
                                size: 9.5,
                                weight: FontWeight.w600,
                                color: AppColors.bone,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String title,
    required int score,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.overlay,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          Text(
            '$score%',
            style: AppType.label(
              size: 14,
              weight: FontWeight.w800,
              color: AppColors.bone,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: AppType.label(
              size: 9.5,
              color: AppColors.muted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSpecsGrid(BuildContext context, ProductModel product) {
    final specs = <MapEntry<String, String>>[
      MapEntry('Category', product.wardrobeCategory),
      if (product.subcategory != null)
        MapEntry('Subcategory', product.subcategory!),
      MapEntry('Primary Color', product.primaryColor),
      if (product.material != null) MapEntry('Material', product.material!),
      if (product.style != null) MapEntry('Style Aesthetic', product.style!),
      if (product.seasons.isNotEmpty)
        MapEntry('Seasons', product.seasons.join(', ')),
      if (product.occasions.isNotEmpty)
        MapEntry('Occasions', product.occasions.join(', ')),
    ];

    return GlassSurface(
      radius: 16,
      blur: 16,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: specs.map((entry) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.key,
                  style: AppType.body(
                    12.5,
                    color: AppColors.muted,
                    weight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    entry.value,
                    textAlign: TextAlign.right,
                    style: AppType.body(
                      12.5,
                      weight: FontWeight.w700,
                      color: AppColors.bone,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBottomActionBar(BuildContext context, ProductModel product) {
    ProductVariantModel? selectedVariant;
    if (_selectedVariantId != null && product.variants.isNotEmpty) {
      selectedVariant = product.variants
          .where((v) => v.id == _selectedVariantId)
          .firstOrNull;
    }

    return GlassSurface(
      radius: 0,
      blur: 24,
      borderColor: AppColors.hairlineStrong,
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.paddingOf(context).bottom + 14,
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TOTAL',
                style: AppType.label(
                  size: 9.5,
                  tracking: 1.2,
                  color: AppColors.muted,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                product.formattedPrice,
                style: AppType.label(
                  size: 16,
                  weight: FontWeight.w800,
                  color: AppColors.bone,
                ),
              ),
            ],
          ),
          const SizedBox(width: 24),
          Expanded(
            child: PrimaryButton(
              label: context.l10n.addToBag,
              icon: Icons.shopping_bag_outlined,
              onPressed: () async {
                HapticFeedback.mediumImpact();
                final variant =
                    selectedVariant ?? product.variants.firstOrNull;
                if (variant == null) {
                  EditorialToast.show(
                    context,
                    isError: true,
                    title: 'Select Size',
                    message: 'Please select an available size.',
                    icon: Icons.info_outline_rounded,
                  );
                  return;
                }

                try {
                  await ref.read(cartNotifierProvider.notifier).addItem(
                        productId: product.id,
                        variantId: variant.id,
                        quantity: 1,
                      );

                  if (context.mounted) {
                    EditorialToast.show(
                      context,
                      title: 'Added to Bag',
                      message:
                          'Added "${product.name}" (Size ${variant.size}) to bag.',
                      icon: Icons.shopping_bag_outlined,
                      actionLabel: 'VIEW BAG',
                      onAction: () => context.push('/cart'),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    EditorialToast.show(
                      context,
                      isError: true,
                      title: 'Error',
                      message: 'Failed to add to bag: $e',
                      icon: Icons.error_outline_rounded,
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
