import 'package:flutter/material.dart';

import '../../../../core/localization/widgets/language_selector_button.dart';
import '../../../../design/design.dart';
import '../../../../l10n/app_localizations.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      body: Stack(
        children: [
          const Positioned.fill(
            child: AuroraBackground(
              opacity: 0.65,
            ),
          ),
          SafeArea(
            child: Stack(
              children: [
                const Positioned(
                  top: 12,
                  right: 20,
                  child: LanguageSelectorButton(),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Spacer(),
                        const ChromeOrb(
                          size: 110,
                        ),
                        const SizedBox(height: 36),
                        Text(
                          l10n?.appTitle ?? 'WARDROBE SENSE',
                          style: AppType.label(
                            size: 12,
                            weight: FontWeight.w700,
                            tracking: 3.5,
                            color: AppColors.acid,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          l10n?.appTaglineBreak ??
                              'Know Your Wardrobe.\nDress Smarter. Shop Better.',
                          textAlign: TextAlign.center,
                          style: AppType.display(
                            26,
                            color: AppColors.bone,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.acid,
                            ),
                          ),
                        ),
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
