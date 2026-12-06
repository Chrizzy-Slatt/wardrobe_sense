import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../design/design.dart';
import '../../../../shared/widgets/feedback/empty_state.dart';
import '../../../../shared/widgets/feedback/error_state.dart';
import '../../../payments/presentation/widgets/payment_status_badge.dart';
import '../../data/models/order_model.dart';
import '../providers/checkout_providers.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersListProvider);

    return Scaffold(
      backgroundColor: AppColors.primaryCanvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leadingWidth: 64,
        leading: EditorialBackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/profile');
            }
          },
        ),
        title: Text(
          'MY ORDERS',
          style: GoogleFonts.dmMono(
            fontSize: 11.5,
            color: AppColors.primaryTypographyInk,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Refresh Orders',
            onPressed: () => ref.invalidate(ordersListProvider),
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.deepLuxuryAccent,
              size: 20,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ordersAsync.when(
          loading: () => const _OrdersSkeletonList(),
          error: (error, _) => ErrorState(
            title: 'Orders Unavailable',
            message: error.toString(),
            onRetry: () => ref.invalidate(ordersListProvider),
          ),
          data: (orders) {
            if (orders.isEmpty) {
              return EmptyState(
                title: 'No Orders Yet',
                message:
                    'Your archival purchases, pending payments, and courier tracking will appear here.',
                icon: Icons.receipt_long_outlined,
                actionLabel: 'EXPLORE SHOP',
                onAction: () => context.go('/shop'),
              );
            }

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: RefreshIndicator(
                  color: AppColors.deepLuxuryAccent,
                  onRefresh: () async {
                    ref.invalidate(ordersListProvider);
                    await ref.read(ordersListProvider.future);
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      return _OrderListCard(
                        order: order,
                        onTap: () => context.push('/orders/${order.id}'),
                        onPayTap: () => context.push(
                          '/orders/${order.id}/payment',
                          extra: order,
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OrderListCard extends StatelessWidget {
  const _OrderListCard({
    required this.order,
    required this.onTap,
    required this.onPayTap,
  });

  final OrderModel order;
  final VoidCallback onTap;
  final VoidCallback onPayTap;

  @override
  Widget build(BuildContext context) {
    final isPendingPayment =
        order.status.trim().toUpperCase() == 'PENDING_PAYMENT';
    final latestPayment = order.latestPayment;
    final expiresAt = latestPayment?.expiresAt ?? order.paymentExpiresAt;
    final itemCount = order.itemsCount ?? order.items.length;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.secondarySurface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.hairlineDivider, width: 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.orderNumber,
                        style: GoogleFonts.dmMono(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryTypographyInk,
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (order.createdAt != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          PaymentFormatting.formatDateTime(order.createdAt!),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            color: AppColors.secondaryMutedText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                PaymentStatusBadge.fromRawStatus(order.status),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.hairlineDivider),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.firstItemName ??
                            (order.items.isNotEmpty
                                ? order.items.first.productName
                                : 'Curated Wardrobe Order'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryTypographyInk,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$itemCount ${itemCount == 1 ? 'item' : 'items'} • ${order.shippingProvider} ${order.shippingService}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: AppColors.secondaryMutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  PaymentFormatting.formatCurrency(
                    order.totalAmountDouble,
                    currency: order.currency,
                  ),
                  style: GoogleFonts.dmMono(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepLuxuryAccent,
                  ),
                ),
              ],
            ),
            if (isPendingPayment) ...[
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.hairlineDivider),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      expiresAt != null
                          ? PaymentFormatting.formatExpiryRemaining(expiresAt)
                          : 'Awaiting payment completion',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmMono(
                        fontSize: 10,
                        color: AppColors.secondaryMutedText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.deepLuxuryAccent,
                      side: const BorderSide(color: AppColors.deepLuxuryAccent),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      minimumSize: const Size(0, 40),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                    ),
                    onPressed: onPayTap,
                    child: Text(
                      latestPayment?.status.toUpperCase() == 'FAILED' ||
                              latestPayment?.status.toUpperCase() == 'EXPIRED'
                          ? 'RETRY PAYMENT'
                          : 'PAY NOW',
                      style: GoogleFonts.dmMono(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrdersSkeletonList extends StatelessWidget {
  const _OrdersSkeletonList();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      itemCount: 3,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, _) => Container(
        height: 132,
        decoration: BoxDecoration(
          color: AppColors.secondarySurface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.hairlineDivider),
        ),
      ),
    );
  }
}
