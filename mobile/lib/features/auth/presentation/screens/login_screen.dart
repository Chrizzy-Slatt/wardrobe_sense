import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/localization/l10n_extension.dart';
import '../../../../design/design.dart';
import '../../../../shared/widgets/buttons/primary_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../providers/auth_providers.dart';


/// Wardrobe Sense — Option A: Editorial Split Login Screen.
///
/// Features:
/// - Prominent photographic editorial hero with Instrument Serif headlines.
/// - Integrated brand identity ("WARDROBE SENSE", "ATELIER & ARCHIVE // NO. 26").
/// - Distinct, contrasting lower authentication section on warm ivory.
/// - Keyboard-safe scroll behavior to avoid any RenderFlex overflow.
/// - Responsive horizontal split on desktop/tablet (width >= 768px).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  static const String editorialHeroImageUrl =
      'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?auto=format&fit=crop&w=1200&q=85';

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    await ref.read(authControllerProvider.notifier).login(
          email: email,
          password: password,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    ref.listen(authControllerProvider, (previous, next) {
      if (next is AuthStateError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.message),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    });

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
                            child: _buildAuthenticationForm(
                              authState: authState,
                              isLoading: isLoading,
                              isWide: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          // Mobile Viewport: Vertical Editorial Split with keyboard-safe scroll
          final heroHeight = math.max(
            260.0,
            constraints.maxHeight * 0.42,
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
                      child: _buildAuthenticationForm(
                        authState: authState,
                        isLoading: isLoading,
                        isWide: false,
                      ),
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

  /// Upper Editorial Section: High-fashion photography canvas with serif headline.
  Widget _buildEditorialHero({required bool isWide}) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Architectural Dark Canvas Base
        Container(
          color: const Color(0xFF161513),
        ),

        // Fashion Campaign Photograph
        Image.network(
          LoginScreen.editorialHeroImageUrl,
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.2),
          errorBuilder: (context, error, stackTrace) => const SizedBox.expand(),
        ),

        // Editorial Scrim & Vignette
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

        // Tactile Editorial Film Grain
        const Positioned.fill(child: GrainOverlay()),

        // Hero Editorial Typography & Brand Identity
        SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 36.0 : 22.0,
              vertical: isWide ? 36.0 : 18.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top Masthead & Monogram
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        'WARDROBE SENSE',
                        overflow: TextOverflow.ellipsis,
                        style: AppType.label(
                          size: 11,
                          tracking: 2.8,
                          weight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.95),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'VOL. 26',
                      style: AppType.label(
                        size: 9.5,
                        tracking: 1.8,
                        weight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.70),
                      ),
                    ),
                  ],
                ),

                // Lower Editorial Headline & Edition Label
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
                        'EDITORIAL EDITION',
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
                      'Your Style,\nYour Story.',
                      style: AppType.display(
                        isWide ? 48 : 36,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'An intentional wardrobe archive and personal atelier.',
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

  /// Lower Authentication Section: Refined form inside FloatingGlassContainer with typographic watermark.
  Widget _buildAuthenticationForm({
    required AuthState authState,
    required bool isLoading,
    required bool isWide,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Giant Background Typographic Watermark ("WARDROBE\nSENSE" in Syne, 96pt, 4% opacity)
        Positioned(
          top: -20,
          right: -20,
          child: IgnorePointer(
            child: Text(
              'WARDROBE\nSENSE',
              textAlign: TextAlign.right,
              style: GoogleFonts.syne(
                fontSize: 88,
                fontWeight: FontWeight.w900,
                height: 0.88,
                letterSpacing: -3.0,
                color: AppColors.primaryInkLight.withValues(alpha: 0.04),
              ),
            ),
          ),
        ),

        // Main Authentication Content
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Technical Monospace Header
              Text(
                'ISSUE 01 // PERSONAL STYLING SYSTEM',
                style: AppType.label(
                  size: 11,
                  weight: FontWeight.w700,
                  tracking: 1.5,
                  color: AppColors.secondaryMutedText,
                ),
              ),
              const SizedBox(height: 12),

              // Welcome Back Label for test compatibility & narrative flow
              Text(
                context.l10n.welcomeBack,
                style: AppType.body(
                  14,
                  weight: FontWeight.w600,
                  color: AppColors.secondaryMutedText,
                ),
              ),
              const SizedBox(height: 6),

              // Large Editorial Syne Headline
              Text(
                'Know Your\nWardrobe.',
                style: AppType.display(
                  isWide ? 44 : 36,
                  color: AppColors.primaryInkLight,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),

              // Plus Jakarta Sans Subtitle
              Text(
                context.l10n.signInSubtitle,
                style: AppType.body(
                  13.5,
                  color: AppColors.secondaryMutedText,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),

              if (authState case AuthStateError(:final message)) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 16,
                        color: AppColors.danger,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          message,
                          style: AppType.body(
                            12,
                            color: AppColors.danger,
                            weight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // FloatingGlassContainer wrapping inputs and submit button
              FloatingGlassContainer(
                padding: const EdgeInsets.all(22),
                borderRadius: BorderRadius.circular(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      label: context.l10n.emailLabel,
                      hint: 'name@example.com',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      prefixIcon: Icons.email_outlined,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return context.l10n.emailRequired;
                        }
                        final emailRegex =
                            RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                        if (!emailRegex.hasMatch(value.trim())) {
                          return context.l10n.validEmailRequired;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),

                    AppTextField(
                      label: context.l10n.passwordLabel,
                      hint: '••••••••',
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      prefixIcon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppColors.secondaryMutedText,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return context.l10n.passwordRequired;
                        }
                        if (value.length < 8) {
                          return context.l10n.passwordLengthRequired;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),

                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.push('/auth/forgot-password'),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          context.l10n.forgotPassword,
                          style: AppType.label(
                            size: 11,
                            weight: FontWeight.w600,
                            color: AppColors.primaryInkLight,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    PrimaryButton(
                      label: context.l10n.signIn,
                      isLoading: isLoading,
                      useMonoArrow: true,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      "${context.l10n.dontHaveAccount} ",
                      style: AppType.body(
                        13,
                        color: AppColors.secondaryMutedText,
                      ),
                    ),
                    Pressable(
                      onTap: () => context.push('/auth/register'),
                      child: Text(
                        context.l10n.createOne,
                        style: AppType.body(
                          13,
                          weight: FontWeight.w700,
                          color: AppColors.primaryInkLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}


