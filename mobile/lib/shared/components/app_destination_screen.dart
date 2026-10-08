import 'package:flutter/material.dart';

import '../../design/design.dart';

class AppDestinationScreen extends StatelessWidget {
  const AppDestinationScreen({
    required this.title,
    required this.subtitle,
    required this.icon,
    super.key,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar.large(
            backgroundColor: AppColors.voidBlack,
            title: Text(
              title,
              style: AppType.display(
                32,
                color: AppColors.bone,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            sliver: SliverToBoxAdapter(
              child: GlassSurface(
                radius: 24,
                borderColor: AppColors.hairlineStrong,
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.raised,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Icon(icon, size: 32, color: AppColors.acid),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      style: AppType.display(
                        24,
                        color: AppColors.bone,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      style: AppType.body(
                        14,
                        color: AppColors.muted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'FOUNDATION SCREEN',
                      style: AppType.label(
                        size: 10,
                        weight: FontWeight.w700,
                        tracking: 2.0,
                        color: AppColors.acid,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
