import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../design/design.dart';
import '../../../../shared/widgets/buttons/primary_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';

/// Wardrobe Sense — Option A: Editorial Split Forgot Password Screen.
///
/// Features:
/// - Editorial hero imagery with clear security/recovery headline.
/// - Clean, quiet input form on warm ivory background.
/// - Keyboard-safe single-child scroll view.
/// - Responsive horizontal split on desktop/tablet (width >= 900px).
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  static const String editorialHeroImageUrl =
      'https://images.unsplash.com/photo-1509631179647-0177331693ae?auto=format&fit=crop&w=1200&q=85';

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _submitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;

          if (isWide) {
            return Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _buildEditorialHero(isWide: true),
                ),
                Expanded(
                  flex: 5,
                  child: Container(
                    color: AppColors.warmIvory,
                    height: constraints.maxHeight,
                    child: SafeArea(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 36,
                              vertical: 36,
                            ),
                            child: _submitted
                                ? _buildSuccess(isWide: true)
                                : _buildForm(isWide: true),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          // Mobile Viewport: Vertical Editorial Split
          final heroHeight = math.max(
            240.0,
            constraints.maxHeight * 0.38,
          );

          return Stack(
            children: [
              const Positioned.fill(child: GrainOverlay()),
              SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: heroHeight,
                      child: _buildEditorialHero(isWide: false),
                    ),
                    Container(
                      color: AppColors.warmIvory,
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
                      child: _submitted
                          ? _buildSuccess(isWide: false)
                          : _buildForm(isWide: false),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Upper Editorial Hero Section
  Widget _buildEditorialHero({required bool isWide}) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          color: const Color(0xFF161513),
        ),
        Image.network(
          ForgotPasswordScreen.editorialHeroImageUrl,
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.2),
          errorBuilder: (context, error, stackTrace) => const SizedBox.expand(),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.45),
                Colors.black.withValues(alpha: 0.15),
                Colors.black.withValues(alpha: 0.88),
              ],
              stops: const [0.0, 0.42, 1.0],
            ),
          ),
        ),
        const Positioned.fill(child: GrainOverlay()),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 36.0 : 22.0,
              vertical: isWide ? 32.0 : 16.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                          width: 0.8,
                        ),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 19,
                        ),
                        tooltip: 'Back',
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/auth/login');
                          }
                        },
                      ),
                    ),
                    Text(
                      'ATELIER SECURITY',
                      style: AppType.label(
                        size: 9.5,
                        tracking: 2.0,
                        weight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.80),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'CREDENTIAL DISPATCH',
                        style: AppType.label(
                          size: 9,
                          tracking: 2.2,
                          weight: FontWeight.w700,
                          color: AppColors.mutedTaupe,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Recover\nYour Access.',
                      style: AppType.display(
                        isWide ? 48 : 34,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Restore entry to your curated wardrobe collection.',
                      style: AppType.body(
                        isWide ? 13.5 : 12.0,
                        color: Colors.white.withValues(alpha: 0.78),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildForm({required bool isWide}) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Reset Password',
            style: AppType.display(
              isWide ? 32 : 28,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Enter your registered email address. If an account exists, you will receive password reset instructions.',
            style: AppType.body(
              13,
              color: AppColors.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 28),
          AppTextField(
            label: 'Email',
            hint: 'name@example.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            prefixIcon: Icons.email_outlined,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Email is required.';
              }
              final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
              if (!emailRegex.hasMatch(value.trim())) {
                return 'Please enter a valid email address.';
              }
              return null;
            },
          ),
          const SizedBox(height: 28),
          PrimaryButton(
            label: 'Send Instructions',
            onPressed: _submit,
          ),
          const SizedBox(height: 24),
          Center(
            child: GestureDetector(
              onTap: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/auth/login');
                }
              },
              child: Text(
                'Back to sign in',
                style: AppType.body(
                  13.5,
                  weight: FontWeight.w600,
                  color: AppColors.charcoal,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccess({required bool isWide}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.hairlineStrong, width: 0.8),
          ),
          child: const Icon(
            Icons.mark_email_read_outlined,
            size: 28,
            color: AppColors.oliveGrey,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Check your inbox',
          style: AppType.display(
            isWide ? 30 : 26,
            color: AppColors.charcoal,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'We have dispatched instructions to ${_emailController.text.trim()} if an active account is linked to it.',
          textAlign: TextAlign.center,
          style: AppType.body(
            13,
            color: AppColors.mutedText,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 28),
        PrimaryButton(
          label: 'Back to Sign In',
          onPressed: () => context.go('/auth/login'),
        ),
      ],
    );
  }
}

