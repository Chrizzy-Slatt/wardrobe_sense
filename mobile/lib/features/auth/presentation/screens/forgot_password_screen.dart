import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../design/design.dart';
import '../../../../shared/widgets/buttons/primary_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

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
      backgroundColor: AppColors.voidBlack,
      body: Stack(
        children: [
          const Positioned.fill(
            child: AuroraBackground(
              opacity: 0.5,
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: _submitted ? _buildSuccess() : _buildForm(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlassIconButton(
                icon: Icons.arrow_back,
                tooltip: 'Back',
                size: 40,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/auth/login');
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'WARDROBE SENSE',
            style: AppType.label(
              size: 11,
              tracking: 2.5,
              weight: FontWeight.w700,
              color: AppColors.acid,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Reset password',
            style: AppType.display(
              38,
              color: AppColors.bone,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter your registered email address. If an account exists, you will receive password reset instructions.',
            style: AppType.body(
              13.5,
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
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
          const SizedBox(height: 32),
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
                  color: AppColors.muted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccess() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.raised,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.hairlineStrong),
          ),
          child: const Icon(
            Icons.mark_email_read_outlined,
            size: 32,
            color: AppColors.acid,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Check your inbox',
          style: AppType.display(
            32,
            color: AppColors.bone,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'We have dispatched instructions to ${_emailController.text.trim()} if an active account is linked to it.',
          textAlign: TextAlign.center,
          style: AppType.body(
            14,
            color: AppColors.muted,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 36),
        PrimaryButton(
          label: 'Back to Sign In',
          onPressed: () => context.go('/auth/login'),
        ),
      ],
    );
  }
}
