import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/image_url_resolver.dart';
import '../../../../design/design.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../stylist/presentation/providers/stylist_providers.dart';
import '../../../wardrobe/data/models/wardrobe_enums.dart';
import '../../../wardrobe/data/models/wardrobe_item_model.dart';
import '../../../wardrobe/presentation/providers/wardrobe_list_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _getGreeting(AppLocalizations? l10n) {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return l10n?.goodMorning ?? 'Good morning';
    } else if (hour < 17) {
      return l10n?.goodAfternoon ?? 'Good afternoon';
    } else {
      return l10n?.goodEvening ?? 'Good evening';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final authState = ref.watch(authControllerProvider);

    final displayName = authState is AuthStateAuthenticated
        ? authState.displayName ?? 'Fashion Enthusiast'
        : 'There';
    final userId = authState.userId;

    final wardrobeState = userId != null
        ? ref.watch(wardrobeListControllerProvider(userId))
        : null;

    final items = wardrobeState?.asData?.value.items ?? const <WardrobeItemModel>[];
    final totalCount = wardrobeState?.asData?.value.total ?? items.length;

    final gapsAsync = ref.watch(wardrobeGapsProvider);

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
            bottom: false,
            child: RefreshIndicator(
              color: AppColors.acid,
              backgroundColor: AppColors.raised,
              onRefresh: () async {
                if (userId != null) {
                  await Future.wait([
                    ref
                        .read(wardrobeListControllerProvider(userId).notifier)
                        .refresh(),
                    ref.refresh(wardrobeGapsProvider.future),
                  ]);
                }
              },
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  // Editorial Top Bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.acid,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'WS // 2026',
                                style: AppType.label(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: AppColors.boneDim,
                                  tracking: 1.5,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              GlassIconButton(
                                icon: Icons.notifications_none_outlined,
                                tooltip: 'Notifications',
                                size: 40,
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('No new notifications.'),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 10),
                              GlassIconButton(
                                icon: Icons.person_outline_rounded,
                                tooltip: 'Profile',
                                size: 40,
                                onPressed: () => context.go('/profile'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Hero Title & 3D Interactive Orb
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Reveal(
                                  child: Text(
                                    '${_getGreeting(l10n).toUpperCase()} —',
                                    style: AppType.label(
                                      size: 11,
                                      color: AppColors.muted,
                                      tracking: 2.0,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Reveal(
                                  delay: const Duration(milliseconds: 100),
                                  child: Text(
                                    displayName,
                                    style: AppType.display(
                                      38,
                                      color: AppColors.bone,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Reveal(
                            delay: Duration(milliseconds: 200),
                            child: ChromeOrb(size: 72),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Editorial Marquee ticker
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: Marquee(
                        text: 'WARDROBE SENSE  ·  INTELLIGENT FASHION  ·  NEURAL OUTFIT SCORING  ·  CURATED COMMERCE  ·  ',
                        style: AppType.label(
                          size: 10,
                          color: AppColors.muted,
                          tracking: 1.6,
                        ),
                      ),
                    ),
                  ),

                  // Today's Look Highlight Card (3D Tilt)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Reveal(
                        delay: const Duration(milliseconds: 250),
                        child: _buildTodaysLookCard(context, l10n),
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),

                  // Wardrobe Gap & Intelligence Banner
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Reveal(
                        delay: const Duration(milliseconds: 300),
                        child: _buildWardrobeInsightBanner(
                          context,
                          totalCount,
                          gapsAsync,
                          l10n,
                        ),
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 32)),

                  // Digital Wardrobe Header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: SectionLabel(
                        title: l10n?.digitalWardrobeTitle.toUpperCase() ?? 'DIGITAL WARDROBE',
                        index: '01',
                        trailing: Pressable(
                          onTap: () => context.go('/wardrobe'),
                          child: Text(
                            '${l10n?.viewAll ?? 'View all'} ($totalCount)',
                            style: AppType.label(
                              size: 11,
                              color: AppColors.acid,
                              weight: FontWeight.w600,
                              tracking: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 14)),

                  // Wardrobe Carousel / Empty State
                  SliverToBoxAdapter(
                    child: _buildRecentItemsList(context, items, userId, l10n),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 32)),

                  // Quick Actions Section
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: SectionLabel(
                        title: l10n?.directAccess ?? 'DIRECT ACCESS',
                        index: '02',
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 14)),

                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildActionTile(
                              context,
                              index: '01',
                              icon: Icons.add_a_photo_outlined,
                              title: l10n?.addGarment ?? 'Add Garment',
                              subtitle: l10n?.digitizeItem ?? 'Digitize item',
                              onTap: () => context.push('/wardrobe/add', extra: userId),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildActionTile(
                              context,
                              index: '02',
                              icon: Icons.auto_awesome_outlined,
                              title: l10n?.askAiStylist ?? 'AI Stylist',
                              subtitle: l10n?.generateLooks ?? 'Generate looks',
                              onTap: () => context.go('/stylist'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildActionTile(
                              context,
                              index: '03',
                              icon: Icons.shopping_bag_outlined,
                              title: l10n?.shopSense ?? 'Shop Sense',
                              subtitle: l10n?.complement ?? 'Complement',
                              onTap: () => context.go('/shop'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Space for floating nav bar
                  const SliverToBoxAdapter(child: SizedBox(height: 110)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaysLookCard(BuildContext context, AppLocalizations? l10n) {
    return TiltCard(
      maxAngle: 0.15,
      child: GlassSurface(
        radius: 24,
        blur: 24,
        tint: const Color(0xE6141417),
        borderColor: AppColors.hairlineStrong,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.acid,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      l10n?.todaysLook.toUpperCase() ?? "TODAY'S SUGGESTION",
                      style: AppType.label(
                        size: 9.5,
                        color: AppColors.voidBlack,
                        weight: FontWeight.w800,
                        tracking: 1.2,
                      ),
                    ),
                  ),
                  Text(
                    'Casual • 28°C',
                    style: AppType.label(
                      size: 11,
                      color: AppColors.boneDim,
                      weight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                l10n?.smartStreetwearPalette ?? 'Smart Streetwear Palette',
                style: AppType.display(
                  26,
                  color: AppColors.bone,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n?.streetwearDescription ??
                    'Balanced neutral layers engineered for warm campus days and transition into casual evenings.',
                style: AppType.body(
                  13,
                  color: AppColors.muted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              AppButton(
                label: l10n?.openStylistRecommendation ?? 'Open Stylist Recommendation',
                variant: AppButtonVariant.filled,
                expand: true,
                onPressed: () => context.go('/stylist'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWardrobeInsightBanner(
    BuildContext context,
    int totalItems,
    AsyncValue<dynamic> gapsAsync,
    AppLocalizations? l10n,
  ) {
    final liveSummary = gapsAsync.asData?.value.summary;
    final fallbackSummary = totalItems == 0
        ? 'You have not digitized any clothing items yet. Add pieces to unlock styling and gap detection.'
        : 'You currently have $totalItems clothing item${totalItems == 1 ? '' : 's'} registered. Analyzing your wardrobe coverage...';

    final text = liveSummary ?? fallbackSummary;

    return Pressable(
      onTap: () => context.go('/stylist'),
      child: GlassSurface(
        radius: 18,
        blur: 18,
        borderColor: AppColors.hairline,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.overlay,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: const Icon(
                  Icons.insights_outlined,
                  size: 20,
                  color: AppColors.acid,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n?.wardrobeIntelligenceTitle ?? 'Wardrobe Intelligence',
                          style: AppType.body(
                            14,
                            weight: FontWeight.w700,
                            color: AppColors.bone,
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      text,
                      style: AppType.body(
                        12.5,
                        color: AppColors.boneDim,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentItemsList(
    BuildContext context,
    List<WardrobeItemModel> items,
    String? userId,
    AppLocalizations? l10n,
  ) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: GlassSurface(
          radius: 20,
          blur: 16,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.raised,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: const Icon(
                    Icons.checkroom_outlined,
                    size: 24,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n?.noItemsAddedYet ?? 'No items added yet',
                  style: AppType.display(
                    18,
                    color: AppColors.bone,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n?.startDigitizingPrompt ??
                      'Start digitizing your wardrobe to receive smart styling ideas.',
                  textAlign: TextAlign.center,
                  style: AppType.body(
                    12.5,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 18),
                AppButton(
                  label: l10n?.addFirstGarment ?? 'Add First Garment',
                  icon: Icons.add_rounded,
                  variant: AppButtonVariant.accent,
                  onPressed: () => context.push('/wardrobe/add', extra: userId),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final displayItems = items.length > 8 ? items.sublist(0, 8) : items;

    return SizedBox(
      height: 164,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: displayItems.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final item = displayItems[index];
          final rawImageUrl = item.images.isNotEmpty
              ? (item.images.first.url ?? item.images.first.objectKey)
              : null;
          final resolved = rawImageUrl != null ? resolveImageUrl(rawImageUrl) : null;

          return Pressable(
            onTap: () => context.go('/wardrobe/${item.id}', extra: userId),
            child: SizedBox(
              width: 124,
              child: GlassSurface(
                radius: 18,
                blur: 16,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.overlay,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: resolved != null
                              ? Image.network(
                                  resolved,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Center(
                                    child: Icon(
                                      _getCategoryIcon(item.category),
                                      size: 22,
                                      color: AppColors.boneDim,
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Icon(
                                    _getCategoryIcon(item.category),
                                    size: 22,
                                    color: AppColors.boneDim,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.body(
                          12.5,
                          weight: FontWeight.w600,
                          color: AppColors.bone,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.primaryColor.toUpperCase(),
                        maxLines: 1,
                        style: AppType.label(
                          size: 9.5,
                          color: AppColors.muted,
                          tracking: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required String index,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Pressable(
      onTap: onTap,
      child: GlassSurface(
        radius: 18,
        blur: 16,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 20, color: AppColors.acid),
                  Text(
                    index,
                    style: AppType.label(
                      size: 9,
                      color: AppColors.faint,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.body(
                  12.5,
                  weight: FontWeight.w700,
                  color: AppColors.bone,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.label(
                  size: 10,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getCategoryIcon(WardrobeCategory category) {
    return switch (category) {
      WardrobeCategory.tops => Icons.checkroom,
      WardrobeCategory.bottoms => Icons.dry_cleaning,
      WardrobeCategory.outerwear => Icons.layers_outlined,
      WardrobeCategory.footwear => Icons.skateboarding,
      WardrobeCategory.accessories => Icons.watch_outlined,
    };
  }
}
