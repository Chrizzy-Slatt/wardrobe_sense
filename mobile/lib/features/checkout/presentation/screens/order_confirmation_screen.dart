import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../design/design.dart';
import '../../../../l10n/app_localizations.dart';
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
      backgroundColor: AppColors.primaryCanvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              const Spacer(),

              // Success Monogram / Badge in Soft Mist Sage
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.sageSurfaceTint,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.hairlineDivider,
                    width: 1.0,
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.check_rounded,
                    size: 38,
                    color: AppColors.deepLuxuryAccent,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Text(
                l10n?.orderConfirmed.toUpperCase() ?? 'ORDER CONFIRMED',
                style: GoogleFonts.cormorantGaramond(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryTypographyInk,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                l10n?.orderConfirmedSubtitle ??
                    'Your order has been recorded. Review details below.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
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
                  color: AppColors.secondarySurface,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: AppColors.hairlineDivider,
                    width: 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'TRANSACTION DOSSIER // ISSUE 01',
                          style: GoogleFonts.dmMono(
                            fontSize: 9.0,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                            color: AppColors.secondaryMutedText,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.sageSurfaceTint,
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(
                              color: AppColors.hairlineDivider,
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            'CONFIRMED',
                            style: GoogleFonts.dmMono(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.deepLuxuryAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: AppColors.hairlineDivider),
                    const SizedBox(height: 14),
                    _buildRow(
                      label: l10n?.orderNumber ?? 'Order Number',
                      value: order?.orderNumber ?? 'WS-PENDING',
                      isHighlight: true,
                    ),
                    const Divider(height: 24, color: AppColors.hairlineDivider),
                    _buildRow(
                      label: l10n?.orderStatus ?? 'Status',
                      badge: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.sageSurfaceTint,
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(
                            color: AppColors.hairlineDivider,
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          (order?.status.toUpperCase() ?? 'PENDING PAYMENT')
                              .replaceAll('_', ' '),
                          style: GoogleFonts.dmMono(
                            fontSize: 9.5,
                            color: AppColors.deepLuxuryAccent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if (order != null) ...[
                      const Divider(
                        height: 24,
                        color: AppColors.hairlineDivider,
                      ),
                      _buildRow(
                        label: 'Total Amount',
                        value: currencyFormat.format(order!.totalAmountDouble),
                        isMonoValue: true,
                      ),
                      const Divider(
                        height: 24,
                        color: AppColors.hairlineDivider,
                      ),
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
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.deepLuxuryAccent,
                    foregroundColor: AppColors.primaryCanvas,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  onPressed: () => context.go('/shop'),
                  child: Text(
                    l10n?.continueShopping.toUpperCase() ?? 'CONTINUE SHOPPING',
                    style: GoogleFonts.dmMono(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.deepLuxuryAccent,
                    side: const BorderSide(color: AppColors.hairlineDivider),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  onPressed: () => context.go('/home'),
                  child: Text(
                    'RETURN TO HOME',
                    style: GoogleFonts.dmMono(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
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
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppColors.secondaryMutedText,
          ),
        ),
        if (badge != null)
          badge
        else
          Text(
            value ?? '',
            style: (isHighlight || isMonoValue)
                ? GoogleFonts.dmMono(
                    fontSize: isHighlight ? 13 : 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryTypographyInk,
                    letterSpacing: isHighlight ? 0.8 : 0.0,
                  )
                : GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryTypographyInk,
                  ),
          ),
      ],
    );
  }
}
