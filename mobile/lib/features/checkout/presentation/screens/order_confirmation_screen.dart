import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../design/design.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/primary_button.dart';
import '../../../../shared/widgets/buttons/secondary_button.dart';
import '../../data/models/order_model.dart';

class OrderConfirmationScreen extends ConsumerWidget {
  const OrderConfirmationScreen({super.key, this.order});

  final OrderModel? order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final currencyFormat = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      body: Stack(
        children: [
          const Positioned.fill(
            child: AuroraBackground(opacity: 0.4),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  const Spacer(),

                  // Success Badge
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: AppColors.acid.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.acid, width: 2),
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 40,
                      color: AppColors.acid,
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text(
                    l10n?.orderConfirmed.toUpperCase() ?? 'ORDER CONFIRMED',
                    style: AppType.heading(22,
                        weight: FontWeight.w700, color: AppColors.pureWhite),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n?.orderConfirmedSubtitle ??
                        'Your order has been recorded. Review details below.',
                    style: AppType.body(14,
                        color: AppColors.muted, height: 1.4),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),

                  // Order Details Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.raised,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Column(
                      children: [
                        _buildRow(
                          label: l10n?.orderNumber ?? 'Order Number',
                          value: order?.orderNumber ?? 'WS-PENDING',
                          isHighlight: true,
                        ),
                        const Divider(height: 24, color: AppColors.hairline),
                        _buildRow(
                          label: l10n?.orderStatus ?? 'Status',
                          badge: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceBlack,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: AppColors.acid.withValues(alpha: 0.6)),
                            ),
                            child: Text(
                              order?.status.replaceAll('_', ' ') ??
                                  'PENDING PAYMENT',
                              style: AppType.label(
                                size: 10,
                                color: AppColors.acid,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        if (order != null) ...[
                          const Divider(height: 24, color: AppColors.hairline),
                          _buildRow(
                            label: 'Total Amount',
                            value: currencyFormat.format(order!.totalAmountDouble),
                          ),
                          const Divider(height: 24, color: AppColors.hairline),
                          _buildRow(
                            label: 'Courier',
                            value:
                                '${order!.shippingProvider} • ${order!.shippingService}',
                          ),
                        ],
                      ],
                    ),
                  ),

                  const Spacer(),

                  // CTA Buttons
                  PrimaryButton(
                    label: l10n?.continueShopping.toUpperCase() ??
                        'CONTINUE SHOPPING',
                    icon: Icons.storefront_outlined,
                    onPressed: () => context.go('/shop'),
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    label: 'RETURN TO HOME',
                    onPressed: () => context.go('/home'),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow({
    required String label,
    String? value,
    Widget? badge,
    bool isHighlight = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppType.body(13, color: AppColors.muted),
        ),
        if (badge != null)
          badge
        else
          Text(
            value ?? '',
            style: AppType.body(
              13.5,
              weight: isHighlight ? FontWeight.w700 : FontWeight.w600,
              color: isHighlight ? AppColors.acid : AppColors.pureWhite,
            ),
          ),
      ],
    );
  }
}

