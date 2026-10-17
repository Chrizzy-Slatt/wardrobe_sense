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

/// Wardrobe Sense — Option A: Editorial Split Register Screen.
///
/// Features:
/// - Editorial fashion photography hero with Instrument Serif typography.
/// - Integrated brand identity ("WARDROBE SENSE // ATELIER").
/// - Clean, quiet lower registration form on warm ivory canvas.
/// - Keyboard-safe single child scroll view avoiding RenderFlex overflow.
/// - Responsive horizontal split on desktop/tablet (width >= 900px).
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  static const String editorialHeroImageUrl =
      'https://images.unsplash.com/photo-1490481651871-ab68de25d43d?auto=format&fit=crop&w=1200&q=85';

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _confirmPasswordController;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    await ref.read(authControllerProvider.notifier).register(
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
                            child: _buildRegistrationForm(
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
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
                      child: _buildRegistrationForm(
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

  /// Upper Editorial Hero Section with photograph, back button, and headline.
  Widget _buildEditorialHero({required bool isWide}) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Dark Base Canvas
        Container(
          color: const Color(0xFF161513),
        ),

        // Campaign Photograph
        Image.network(
          RegisterScreen.editorialHeroImageUrl,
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

        // Tactile Film Grain
        const Positioned.fill(child: GrainOverlay()),

        // Hero Typography & Navigation Bar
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
                // Top Action & Identity Bar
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
                        tooltip: context.l10n.backButton,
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
                      'ATELIER REGISTRATION',
                      style: AppType.label(
                        size: 9.5,
                        tracking: 2.0,
                        weight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.80),
                      ),
                    ),
                  ],
                ),

                // Lower Editorial Copy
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
                        'NEW CURATOR PASS',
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
                      'Begin Your\nArchive.',
                      style: AppType.display(
                        isWide ? 48 : 34,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Join the atelier and build an intentional wardrobe.',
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

  /// Lower Registration Section: Refined form inside FloatingGlassContainer with typographic watermark.
  Widget _buildRegistrationForm({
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

        // Main Registration Content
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

              // Editorial Headline in Syne
              Text(
                'Begin Your\nArchive.',
                style: AppType.display(
                  isWide ? 44 : 36,
                  color: AppColors.primaryInkLight,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),

              // Plus Jakarta Sans Subtitle
              Text(
                context.l10n.registerSubtitle,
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
                    const SizedBox(height: 16),

                    AppTextField(
                      label: context.l10n.passwordLabel,
                      hint: 'At least 8 characters',
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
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
                    const SizedBox(height: 16),

                    AppTextField(
                      label: context.l10n.confirmPasswordLabel,
                      hint: context.l10n.confirmPasswordHint,
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirmPassword,
                      textInputAction: TextInputAction.done,
                      prefixIcon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppColors.secondaryMutedText,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureConfirmPassword = !_obscureConfirmPassword;
                          });
                        },
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return context.l10n.confirmPasswordRequired;
                        }
                        if (value != _passwordController.text) {
                          return context.l10n.passwordsDoNotMatch;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 22),

                    PrimaryButton(
                      label: context.l10n.createAccount,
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
                      '${context.l10n.alreadyHaveAccount} ',
                      style: AppType.body(
                        13,
                        color: AppColors.secondaryMutedText,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/auth/login');
                        }
                      },
                      child: Text(
                        context.l10n.signIn,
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

