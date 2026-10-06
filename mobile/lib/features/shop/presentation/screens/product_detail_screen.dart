import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/buttons/primary_button.dart';
import '../../../../shared/widgets/feedback/error_state.dart';
import '../../../../shared/widgets/feedback/loading_state.dart';
import '../../data/models/product_compatibility_model.dart';
import '../../data/models/product_model.dart';
import '../../data/models/product_variant_model.dart';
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final productAsync = ref.watch(productDetailProvider(widget.idOrSlug));

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: productAsync.maybeWhen(
          data: (p) => Text(
            p.brand?.name.toUpperCase() ?? 'WARDROBE SENSE',
            style: theme.textTheme.labelMedium?.copyWith(
              letterSpacing: 1.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          orElse: () => const SizedBox.shrink(),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          productAsync.maybeWhen(
            data: (product) {
              final isWishlisted = ref.watch(wishlistNotifierProvider).maybeWhen(
                    data: (items) =>
                        items.any((i) => i.productId == product.id),
                    orElse: () => product.isWishlisted,
                  );

              return IconButton(
                icon: Icon(
                  isWishlisted ? Icons.favorite : Icons.favorite_border_outlined,
                  color: isWishlisted ? Colors.redAccent : colorScheme.onSurface,
                ),
                tooltip: 'Save to Wishlist',
                onPressed: () {
                  ref
                      .read(wishlistNotifierProvider.notifier)
                      .toggleWishlist(product);
                },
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. High-Resolution Editorial Image Carousel
          Stack(
            children: [
              SizedBox(
                height: 380,
                width: double.infinity,
                child: PageView.builder(
                  controller: _imagePageController,
                  itemCount: images.length,
                  onPageChanged: (index) {
                    setState(() => _activeImageIndex = index);
                  },
                  itemBuilder: (context, index) {
                    return CachedNetworkImage(
                      imageUrl: images[index],
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.3),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.3),
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          size: 40,
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Page Indicator
              if (images.length > 1)
                Positioned(
                  bottom: 12,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(images.length, (idx) {
                      final isActive = idx == _activeImageIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isActive ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isActive
                              ? colorScheme.primary
                              : colorScheme.onSurface.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(3),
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
                    style: theme.textTheme.labelMedium?.copyWith(
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  product.name,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 10),

                // 3. Price & Discount Badges
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            product.formattedPrice,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          if (product.formattedCompareAtPrice != null)
                            Text(
                              product.formattedCompareAtPrice!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                decoration: TextDecoration.lineThrough,
                                color: colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Rating
                    if (product.rating > 0)
                      Row(
                        children: [
                          const Icon(Icons.star, size: 16, color: Colors.amber),
                          const SizedBox(width: 4),
                          Text(
                            product.rating.toStringAsFixed(1),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (product.reviewCount > 0) ...[
                            const SizedBox(width: 2),
                            Text(
                              ' (${product.reviewCount})',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // 4. Variant / Size Selector
                if (product.variants.isNotEmpty) ...[
                  Text(
                    'SELECT SIZE',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: product.variants.map((v) {
                      final isSelected = v.id == _selectedVariantId;
                      final isOutOfStock =
                          !v.isAvailable || v.inventoryQuantity <= 0;

                      return ChoiceChip(
                        label: Text(v.size),
                        selected: isSelected,
                        onSelected: isOutOfStock
                            ? null
                            : (selected) {
                                if (selected) {
                                  setState(() => _selectedVariantId = v.id);
                                }
                              },
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: isSelected
                                ? colorScheme.primary
                                : colorScheme.outlineVariant
                                    .withValues(alpha: 0.6),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  _buildStockHint(product),
                  const SizedBox(height: 24),
                ],

                // 5. Wardrobe Compatibility Engine Breakdown
                _buildWardrobeCompatibilitySection(context, product),
                const SizedBox(height: 28),

                // 6. Product Description & Specifications
                Text(
                  'ABOUT THIS PIECE',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  product.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.6,
                    color: colorScheme.onSurface.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 18),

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
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            const Icon(Icons.flash_on, size: 14, color: Colors.amber),
            const SizedBox(width: 4),
            Text(
              'Only ${selectedVariant.inventoryQuantity} left in stock — order soon',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.amber.shade900,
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final compatAsync = ref.watch(productCompatibilityProvider(product.id));

    return compatAsync.when(
      data: (compat) => _buildCompatibilityCard(context, product, compat),
      loading: () => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: const Center(
          child: Column(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(height: 10),
              Text(
                'Analyzing compatibility with your wardrobe...',
                style: TextStyle(fontSize: 13),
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final scoreColor = compat.overallScore >= 80
        ? Colors.green.shade700
        : (compat.overallScore >= 60 ? Colors.blue.shade700 : colorScheme.onSurface);

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      padding: const EdgeInsets.all(18),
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
                      size: 18,
                      color: Colors.amber,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'WARDROBE COMPATIBILITY',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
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
                  color: scoreColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${compat.overallScore}% MATCH',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scoreColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Natural Language Rationale
          Text(
            compat.explanation,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),

          // Wardrobe Gap Recommendation Pill (if applicable)
          if (compat.gapRecommendation != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.green.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline,
                      size: 16, color: Colors.green),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Fills Gap: ${compat.gapRecommendation!}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.green.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Duplicate Penalty Warning (if applicable)
          if (compat.duplicatePenalty > 0) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.amber.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      size: 16, color: Colors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Duplicate Silhouette: You already own several similar ${product.primaryColor.toLowerCase()} items (-${compat.duplicatePenalty}%)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 3 Metric Breakdown Bars
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context,
                  title: 'Color Harmony',
                  score: compat.colorScore,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  title: 'Style Fit',
                  score: compat.styleScore,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  context,
                  title: 'Occasion',
                  score: compat.occasionScore,
                ),
              ),
            ],
          ),

          // Pairs With Your Owned Items Horizontal Rail
          if (compat.pairedItems.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'PAIRS SEAMLESSLY WITH YOUR CLOSET',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: compat.pairedItems.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final owned = compat.pairedItems[index];
                  return GestureDetector(
                    onTap: () => context.push('/wardrobe/${owned.id}'),
                    child: Container(
                      width: 90,
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.outlineVariant
                              .withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(11),
                              ),
                              child: owned.imageUrl != null
                                  ? CachedNetworkImage(
                                      imageUrl: owned.imageUrl!,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      errorWidget: (_, _, _) => const Icon(
                                        Icons.checkroom_outlined,
                                        size: 24,
                                      ),
                                    )
                                  : Container(
                                      color: colorScheme.surfaceContainerHighest,
                                      child: const Center(
                                        child: Icon(
                                          Icons.checkroom_outlined,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Text(
                              owned.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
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

  Widget _buildMetricTile(
    BuildContext context, {
    required String title,
    required int score,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            '$score%',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10,
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSpecsGrid(BuildContext context, ProductModel product) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: specs.map((entry) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.key,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    entry.value,
                    textAlign: TextAlign.right,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    ProductVariantModel? selectedVariant;
    if (_selectedVariantId != null && product.variants.isNotEmpty) {
      selectedVariant = product.variants
          .where((v) => v.id == _selectedVariantId)
          .firstOrNull;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TOTAL',
                style: theme.textTheme.labelSmall?.copyWith(
                  letterSpacing: 1.0,
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                product.formattedPrice,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: PrimaryButton(
              label: 'Add to Bag',
              icon: Icons.shopping_bag_outlined,
              onPressed: () {
                final sizeLabel = selectedVariant != null
                    ? ' (Size ${selectedVariant.size})'
                    : '';
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Added "${product.name}"$sizeLabel to bag.',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
