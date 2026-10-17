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
      backgroundColor: AppColors.canvasLight,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              const Spacer(),

              // Success Monogram / Badge
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.aiSlate,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.check_rounded,
                    size: 38,
                    color: AppColors.acidVolt,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Text(
                l10n?.orderConfirmed.toUpperCase() ?? 'ORDER CONFIRMED',
                style: AppType.display(
                  28,
                  color: AppColors.primaryInkLight,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                l10n?.orderConfirmedSubtitle ??
                    'Your order has been recorded. Review details below.',
                style: AppType.body(
                  14,
                  color: AppColors.secondaryMutedText,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Order Details Card (Editorial Dossier)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.pureWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE4E4E0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'TRANSACTION DOSSIER // ISSUE 01',
                          style: AppType.label(
                            size: 9.0,
                            weight: FontWeight.w700,
                            tracking: 1.5,
                            color: AppColors.secondaryMutedText,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFECE6),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'CONFIRMED',
                            style: AppType.label(
                              size: 8.5,
                              weight: FontWeight.w700,
                              color: AppColors.primaryInkLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: Color(0xFFE4E4E0)),
                    const SizedBox(height: 14),
                    _buildRow(
                      label: l10n?.orderNumber ?? 'Order Number',
                      value: order?.orderNumber ?? 'WS-PENDING',
                      isHighlight: true,
                    ),
                    const Divider(height: 24, color: Color(0xFFE4E4E0)),
                    _buildRow(
                      label: l10n?.orderStatus ?? 'Status',
                      badge: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.aiSlate,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          (order?.status.toUpperCase() ?? 'PENDING PAYMENT').replaceAll('_', ' '),
                          style: AppType.label(
                            size: 10,
                            color: AppColors.acidVolt,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if (order != null) ...[
                      const Divider(height: 24, color: Color(0xFFE4E4E0)),
                      _buildRow(
                        label: 'Total Amount',
                        value: currencyFormat.format(order!.totalAmountDouble),
                        isMonoValue: true,
                      ),
                      const Divider(height: 24, color: Color(0xFFE4E4E0)),
                      _buildRow(
                        label: 'Courier',
                        value:
                            '${order!.shippingProvider} • ${order!.shippingService}',
                        isMonoValue: true,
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
                useMonoArrow: true,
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
    );
  }

  Widget _buildRow({
    required String label,
    String? value,
    Widget? badge,
    bool isHighlight = false,
    bool isMonoValue = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppType.body(13, color: AppColors.secondaryMutedText),
        ),
        if (badge != null)
          badge
        else
          Text(
            value ?? '',
            style: (isHighlight || isMonoValue)
                ? AppType.label(
                    size: isHighlight ? 13 : 13.5,
                    weight: FontWeight.w800,
                    color: AppColors.primaryInkLight,
                    tracking: isHighlight ? 0.8 : 0.0,
                  )
                : AppType.body(
                    13.5,
                    weight: FontWeight.w600,
                    color: AppColors.primaryInkLight,
                  ),
          ),
      ],
    );
  }
}

