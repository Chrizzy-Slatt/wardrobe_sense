import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../design/design.dart';
import '../../../../shared/widgets/dialogs/confirm_dialog.dart';
import '../../data/services/hosted_checkout_launcher.dart';
import '../providers/payment_sync_controller.dart';

class PaymentActionPanel extends StatelessWidget {
  const PaymentActionPanel({
    super.key,
    required this.state,
    required this.onPayOrContinue,
    required this.onRetryPayment,
    required this.onCheckStatus,
    this.onCancelOrder,
    this.onViewOrderDetails,
    this.onContinueShopping,
    this.showViewOrderDetails = true,
    this.showContinueShopping = true,
  });

  final OrderPaymentState state;
  final VoidCallback onPayOrContinue;
  final VoidCallback onRetryPayment;
  final VoidCallback onCheckStatus;
  final Future<void> Function()? onCancelOrder;
  final VoidCallback? onViewOrderDetails;
  final VoidCallback? onContinueShopping;
  final bool showViewOrderDetails;
  final bool showContinueShopping;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().toUtc();
    final stage = state.stageAt(now);
    final canPayOrContinue = state.canPayOrContinueAt(now);
    final canRetry = state.canRetryPayment;
    final canCheck = state.canCheckStatus;
    final hasActiveSession = state.payment != null &&
        (stage == PaymentUiStage.pending || stage == PaymentUiStage.processing);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.actionErrorMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 16,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    state.actionErrorMessage!,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // 1. Primary CTA: PAY NOW or CONTINUE PAYMENT
        if (canPayOrContinue) ...[
          _EditorialActionButton(
            key: Key(hasActiveSession ? 'continue_payment_btn' : 'pay_now_btn'),
            label: hasActiveSession ? 'CONTINUE PAYMENT' : 'PAY NOW',
            icon: hasActiveSession
                ? Icons.open_in_new_rounded
                : Icons.lock_outline_rounded,
            isLoading: state.isSubmitting,
            isPrimary: true,
            onPressed: state.isSubmitting || state.isCancelling
                ? null
                : onPayOrContinue,
          ),
          const SizedBox(height: 12),
        ],

        // 2. Retry CTA (strictly only when backend marks payment retryable)
        if (canRetry) ...[
          _EditorialActionButton(
            key: const Key('retry_payment_btn'),
            label: 'RETRY PAYMENT',
            icon: Icons.refresh_rounded,
            isLoading: state.isSubmitting,
            isPrimary: true,
            onPressed: state.isSubmitting || state.isCancelling
                ? null
                : onRetryPayment,
          ),
          const SizedBox(height: 12),
        ],

        // 3. Manual Check Payment Status (backend-authoritative sync)
        if (canCheck) ...[
          _EditorialActionButton(
            key: const Key('check_payment_status_btn'),
            label: 'CHECK PAYMENT STATUS',
            icon: Icons.sync_rounded,
            isLoading: state.isSyncing,
            isPrimary: false,
            onPressed: state.isSyncing || state.isSubmitting
                ? null
                : onCheckStatus,
          ),
          const SizedBox(height: 12),
        ],

        // 4. View Order Details
        if (showViewOrderDetails && onViewOrderDetails != null) ...[
          _EditorialActionButton(
            key: const Key('view_order_details_btn'),
            label: 'VIEW ORDER DETAILS',
            icon: Icons.receipt_long_outlined,
            isPrimary: false,
            onPressed: onViewOrderDetails,
          ),
          const SizedBox(height: 12),
        ],

        // 5. Continue Shopping
        if (showContinueShopping && onContinueShopping != null) ...[
          _EditorialActionButton(
            key: const Key('continue_shopping_btn'),
            label: 'CONTINUE SHOPPING',
            icon: Icons.shopping_bag_outlined,
            isPrimary: stage == PaymentUiStage.succeeded,
            onPressed: onContinueShopping,
          ),
        ],

        // 6. Cancel Order (strictly only while PENDING_PAYMENT)
        if (state.canCancelOrder && onCancelOrder != null) ...[
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              key: const Key('cancel_order_btn'),
              onPressed: state.isCancelling || state.isSubmitting
                  ? null
                  : () async {
                      final confirmed = await ConfirmDialog.show(
                        context,
                        title: 'Cancel Order',
                        message:
                            'Cancelling releases reserved garments back to stock and closes any active payment session. Proceed?',
                        confirmLabel: 'Cancel Order',
                        isDestructive: true,
                      );
                      if (confirmed == true) {
                        await onCancelOrder!();
                      }
                    },
              child: state.isCancelling
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      'CANCEL UNPAID ORDER',
                      style: GoogleFonts.dmMono(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: AppColors.danger,
                      ),
                    ),
            ),
          ),
        ],
      ],
    );
  }

  static Future<void> handleLaunchFeedback(
    BuildContext context, {
    required HostedCheckoutLaunchResult? result,
    required VoidCallback onSyncNow,
    required VoidCallback onOpenRawMockUrl,
  }) async {
    if (result == null || !context.mounted) return;

    if (result.outcome == HostedCheckoutLaunchOutcome.launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Xendit hosted checkout opened. Complete payment and return to verify status.',
          ),
          backgroundColor: AppColors.deepLuxuryAccent,
        ),
      );
      return;
    }

    if (result.outcome == HostedCheckoutLaunchOutcome.mockSandbox) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.primaryCanvas,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xs),
            side: const BorderSide(color: AppColors.hairlineDivider),
          ),
          title: Text(
            'Sandbox Payment Session',
            style: GoogleFonts.cormorantGaramond(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryTypographyInk,
            ),
          ),
          content: Text(
            'This checkout is running in local sandbox mode (MOCK provider). Your session has been created on the server. Tap Check Status to refresh order state.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: AppColors.secondaryMutedText,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                onOpenRawMockUrl();
              },
              child: Text(
                'OPEN SESSION URL',
                style: GoogleFonts.dmMono(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondaryMutedText,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                onSyncNow();
              },
              child: Text(
                'CHECK STATUS',
                style: GoogleFonts.dmMono(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepLuxuryAccent,
                ),
              ),
            ),
          ],
        ),
      );
    }
  }
}

class _EditorialActionButton extends StatelessWidget {
  const _EditorialActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final IconData icon;
  final bool isPrimary;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: isPrimary
                  ? AppColors.primaryCanvas
                  : AppColors.deepLuxuryAccent,
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmMono(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
            ],
          );

    if (isPrimary) {
      return SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.deepLuxuryAccent,
            foregroundColor: AppColors.primaryCanvas,
            disabledBackgroundColor:
                AppColors.deepLuxuryAccent.withValues(alpha: 0.45),
            disabledForegroundColor: AppColors.primaryCanvas,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          onPressed: onPressed,
          child: child,
        ),
      );
    }

    return SizedBox(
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
        onPressed: onPressed,
        child: child,
      ),
    );
  }
}
