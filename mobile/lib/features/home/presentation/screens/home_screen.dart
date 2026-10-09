import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

    final items =
        wardrobeState?.asData?.value.items ?? const <WardrobeItemModel>[];
    final totalCount = wardrobeState?.asData?.value.total ?? items.length;

    final gapsAsync = ref.watch(wardrobeGapsProvider);

    final topPadding = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      body: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(opacity: 0.65)),
          RefreshIndicator(
            color: AppColors.acid,
            backgroundColor: AppColors.raised,
            edgeOffset: topPadding + 52,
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
                // Pinned Sticky Editorial Masthead (frosted glass blur & safe-area protected)
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickyHomeMastheadDelegate(
                    topPadding: topPadding,
                    onNotification: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('No new notifications.'),
                        ),
                      );
                    },
                    onProfile: () => context.go('/profile'),
                  ),
                ),

                // Sculptural Muse & Kinetic ChromeOrb Hero
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Reveal(
                                child: Text(
                                  _getGreeting(l10n).toUpperCase(),
                                  style: AppType.label(
                                    size: 10.5,
                                    color: AppColors.muted,
                                    tracking: 2.0,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Reveal(
                                delay: const Duration(milliseconds: 100),
                                child: Text(
                                  displayName,
                                  style: AppType.display(
                                    40,
                                    italic: true,
                                    color: AppColors.bone,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Reveal(
                          delay: const Duration(milliseconds: 200),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.acid.withValues(
                                    alpha: 0.18,
                                  ),
                                  blurRadius: 28,
                                  spreadRadius: -4,
                                ),
                              ],
                            ),
                            child: const ChromeOrb(size: 80),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Poetic Haute-Couture Marquee
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Marquee(
                      text:
                          'TIMELESS ESSENTIALS  ✦  INTENTIONAL SILHOUETTES  ✦  THE MODERN ROTATION  ✦  EFFORTLESS PROPORTIONS  ✦  CURATED DRESSING  ✦  ',
                      style: AppType.label(
                        size: 9.5,
                        color: AppColors.muted,
                        tracking: 1.8,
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

                const SliverToBoxAdapter(child: SizedBox(height: 34)),

                // Digital Wardrobe Header (Editorial Luxury - Mobbin/Dribbble level)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: AppColors.acid
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: AppColors.acid
                                            .withValues(alpha: 0.35),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.checkroom_outlined,
                                      size: 13,
                                      color: AppColors.acid,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    l10n?.digitalWardrobeTitle.toUpperCase() ??
                                        'DIGITAL WARDROBE',
                                    style: AppType.label(
                                      size: 11,
                                      weight: FontWeight.w800,
                                      tracking: 2.0,
                                      color: AppColors.bone,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                totalCount == 0
                                    ? 'Your digital archive is waiting'
                                    : '$totalCount ${totalCount == 1 ? 'piece' : 'pieces'} indexed in active rotation',
                                style: AppType.body(
                                  12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Pressable(
                          scale: 0.94,
                          onTap: () => context.go('/wardrobe'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.hairlineStrong,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n?.viewAll ?? 'View all',
                                  style: AppType.label(
                                    size: 10.5,
                                    weight: FontWeight.w700,
                                    color: AppColors.acid,
                                    tracking: 0.4,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 12,
                                  color: AppColors.acid,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 16)),

                // Wardrobe Carousel / Empty State (starts flush, zero left gap)
                SliverToBoxAdapter(
                  child: _DigitalWardrobeCarousel(
                    items: items,
                    userId: userId,
                    isLoading: wardrobeState?.isLoading ?? false,
                    l10n: l10n,
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 36)),

                // Quick Actions Section (Editorial Luxury)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: AppColors.acid.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.acid.withValues(alpha: 0.35),
                              width: 0.8,
                            ),
                          ),
                          child: const Icon(
                            Icons.bolt_rounded,
                            size: 14,
                            color: AppColors.acid,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n?.directAccess.toUpperCase() ??
                                    'DIRECT ACCESS',
                                style: AppType.label(
                                  size: 11,
                                  weight: FontWeight.w800,
                                  tracking: 2.0,
                                  color: AppColors.bone,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Atelier workflows & utilities',
                                style: AppType.body(
                                  12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 16)),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildActionTile(
                            context,
                            icon: Icons.add_a_photo_outlined,
                            title: l10n?.addGarment ?? 'Add Garment',
                            subtitle: l10n?.digitizeItem ?? 'Digitize item',
                            onTap: () =>
                                context.push('/wardrobe/add', extra: userId),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildActionTile(
                            context,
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

                // Space for floating nav bar with ample breathing room
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 140 + MediaQuery.paddingOf(context).bottom,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaysLookCard(BuildContext context, AppLocalizations? l10n) {
    return TiltCard(
      maxAngle: 0.18,
      builder: (context, tilt, _) {
        return GlassSurface(
          radius: 24,
          blur: 24,
          tint: const Color(0xE6141417),
          borderColor: AppColors.hairlineStrong,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: Offset(tilt.dx * 12, tilt.dy * 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.acid,
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.acid.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: Offset(tilt.dx * 3, tilt.dy * 3),
                            ),
                          ],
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
                ),
                const SizedBox(height: 18),
                Transform.translate(
                  offset: Offset(tilt.dx * 6, tilt.dy * 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n?.smartStreetwearPalette ?? 'Smart Streetwear Palette',
                        style: AppType.display(26, color: AppColors.bone),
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
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Transform.translate(
                  offset: Offset(tilt.dx * 18, tilt.dy * 18),
                  child: AppButton(
                    label:
                        l10n?.openStylistRecommendation ??
                        'Open Stylist Recommendation',
                    variant: AppButtonVariant.filled,
                    expand: true,
                    onPressed: () => context.go('/stylist'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
                          l10n?.wardrobeIntelligenceTitle ??
                              'Wardrobe Intelligence',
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


  Widget _buildActionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Pressable(
      scale: 0.95,
      haptic: true,
      onTap: onTap,
      child: GlassSurface(
        radius: 18,
        blur: 16,
        borderColor: AppColors.hairlineStrong,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: AppColors.hairline,
                        width: 0.8,
                      ),
                    ),
                    child: Icon(icon, size: 16, color: AppColors.acid),
                  ),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.overlay,
                      border: Border.all(
                        color: AppColors.hairline.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_outward_rounded,
                      size: 12,
                      color: AppColors.muted,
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
                  size: 9.5,
                  color: AppColors.muted,
                  tracking: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

}

class _DigitalWardrobeCarousel extends StatelessWidget {
  const _DigitalWardrobeCarousel({
    required this.items,
    required this.userId,
    required this.isLoading,
    this.l10n,
  });

  final List<WardrobeItemModel> items;
  final String? userId;
  final bool isLoading;
  final AppLocalizations? l10n;

  @override
  Widget build(BuildContext context) {
    if (isLoading && items.isEmpty) {
      return SizedBox(
        height: 236,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (context, index) {
            return SizedBox(
              width: 175,
              height: 236,
              child: GlassSurface(
                radius: 20,
                blur: 16,
                tint: const Color(0x5518181D),
                borderColor: AppColors.hairline,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 60,
                            height: 20,
                            decoration: BoxDecoration(
                              color: AppColors.overlay,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          Container(
                            width: 24,
                            height: 20,
                            decoration: BoxDecoration(
                              color: AppColors.overlay,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        width: 120,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.overlay,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 70,
                        height: 9,
                        decoration: BoxDecoration(
                          color: AppColors.raised,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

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
                  style: AppType.display(18, color: AppColors.bone),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n?.startDigitizingPrompt ??
                      'Start digitizing your wardrobe to receive smart styling ideas.',
                  textAlign: TextAlign.center,
                  style: AppType.body(12.5, color: AppColors.muted),
                ),
                const SizedBox(height: 18),
                AppButton(
                  label: l10n?.addFirstGarment ?? 'Add First Garment',
                  icon: Icons.add_rounded,
                  variant: AppButtonVariant.accent,
                  onPressed: () => context.push(
                    '/wardrobe/add',
                    extra: userId,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final displayItems =
        items.length > 10 ? items.sublist(0, 10) : items;

    return SizedBox(
      height: 236,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: displayItems.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final item = displayItems[index];

          return SizedBox(
            width: 175,
            height: 236,
            child: TiltCard(
              maxAngle: 0.16,
              borderRadius: BorderRadius.circular(20),
              child: _WardrobeCarouselCard(
                item: item,
                userId: userId,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StickyHomeMastheadDelegate extends SliverPersistentHeaderDelegate {
  const _StickyHomeMastheadDelegate({
    required this.topPadding,
    required this.onNotification,
    required this.onProfile,
  });

  final double topPadding;
  final VoidCallback onNotification;
  final VoidCallback onProfile;

  @override
  double get minExtent => topPadding + 52.0;

  @override
  double get maxExtent => topPadding + 52.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final isScrolled = overlapsContent || shrinkOffset > 0;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: isScrolled ? 18.0 : 0.001,
          sigmaY: isScrolled ? 18.0 : 0.001,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: isScrolled
                ? AppColors.voidBlack.withValues(alpha: 0.88)
                : Colors.transparent,
            border: Border(
              bottom: BorderSide(
                color: isScrolled
                    ? AppColors.hairline.withValues(alpha: 0.45)
                    : Colors.transparent,
                width: 0.8,
              ),
            ),
          ),
          padding: EdgeInsets.only(top: topPadding),
          alignment: Alignment.center,
          child: SizedBox(
            height: 52,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'WARDROBE SENSE',
                        style: AppType.label(
                          size: 11,
                          weight: FontWeight.w800,
                          color: AppColors.bone,
                          tracking: 2.2,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.overlay,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: Text(
                          'ATELIER',
                          style: AppType.label(
                            size: 8,
                            weight: FontWeight.w700,
                            tracking: 1.2,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GlassIconButton(
                        icon: Icons.notifications_none_outlined,
                        tooltip: 'Notifications',
                        size: 38,
                        onPressed: onNotification,
                      ),
                      const SizedBox(width: 8),
                      GlassIconButton(
                        icon: Icons.person_outline_rounded,
                        tooltip: 'Profile',
                        size: 38,
                        onPressed: onProfile,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyHomeMastheadDelegate oldDelegate) {
    return oldDelegate.topPadding != topPadding;
  }
}

class _WardrobeCarouselCard extends StatelessWidget {
  const _WardrobeCarouselCard({
    required this.item,
    required this.userId,
  });

  final WardrobeItemModel item;
  final String? userId;

  @override
  Widget build(BuildContext context) {
    final rawImageUrl = item.images.isNotEmpty
        ? (item.images.first.url ?? item.images.first.objectKey)
        : null;
    final resolved = rawImageUrl != null ? resolveImageUrl(rawImageUrl) : null;

    return Pressable(
      scale: 0.96,
      haptic: true,
      onTap: () {
        HapticFeedback.lightImpact();
        context.go('/wardrobe/${item.id}', extra: userId);
      },
      child: GlassSurface(
        radius: 20,
        blur: 18,
        tint: const Color(0xCC141418),
        borderColor: AppColors.hairlineStrong,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Image Backdrop
            if (resolved != null)
              Image.network(
                resolved,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _buildFallbackBackground(),
              )
            else
              _buildFallbackBackground(),

            // Haute Couture Vignette / Gradient
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.30),
                    Colors.black.withValues(alpha: 0.05),
                    Colors.black.withValues(alpha: 0.45),
                    AppColors.voidBlack.withValues(alpha: 0.92),
                  ],
                  stops: const [0.0, 0.35, 0.65, 1.0],
                ),
              ),
            ),

            // Floating Badges Layer (Top)
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Floating Category Pill
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.voidBlack.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.hairlineStrong,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getWardrobeCategoryIcon(item.category),
                            size: 11,
                            color: AppColors.acid,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              item.category.name.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.label(
                                size: 8.5,
                                weight: FontWeight.w700,
                                color: AppColors.bone,
                                tracking: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Floating Favorite / Wear Badge
                  if (item.isFavorite)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.voidBlack.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.hairlineStrong,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.favorite_rounded,
                            size: 11,
                            color: AppColors.acid,
                          ),
                          SizedBox(width: 3),
                          Text(
                            'FAV',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              color: AppColors.acid,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (item.wearCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.voidBlack.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.hairlineStrong,
                        ),
                      ),
                      child: Text(
                        '${item.wearCount}× WORN',
                        style: AppType.label(
                          size: 8,
                          weight: FontWeight.w700,
                          color: AppColors.boneDim,
                          tracking: 0.6,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppColors.voidBlack.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.hairline,
                        ),
                      ),
                      child: const Icon(
                        Icons.bookmark_border_rounded,
                        size: 11,
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
            ),

            // Card Editorial Label Details (Bottom)
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.body(
                      13,
                      weight: FontWeight.w700,
                      color: AppColors.bone,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (item.brand != null &&
                          item.brand!.trim().isNotEmpty) ...[
                        Flexible(
                          child: Text(
                            item.brand!.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.label(
                              size: 8.5,
                              weight: FontWeight.w600,
                              color: AppColors.boneDim,
                              tracking: 0.6,
                            ),
                          ),
                        ),
                        Text(
                          ' · ',
                          style: AppType.label(
                            size: 8.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                      Text(
                        item.primaryColor.toUpperCase(),
                        style: AppType.label(
                          size: 8.5,
                          color: AppColors.muted,
                          tracking: 0.6,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallbackBackground() {
    return Container(
      color: AppColors.overlay,
      child: Center(
        child: Icon(
          _getWardrobeCategoryIcon(item.category),
          size: 32,
          color: AppColors.boneDim.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

IconData _getWardrobeCategoryIcon(WardrobeCategory category) {
  return switch (category) {
    WardrobeCategory.tops => Icons.checkroom,
    WardrobeCategory.bottoms => Icons.dry_cleaning,
    WardrobeCategory.outerwear => Icons.layers_outlined,
    WardrobeCategory.footwear => Icons.skateboarding,
    WardrobeCategory.accessories => Icons.watch_outlined,
  };
}
