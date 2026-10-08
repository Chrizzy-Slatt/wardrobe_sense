import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/design.dart';
import '../../data/models/product_model.dart';
import '../providers/shop_providers.dart';

class ProductCard extends ConsumerWidget {
  const ProductCard({
    required this.product,
    this.onTap,
    this.compact = false,
    super.key,
  });

  final ProductModel product;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWishlisted = ref.watch(wishlistNotifierProvider).maybeWhen(
          data: (items) => items.any((i) => i.productId == product.id),
          orElse: () => product.isWishlisted,
        );

    final score = product.compatibilityScore;

    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image container with wishlist button and compatibility badge
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  width: double.infinity,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.overlay,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Hero(
                    tag: 'product-image-${product.id}',
                    child: CachedNetworkImage(
                      imageUrl: product.primaryImageUrl,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: AppColors.raised,
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: AppColors.raised,
                        child: const Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: AppColors.muted,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Compatibility Badge (if available)
                if (score != null && score > 60)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: score >= 85 ? AppColors.acid : AppColors.raised,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: score >= 85
                              ? Colors.transparent
                              : AppColors.hairlineStrong,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: 11,
                            color: score >= 85
                                ? AppColors.voidBlack
                                : AppColors.acid,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$score% MATCH',
                            style: AppType.label(
                              size: 9.5,
                              weight: FontWeight.w800,
                              tracking: 0.8,
                              color: score >= 85
                                  ? AppColors.voidBlack
                                  : AppColors.bone,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Wishlist Toggle Button
                Positioned(
                  top: 8,
                  right: 8,
                  child: Pressable(
                    onTap: () {
                      ref
                          .read(wishlistNotifierProvider.notifier)
                          .toggleWishlist(product);
                    },
                    child: GlassSurface(
                      radius: 20,
                      blur: 16,
                      child: SizedBox(
                        width: 34,
                        height: 34,
                        child: Center(
                          child: Icon(
                            isWishlisted
                                ? Icons.favorite
                                : Icons.favorite_border_outlined,
                            size: 17,
                            color: isWishlisted ? AppColors.danger : AppColors.bone,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Brand
          Text(
            product.brand?.name.toUpperCase() ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.label(
              size: 9.5,
              weight: FontWeight.w600,
              color: AppColors.muted,
              tracking: 1.2,
            ),
          ),

          const SizedBox(height: 2),

          // Name
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.body(
              13,
              weight: FontWeight.w600,
              color: AppColors.bone,
            ),
          ),

          const SizedBox(height: 4),

          // Price & Discount
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                product.formattedPrice,
                style: AppType.label(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AppColors.bone,
                  tracking: 0.5,
                ),
              ),
              if (product.formattedCompareAtPrice != null)
                Text(
                  product.formattedCompareAtPrice!,
                  style: AppType.label(
                    size: 10.5,
                    color: AppColors.muted,
                  ).copyWith(
                    decoration: TextDecoration.lineThrough,
                    decorationColor: AppColors.muted,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
