import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/image_url_resolver.dart';
import '../../../../design/design.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/primary_button.dart';
import '../../../../shared/widgets/feedback/empty_state.dart';
import '../../../../shared/widgets/feedback/loading_state.dart';
import '../../data/models/cart_item_model.dart';
import '../../data/models/cart_model.dart';
import '../providers/cart_providers.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cartAsync = ref.watch(cartNotifierProvider);

    final currencyFormat = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: GlassIconButton(
            icon: Icons.arrow_back,
            tooltip: 'Back',
            size: 38,
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/shop');
              }
            },
          ),
        ),
        title: Text(
          l10n?.shoppingBag.toUpperCase() ?? 'SHOPPING BAG',
          style: AppType.label(
            size: 11,
            color: AppColors.muted,
            weight: FontWeight.w700,
            tracking: 2.0,
          ),
        ),
        centerTitle: true,
        actions: [
          cartAsync.maybeWhen(
            data: (cart) => cart.items.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.delete_sweep_outlined,
                        color: AppColors.muted, size: 20),
                    tooltip: 'Clear Bag',
                    onPressed: () async {
                      HapticFeedback.mediumImpact();
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.raised,
                          title: Text(
                            'Clear Bag',
                            style: AppType.heading(18, color: AppColors.pureWhite),
                          ),
                          content: Text(
                            'Are you sure you want to remove all items from your bag?',
                            style: AppType.body(14, color: AppColors.boneDim),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: Text('Cancel',
                                  style: AppType.body(13, color: AppColors.muted)),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: Text('Clear',
                                  style: AppType.body(13, color: AppColors.danger)),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        ref.read(cartNotifierProvider.notifier).clearCart();
                      }
                    },
                  )
                : const SizedBox.shrink(),
            orElse: () => const SizedBox.shrink(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: AuroraBackground(opacity: 0.35),
          ),
          cartAsync.when(
            loading: () => const Center(child: LoadingState()),
            error: (err, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      color: AppColors.danger, size: 40),
                  const SizedBox(height: 12),
                  Text(
                    'Unable to load shopping bag',
                    style: AppType.body(14, color: AppColors.boneDim),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () =>
                        ref.read(cartNotifierProvider.notifier).refreshCart(),
                    child: Text('Retry',
                        style: AppType.label(size: 13, color: AppColors.acid)),
                  ),
                ],
              ),
            ),
            data: (cart) {
              if (cart.items.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: EmptyState(
                      icon: Icons.shopping_bag_outlined,
                      title: l10n?.bagEmptyTitle ?? 'Your Bag is Empty',
                      message: l10n?.bagEmptySubtitle ??
                          'Explore curated pieces tailored to complete your existing wardrobe.',
                      actionLabel: l10n?.exploreCatalog ?? 'Explore Catalog',
                      onAction: () => context.go('/shop'),
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  // Items List
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                      itemCount: cart.items.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = cart.items[index];
                        return _CartItemTile(
                          item: item,
                          currencyFormat: currencyFormat,
                          onIncrement: () {
                            HapticFeedback.lightImpact();
                            ref
                                .read(cartNotifierProvider.notifier)
                                .updateQuantity(
                                  cartItemId: item.id,
                                  quantity: item.quantity + 1,
                                );
                          },
                          onDecrement: () {
                            HapticFeedback.lightImpact();
                            if (item.quantity > 1) {
                              ref
                                  .read(cartNotifierProvider.notifier)
                                  .updateQuantity(
                                    cartItemId: item.id,
                                    quantity: item.quantity - 1,
                                  );
                            } else {
                              ref
                                  .read(cartNotifierProvider.notifier)
                                  .removeItem(item.id);
                            }
                          },
                          onDelete: () {
                            HapticFeedback.mediumImpact();
                            ref
                                .read(cartNotifierProvider.notifier)
                                .removeItem(item.id);
                          },
                        );
                      },
                    ),
                  ),

                  // Bottom Checkout Bar
                  _buildBottomBar(context, cart, currencyFormat, l10n),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    CartModel cart,
    NumberFormat currencyFormat,
    AppLocalizations? l10n,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: AppColors.surfaceBlack.withValues(alpha: 0.95),
        border: const Border(
          top: BorderSide(color: AppColors.hairline),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n?.subtotal.toUpperCase() ?? 'SUBTOTAL',
                      style: AppType.label(
                        size: 11,
                        color: AppColors.muted,
                        weight: FontWeight.w700,
                        tracking: 1.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${cart.totalItems} pieces',
                      style: AppType.body(12, color: AppColors.boneDim),
                    ),
                  ],
                ),
                Text(
                  currencyFormat.format(cart.subtotalDouble),
                  style: AppType.heading(
                    20,
                    color: AppColors.pureWhite,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: l10n?.proceedToCheckout.toUpperCase() ??
                  'PROCEED TO CHECKOUT',
              icon: Icons.arrow_forward_rounded,
              onPressed: () {
                HapticFeedback.mediumImpact();
                context.push('/checkout');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({
    required this.item,
    required this.currencyFormat,
    required this.onIncrement,
    required this.onDecrement,
    required this.onDelete,
  });

  final CartItemModel item;
  final NumberFormat currencyFormat;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.raised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image Preview
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 80,
              height: 96,
              child: resolveImageUrl(item.imageUrl) != null
                  ? CachedNetworkImage(
                      imageUrl: resolveImageUrl(item.imageUrl)!,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: AppColors.raised,
                        child: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: AppColors.raised,
                        child: const Icon(Icons.checkroom,
                            color: AppColors.muted, size: 28),
                      ),
                    )
                  : Container(
                      color: AppColors.raised,
                      child: const Icon(Icons.checkroom,
                          color: AppColors.muted, size: 28),
                    ),
            ),
          ),
          const SizedBox(width: 14),

          // Details & Controls
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item.brandName.toUpperCase(),
                        style: AppType.label(
                          size: 9.5,
                          weight: FontWeight.w700,
                          tracking: 1.4,
                          color: AppColors.muted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    InkWell(
                      onTap: onDelete,
                      borderRadius: BorderRadius.circular(20),
                      child: const Padding(
                        padding: EdgeInsets.all(4.0),
                        child: Icon(
                          Icons.close,
                          size: 16,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.productName,
                  style: AppType.body(
                    14,
                    weight: FontWeight.w600,
                    color: AppColors.pureWhite,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),

                // Size and Color Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceBlack,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Text(
                    'Size: ${item.size}${item.color != null ? ' • ${item.color}' : ''}',
                    style: AppType.label(
                      size: 10,
                      color: AppColors.boneDim,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Price & Stepper
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      currencyFormat.format(item.lineTotalDouble),
                      style: AppType.body(
                        14,
                        weight: FontWeight.w700,
                        color: AppColors.pureWhite,
                      ),
                    ),

                    // Stepper
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceBlack,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Row(
                        children: [
                          _buildStepperButton(
                            icon: item.quantity == 1
                                ? Icons.delete_outline
                                : Icons.remove,
                            onTap: onDecrement,
                          ),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '${item.quantity}',
                              style: AppType.body(
                                13,
                                weight: FontWeight.w600,
                                color: AppColors.pureWhite,
                              ),
                            ),
                          ),
                          _buildStepperButton(
                            icon: Icons.add,
                            onTap: onIncrement,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepperButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(6.0),
        child: Icon(
          icon,
          size: 15,
          color: AppColors.boneDim,
        ),
      ),
    );
  }
}

