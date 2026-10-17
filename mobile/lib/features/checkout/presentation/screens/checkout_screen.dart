import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../design/design.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/primary_button.dart';
import '../../../../shared/widgets/feedback/loading_state.dart';
import '../../../cart/presentation/providers/cart_providers.dart';
import '../../data/models/shipping_quote_model.dart';
import '../../data/models/user_address_model.dart';
import '../providers/checkout_providers.dart';
import '../widgets/add_address_sheet.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    final addressId = ref.read(selectedAddressIdProvider);
    final shipping = ref.read(selectedShippingOptionProvider);

    if (addressId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a shipping address'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (shipping == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a courier service'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() => _isSubmitting = true);

    try {
      final repo = ref.read(checkoutRepositoryProvider);
      final order = await repo.createOrder(
        addressId: addressId,
        courierCode: shipping.courierCode,
        serviceCode: shipping.serviceCode,
        notes: _notesController.text.trim(),
      );

      // Refresh cart to show empty state
      ref.read(cartNotifierProvider.notifier).refreshCart();

      if (mounted) {
        context.pushReplacement('/order-confirmation', extra: order);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to place order: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final addressesAsync = ref.watch(addressesProvider);
    final selectedAddressId = ref.watch(selectedAddressIdProvider);
    final selectedShipping = ref.watch(selectedShippingOptionProvider);
    final quoteAsync = ref.watch(checkoutQuoteProvider);
    final cartAsync = ref.watch(cartNotifierProvider);

    final currencyFormat = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Scaffold(
      backgroundColor: AppColors.canvasLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE4E4E0)),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.primaryInkLight, size: 20),
              tooltip: 'Back',
              onPressed: () => context.pop(),
            ),
          ),
        ),
        title: Text(
          'CHECKOUT',
          style: AppType.label(
            size: 11,
            color: AppColors.primaryInkLight,
            weight: FontWeight.w700,
            tracking: 2.0,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section 1: Shipping Address
                    _buildSectionHeader(
                      icon: Icons.location_on_outlined,
                      title: l10n?.shippingAddress.toUpperCase() ??
                          'SHIPPING ADDRESS',
                    ),
                    const SizedBox(height: 10),
                    addressesAsync.when(
                      loading: () => const LoadingState(),
                      error: (err, stack) => _buildAddAddressPrompt(),
                      data: (addresses) {
                        if (addresses.isEmpty) {
                          return _buildAddAddressPrompt();
                        }
                        final selected = addresses.firstWhere(
                          (a) => a.id == selectedAddressId,
                          orElse: () => addresses.first,
                        );
                        return _buildSelectedAddressCard(
                          selected,
                          addresses,
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Section 2: Delivery Courier
                    _buildSectionHeader(
                      icon: Icons.local_shipping_outlined,
                      title: l10n?.deliveryCourier.toUpperCase() ??
                          'DELIVERY COURIER',
                    ),
                    const SizedBox(height: 10),
                    if (selectedAddressId != null)
                      Consumer(
                        builder: (context, ref, _) {
                          final optionsAsync = ref.watch(
                            shippingOptionsProvider(selectedAddressId),
                          );
                          return optionsAsync.when(
                            loading: () => const LoadingState(),
                            error: (e, _) => Text(
                              'Unable to load shipping rates: $e',
                              style: AppType.body(13, color: AppColors.danger),
                            ),
                            data: (options) {
                              if (options.isEmpty) {
                                return Text(
                                  'No couriers available for this address.',
                                  style: AppType.body(13,
                                      color: AppColors.muted),
                                );
                              }

                              // Auto-select first courier if none selected
                              if (selectedShipping == null &&
                                  options.isNotEmpty) {
                                WidgetsBinding.instance
                                    .addPostFrameCallback((_) {
                                  ref
                                      .read(selectedShippingOptionProvider
                                          .notifier)
                                      .state = options.first;
                                });
                              }

                              return Column(
                                children: options.map((option) {
                                  final isSelected = selectedShipping
                                          ?.serviceCode ==
                                      option.serviceCode;
                                  return _CourierOptionTile(
                                    option: option,
                                    isSelected: isSelected,
                                    currencyFormat: currencyFormat,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      ref
                                          .read(
                                              selectedShippingOptionProvider
                                                  .notifier)
                                          .state = option;
                                    },
                                  );
                                }).toList(),
                              );
                            },
                          );
                        },
                      )
                    else
                      Text(
                        'Please select a shipping address first.',
                        style: AppType.body(13, color: AppColors.muted),
                      ),
                    const SizedBox(height: 24),

                    // Section 3: Payment Method
                    _buildSectionHeader(
                      icon: Icons.payment_outlined,
                      title: 'PAYMENT METHOD',
                    ),
                    const SizedBox(height: 10),
                    _buildPaymentMethodSection(),
                    const SizedBox(height: 24),

                    // Section 4: Order Notes
                    _buildSectionHeader(
                      icon: Icons.sticky_note_2_outlined,
                      title: 'ORDER NOTES (OPTIONAL)',
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _notesController,
                      maxLines: 2,
                      style: AppType.body(14, color: AppColors.primaryInkLight),
                      decoration: InputDecoration(
                        hintText:
                            'Drop-off instructions, gate code, or landmark...',
                        hintStyle:
                            AppType.body(13, color: AppColors.secondaryMutedText),
                        filled: true,
                        fillColor: AppColors.pureWhite,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: Color(0xFFE4E4E0)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: Color(0xFFE4E4E0)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.primaryInkLight),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Section 5: Price Breakdown
                    _buildSectionHeader(
                      icon: Icons.receipt_long_outlined,
                      title: l10n?.orderSummary.toUpperCase() ??
                          'ORDER SUMMARY',
                    ),
                    const SizedBox(height: 10),
                    _buildSummaryCard(
                      cartAsync: cartAsync,
                      quoteAsync: quoteAsync,
                      selectedShipping: selectedShipping,
                      currencyFormat: currencyFormat,
                      l10n: l10n,
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Place Order Bar
            _buildBottomPlaceOrderBar(
              quoteAsync: quoteAsync,
              currencyFormat: currencyFormat,
              l10n: l10n,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE4E4E0)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.radio_button_checked,
            size: 18,
            color: AppColors.primaryInkLight,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Xendit Payment Gateway',
                      style: AppType.body(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppColors.primaryInkLight,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.aiSlate,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'INSTANT',
                        style: AppType.label(
                          size: 9,
                          color: AppColors.acidVolt,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Virtual Account, QRIS, E-Wallet & Credit Card',
                  style: AppType.body(11.5, color: AppColors.secondaryMutedText),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.lock_outline,
            size: 16,
            color: AppColors.secondaryMutedText,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primaryInkLight),
        const SizedBox(width: 8),
        Text(
          title,
          style: AppType.label(
            size: 10.5,
            color: AppColors.primaryInkLight,
            weight: FontWeight.w700,
            tracking: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildAddAddressPrompt() {
    return InkWell(
      onTap: () => AddAddressSheet.show(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE4E4E0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_location_alt_outlined,
                color: AppColors.primaryInkLight, size: 18),
            const SizedBox(width: 8),
            Text(
              '+ ADD SHIPPING ADDRESS',
              style: AppType.label(
                size: 11,
                color: AppColors.primaryInkLight,
                weight: FontWeight.w700,
                tracking: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedAddressCard(
    UserAddressModel address,
    List<UserAddressModel> allAddresses,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE4E4E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    address.recipientName,
                    style: AppType.body(
                      14,
                      weight: FontWeight.w700,
                      color: AppColors.primaryInkLight,
                    ),
                  ),
                  if (address.isDefault) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFECE6),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFE4E4E0)),
                      ),
                      child: Text(
                        'DEFAULT',
                        style: AppType.label(
                          size: 9,
                          color: AppColors.primaryInkLight,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              InkWell(
                onTap: () => _showAddressSelectionModal(allAddresses),
                child: Text(
                  'CHANGE',
                  style: AppType.label(
                    size: 11,
                    color: AppColors.primaryInkLight,
                    weight: FontWeight.w700,
                    tracking: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            address.phoneNumber,
            style: AppType.label(size: 11.5, color: AppColors.secondaryMutedText),
          ),
          const SizedBox(height: 6),
          Text(
            address.fullAddress,
            style: AppType.body(13, color: AppColors.primaryInkLight, height: 1.4),
          ),
        ],
      ),
    );
  }

  void _showAddressSelectionModal(List<UserAddressModel> addresses) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.canvasLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SELECT SHIPPING ADDRESS',
                style: AppType.label(
                  size: 11,
                  weight: FontWeight.w700,
                  tracking: 1.6,
                  color: AppColors.primaryInkLight,
                ),
              ),
              const SizedBox(height: 12),
              ...addresses.map((a) {
                final isSelected = ref.watch(selectedAddressIdProvider) == a.id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: AppColors.pureWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? AppColors.primaryInkLight : const Color(0xFFE4E4E0),
                      width: 1.0,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    title: Text(a.recipientName,
                        style: AppType.body(14, weight: FontWeight.w600, color: AppColors.primaryInkLight)),
                    subtitle: Text(a.fullAddress,
                        style: AppType.body(12, color: AppColors.secondaryMutedText)),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle,
                            color: AppColors.primaryInkLight, size: 20)
                        : null,
                    onTap: () {
                      ref.read(selectedAddressIdProvider.notifier).state = a.id;
                      Navigator.of(ctx).pop();
                    },
                  ),
                );
              }),
              const SizedBox(height: 12),
              PrimaryButton(
                label: '+ ADD NEW ADDRESS',
                useMonoArrow: true,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  AddAddressSheet.show(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryCard({
    required AsyncValue<dynamic> cartAsync,
    required AsyncValue<dynamic> quoteAsync,
    required ShippingQuoteModel? selectedShipping,
    required NumberFormat currencyFormat,
    required AppLocalizations? l10n,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4E4E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'INVOICE BREAKDOWN // ISSUE 01',
                style: AppType.label(
                  size: 9.0,
                  weight: FontWeight.w700,
                  tracking: 1.5,
                  color: AppColors.secondaryMutedText,
                ),
              ),
              Text(
                'ESTIMATED',
                style: AppType.label(
                  size: 9.0,
                  weight: FontWeight.w700,
                  tracking: 1.0,
                  color: AppColors.secondaryMutedText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE4E4E0)),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n?.subtotal ?? 'Subtotal',
                style: AppType.body(13.5, color: AppColors.secondaryMutedText),
              ),
              cartAsync.maybeWhen(
                data: (cart) => Text(
                  currencyFormat.format(cart.subtotalDouble),
                  style: AppType.label(
                    size: 13.5,
                    weight: FontWeight.w800,
                    color: AppColors.primaryInkLight,
                  ),
                ),
                orElse: () => Text('-', style: AppType.label(size: 13.5, color: AppColors.primaryInkLight)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n?.shippingFee ?? 'Shipping Fee',
                style: AppType.body(13.5, color: AppColors.secondaryMutedText),
              ),
              Text(
                selectedShipping != null
                    ? currencyFormat.format(selectedShipping.cost)
                    : '-',
                style: AppType.label(
                  size: 13.5,
                  weight: FontWeight.w800,
                  color: AppColors.primaryInkLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFE4E4E0)),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n?.estimatedTotal ?? 'Total Amount',
                style: AppType.body(14,
                    weight: FontWeight.w700, color: AppColors.primaryInkLight),
              ),
              quoteAsync.maybeWhen(
                data: (quote) => Text(
                  quote != null
                      ? currencyFormat.format(quote.totalAmountDouble)
                      : '-',
                  style: AppType.label(
                    size: 18,
                    weight: FontWeight.w800,
                    color: AppColors.primaryInkLight,
                  ),
                ),
                orElse: () => Text('-', style: AppType.label(size: 18, color: AppColors.primaryInkLight)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPlaceOrderBar({
    required AsyncValue<dynamic> quoteAsync,
    required NumberFormat currencyFormat,
    required AppLocalizations? l10n,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: const BoxDecoration(
        color: AppColors.pureWhite,
        border: Border(top: BorderSide(color: Color(0xFFE4E4E0))),
      ),
      child: PrimaryButton(
        label: l10n?.placeOrder.toUpperCase() ?? 'PLACE ORDER',
        useMonoArrow: true,
        isLoading: _isSubmitting,
        onPressed: _placeOrder,
      ),
    );
  }
}

class _CourierOptionTile extends StatelessWidget {
  const _CourierOptionTile({
    required this.option,
    required this.isSelected,
    required this.currencyFormat,
    required this.onTap,
  });

  final ShippingQuoteModel option;
  final bool isSelected;
  final NumberFormat currencyFormat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.pureWhite
                : AppColors.pureWhite.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primaryInkLight : const Color(0xFFE4E4E0),
              width: 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 18,
                color: isSelected ? AppColors.primaryInkLight : AppColors.secondaryMutedText,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${option.courierCode} - ${option.serviceName}',
                          style: AppType.body(
                            13.5,
                            weight: FontWeight.w600,
                            color: AppColors.primaryInkLight,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFECE6),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFFE4E4E0)),
                          ),
                          child: Text(
                            option.etd,
                            style: AppType.label(
                              size: 9.5,
                              color: AppColors.primaryInkLight,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      option.description,
                      style: AppType.body(11.5, color: AppColors.secondaryMutedText),
                    ),
                  ],
                ),
              ),
              Text(
                currencyFormat.format(option.cost),
                style: AppType.label(
                  size: 13.5,
                  weight: FontWeight.w800,
                  color: AppColors.primaryInkLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

