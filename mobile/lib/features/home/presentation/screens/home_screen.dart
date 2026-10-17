import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/image_url_resolver.dart';
import '../../../../design/design.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../stylist/data/models/saved_outfit_model.dart';
import '../../../stylist/presentation/providers/stylist_providers.dart';
import '../../../wardrobe/data/models/wardrobe_enums.dart';
import '../../../wardrobe/data/models/wardrobe_item_model.dart';
import '../../../wardrobe/presentation/providers/wardrobe_list_controller.dart';

/// Wardrobe Sense — Luxury Fashion Editorial Home Screen.
///
/// Visual Direction: High-fashion editorial magazine layout.
/// - Dominant hero outfit photography commanding the page.
/// - Sublime editorial typography with generous whitespace.
/// - Zero boxy dashboard containers or repetitive card walls.
/// - Seamless integrated editor's note and curated archival gallery.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _formatEditorialDate() {
    final now = DateTime.now();
    const months = [
      'JANUARY',
      'FEBRUARY',
      'MARCH',
      'APRIL',
      'MAY',
      'JUNE',
      'JULY',
      'AUGUST',
      'SEPTEMBER',
      'OCTOBER',
      'NOVEMBER',
      'DECEMBER',
    ];
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final authState = ref.watch(authControllerProvider);

    final displayName = authState is AuthStateAuthenticated
        ? authState.displayName ?? 'Curator'
        : 'Curator';
    final userId = authState.userId;

    final wardrobeState = userId != null
        ? ref.watch(wardrobeListControllerProvider(userId))
        : null;

    final items =
        wardrobeState?.asData?.value.items ?? const <WardrobeItemModel>[];
    final totalCount = wardrobeState?.asData?.value.total ?? items.length;

    final gapsAsync = ref.watch(wardrobeGapsProvider);
    final savedOutfitsAsync = ref.watch(savedOutfitsProvider);
    final savedOutfits = savedOutfitsAsync.asData?.value ?? const [];

    final topPadding = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      body: Stack(
        children: [
          const Positioned.fill(child: GrainOverlay()),
          RefreshIndicator(
            color: AppColors.softBlack,
            backgroundColor: AppColors.pureWhite,
            edgeOffset: topPadding + 52,
            onRefresh: () async {
              if (userId != null) {
                await Future.wait([
                  ref
                      .read(wardrobeListControllerProvider(userId).notifier)
                      .refresh(),
                  ref.refresh(wardrobeGapsProvider.future),
                  ref.refresh(savedOutfitsProvider.future),
                ]);
              }
            },
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                // Pinned Minimal Editorial Masthead
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickyHomeMastheadDelegate(
                    topPadding: topPadding,
                    onNotification: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Atelier notifications up to date.'),
                        ),
                      );
                    },
                    onProfile: () => context.go('/profile'),
                  ),
                ),

                // Grand Editorial Greeting with Live Context Badge
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              _formatEditorialDate().toUpperCase(),
                              style: AppType.label(
                                size: 10,
                                color: AppColors.secondaryMutedText,
                                tracking: 1.8,
                                weight: FontWeight.w600,
                              ),
                            ),
                            // Live Context Badge in JetBrains Mono
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.aiSlate,
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: const BoxDecoration(
                                      color: AppColors.acidVolt,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '28°C • CASUAL',
                                    style: AppType.label(
                                      size: 9.5,
                                      weight: FontWeight.w700,
                                      color: AppColors.acidVolt,
                                      tracking: 1.0,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Good Morning,\n$displayName.',
                          style: AppType.display(
                            40,
                            color: AppColors.primaryInkLight,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'The Daily Edit • Calibrated for your schedule & ambient forecast.',
                          style: AppType.body(
                            13.5,
                            color: AppColors.secondaryMutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // DOMINANT VISUAL ELEMENT: Editorial Hero Outfit
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildHeroOutfitFeature(
                      context,
                      l10n,
                      items,
                      savedOutfits,
                      userId,
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 36)),

                // EDITOR'S NOTE: Seamless Insight Section (Pull-Quote Layout)
                SliverToBoxAdapter(
                  child: _buildEditorsNoteSection(
                    context,
                    totalCount,
                    gapsAsync,
                    l10n,
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 40)),

                // THE ARCHIVE: Curated Garment Collection Gallery
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          'The Archive',
                          style: AppType.display(
                            30,
                            color: AppColors.softBlack,
                          ),
                        ),
                        Pressable(
                          scale: 0.96,
                          onTap: () => context.go('/wardrobe'),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View All ($totalCount)',
                                style: AppType.label(
                                  size: 11,
                                  color: AppColors.mutedText,
                                  tracking: 1.0,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 12,
                                color: AppColors.mutedText,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 16)),

                // Archival Garment Carousel with Tall 3:4 Crops
                SliverToBoxAdapter(
                  child: _DigitalWardrobeCarousel(
                    items: items,
                    userId: userId,
                    isLoading: wardrobeState?.isLoading ?? false,
                    l10n: l10n,
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 40)),

                // EDITORIAL INVITATIONS: Curated Archival Workflows
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Atelier Services',
                          style: AppType.display(26, color: AppColors.softBlack),
                        ),
                        const SizedBox(height: 16),
                        _buildEditorialWorkflowSpread(context, userId, l10n),
                      ],
                    ),
                  ),
                ),

                // Generous bottom breathing room for the floating navigation dock
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 120 + MediaQuery.paddingOf(context).bottom,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Dominant Hero Outfit Feature: Spatial, slightly overlapping moodboard collage with floating match badge
  Widget _buildHeroOutfitFeature(
    BuildContext context,
    AppLocalizations? l10n,
    List<WardrobeItemModel> items,
    List<SavedOutfitModel> savedOutfits,
    String? userId,
  ) {
    // If a saved outfit exists, feature it in the moodboard collage
    if (savedOutfits.isNotEmpty && savedOutfits.first.items.isNotEmpty) {
      final outfit = savedOutfits.first;
      final outfitItems = outfit.items;
      final top = outfitItems
              .where((i) => i.category.toUpperCase() == 'TOPS')
              .firstOrNull ??
          outfitItems.firstOrNull;
      final bottom = outfitItems
              .where((i) => i.category.toUpperCase() == 'BOTTOMS')
              .firstOrNull ??
          (outfitItems.length > 1 ? outfitItems[1] : null);
      final footwear = outfitItems
          .where((i) => i.category.toUpperCase() == 'FOOTWEAR')
          .firstOrNull;
      final accessory = outfitItems
          .where((i) =>
              i.category.toUpperCase() == 'ACCESSORIES' ||
              i.category.toUpperCase() == 'OUTERWEAR')
          .firstOrNull;

      final score = outfit.score?.round() ?? 94;

      return _buildMoodboardCollage(
        context: context,
        topUrl: top != null ? resolveImageUrl(top.imageUrl) : null,
        topTag: top?.category.toUpperCase() ?? '01 // TOP',
        bottomUrl: bottom != null ? resolveImageUrl(bottom.imageUrl) : null,
        bottomTag: bottom?.category.toUpperCase() ?? '02 // BOTTOM',
        footwearUrl: footwear != null
            ? resolveImageUrl(footwear.imageUrl)
            : 'https://images.unsplash.com/photo-1549298916-b41d501d3772?auto=format&fit=crop&w=600&q=80',
        footwearTag: footwear?.category.toUpperCase() ?? '03 // FOOTWEAR',
        accessoryUrl: accessory != null
            ? resolveImageUrl(accessory.imageUrl)
            : 'https://images.unsplash.com/photo-1522335789203-aabd1fc54bc9?auto=format&fit=crop&w=600&q=80',
        accessoryTag: accessory?.category.toUpperCase() ?? '04 // ACCESSORY',
        lookTitle: outfit.name ?? 'The Tailored Silhouette',
        lookSubtitle: outfit.explanation ??
            'A composed equilibrium of drape and structured neutrals calibrated for seamless day-to-evening transition.',
        matchBadge: 'STYLE MATCH $score%',
      );
    }

    // If user has wardrobe items, compose an art-directed moodboard from their collection
    if (items.isNotEmpty) {
      final topItem = items
              .where((i) => i.category == WardrobeCategory.tops)
              .firstOrNull ??
          items.first;
      final bottomItem = items
              .where((i) => i.category == WardrobeCategory.bottoms)
              .firstOrNull ??
          (items.length > 1 ? items[1] : null);
      final footwearItem = items
          .where((i) => i.category == WardrobeCategory.footwear)
          .firstOrNull;
      final accessoryItem = items
          .where((i) =>
              i.category == WardrobeCategory.accessories ||
              i.category == WardrobeCategory.outerwear)
          .firstOrNull;

      final topUrl = topItem.images.isNotEmpty
          ? resolveImageUrl(
              topItem.images.first.url ?? topItem.images.first.objectKey,
            )
          : null;
      final bottomUrl = (bottomItem != null && bottomItem.images.isNotEmpty)
          ? resolveImageUrl(
              bottomItem.images.first.url ?? bottomItem.images.first.objectKey,
            )
          : null;
      final footwearUrl = (footwearItem != null && footwearItem.images.isNotEmpty)
          ? resolveImageUrl(
              footwearItem.images.first.url ?? footwearItem.images.first.objectKey,
            )
          : 'https://images.unsplash.com/photo-1549298916-b41d501d3772?auto=format&fit=crop&w=600&q=80';
      final accessoryUrl = (accessoryItem != null && accessoryItem.images.isNotEmpty)
          ? resolveImageUrl(
              accessoryItem.images.first.url ?? accessoryItem.images.first.objectKey,
            )
          : 'https://images.unsplash.com/photo-1522335789203-aabd1fc54bc9?auto=format&fit=crop&w=600&q=80';

      return _buildMoodboardCollage(
        context: context,
        topUrl: topUrl,
        topTag: '01 // TOP',
        bottomUrl: bottomUrl,
        bottomTag: '02 // BOTTOM',
        footwearUrl: footwearUrl,
        footwearTag: '03 // FOOTWEAR',
        accessoryUrl: accessoryUrl,
        accessoryTag: '04 // ACCESSORY',
        lookTitle: '${topItem.name} & ${bottomItem?.name ?? 'Neutral Silhouette'}',
        lookSubtitle:
            'Calibrated for present conditions • ${topItem.primaryColor.toUpperCase()} palette with relaxed proportions.',
        matchBadge: 'STYLE MATCH 94%',
      );
    }

    // Refined Editorial Invitation when wardrobe is empty
    return _buildEmptyArchiveHero(context, l10n, userId);
  }

  /// Spatial, slightly overlapping editorial moodboard collage showing Top, Bottom, Footwear, and Accessory
  Widget _buildMoodboardCollage({
    required BuildContext context,
    required String? topUrl,
    required String topTag,
    required String? bottomUrl,
    required String bottomTag,
    required String? footwearUrl,
    required String footwearTag,
    required String? accessoryUrl,
    required String accessoryTag,
    required String lookTitle,
    required String lookSubtitle,
    required String matchBadge,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        const collageHeight = 390.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Spatial Overlapping Moodboard Canvas
            SizedBox(
              height: collageHeight,
              width: totalWidth,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Layer 1 (Base): Top Piece (Dominant, Left side)
                  Positioned(
                    top: 0,
                    left: 0,
                    width: totalWidth * 0.58,
                    height: 250,
                    child: _buildCollageTile(
                      imageUrl: topUrl,
                      tag: topTag,
                      borderRadius: 12,
                    ),
                  ),

                  // Layer 2: Accessory Piece (Upper Right)
                  Positioned(
                    top: 0,
                    right: 0,
                    width: totalWidth * 0.40,
                    height: 180,
                    child: _buildCollageTile(
                      imageUrl: accessoryUrl,
                      tag: accessoryTag,
                      borderRadius: 12,
                    ),
                  ),

                  // Layer 3 (Overlapping): Bottom Piece (Lower Left, overlapping Top)
                  Positioned(
                    top: 130,
                    left: 16,
                    width: totalWidth * 0.50,
                    height: 250,
                    child: _buildCollageTile(
                      imageUrl: bottomUrl,
                      tag: bottomTag,
                      borderRadius: 12,
                      shadow: true,
                    ),
                  ),

                  // Layer 4 (Overlapping): Footwear Piece (Lower Right, overlapping Accessory)
                  Positioned(
                    top: 195,
                    right: 0,
                    width: totalWidth * 0.45,
                    height: 185,
                    child: _buildCollageTile(
                      imageUrl: footwearUrl,
                      tag: footwearTag,
                      borderRadius: 12,
                      shadow: true,
                    ),
                  ),

                  // Floating Monospace Match Badge ("STYLE MATCH 94%")
                  Positioned(
                    top: 14,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.aiSlate,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.acidVolt,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            matchBadge,
                            style: AppType.label(
                              size: 10,
                              weight: FontWeight.w700,
                              color: AppColors.acidVolt,
                              tracking: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Moodboard Narrative & Action
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lookTitle,
                        style: AppType.display(
                          26,
                          color: AppColors.primaryInkLight,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        lookSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.body(
                          13,
                          color: AppColors.secondaryMutedText,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Pressable(
                  scale: 0.96,
                  onTap: () => context.go('/stylist'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryInkLight,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Wear Look',
                          style: AppType.label(
                            size: 11,
                            weight: FontWeight.w700,
                            color: AppColors.canvasLight,
                            tracking: 1.0,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          '→',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.canvasLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Sleek Horizontal Floating Glass Strip: "Complete This Look"
            _buildCompleteThisLookStrip(context),
          ],
        );
      },
    );
  }

  Widget _buildCollageTile({
    required String? imageUrl,
    required String tag,
    double borderRadius = 12,
    bool shadow = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.paperRaised,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppNetworkImage(
            rawUrl: imageUrl,
            fit: BoxFit.cover,
            placeholder: _buildGarmentPlaceholder(),
          ),
          Positioned(
            top: 10,
            left: 10,
            child: _buildEditorialTag(tag),
          ),
        ],
      ),
    );
  }

  /// Sleek Horizontal Floating Glass Strip for "Complete This Look"
  Widget _buildCompleteThisLookStrip(BuildContext context) {
    return FloatingGlassContainer(
      borderRadius: BorderRadius.circular(12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.acidVolt,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'COMPLETE THIS LOOK // ATELIER COMMERCE',
                    style: AppType.label(
                      size: 9.5,
                      weight: FontWeight.w700,
                      color: AppColors.primaryInkLight,
                      tracking: 1.2,
                    ),
                  ),
                ],
              ),
              Pressable(
                onTap: () => context.go('/shop'),
                child: Row(
                  children: [
                    Text(
                      'SHOP SENSE',
                      style: AppType.label(
                        size: 9,
                        weight: FontWeight.w700,
                        color: AppColors.secondaryMutedText,
                        tracking: 1.0,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '→',
                      style: AppType.label(
                        size: 11,
                        color: AppColors.secondaryMutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildCommerceComplementCard(
                  title: 'Raw Edge Wool Trench',
                  category: 'OUTERWEAR',
                  price: 'Rp 1.450.000',
                  imageUrl:
                      'https://images.unsplash.com/photo-1544441893-675973e31985?auto=format&fit=crop&w=400&q=80',
                  onTap: () => context.go('/shop'),
                ),
                const SizedBox(width: 10),
                _buildCommerceComplementCard(
                  title: 'Travertine Suede Loafer',
                  category: 'FOOTWEAR',
                  price: 'Rp 1.250.000',
                  imageUrl:
                      'https://images.unsplash.com/photo-1533867617858-e7b97e060509?auto=format&fit=crop&w=400&q=80',
                  onTap: () => context.go('/shop'),
                ),
                const SizedBox(width: 10),
                _buildCommerceComplementCard(
                  title: 'Calfskin Minimal Tote',
                  category: 'ACCESSORIES',
                  price: 'Rp 890.000',
                  imageUrl:
                      'https://images.unsplash.com/photo-1548036328-c9fa89d128fa?auto=format&fit=crop&w=400&q=80',
                  onTap: () => context.go('/shop'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommerceComplementCard({
    required String title,
    required String category,
    required String price,
    required String imageUrl,
    required VoidCallback onTap,
  }) {
    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: Container(
        width: 190,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.70),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.subtleBorder.withValues(alpha: 0.4),
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Container(
                width: 44,
                height: 48,
                color: AppColors.paperRaised,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.shopping_bag_outlined,
                    size: 18,
                    color: AppColors.secondaryMutedText,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    category,
                    style: AppType.label(
                      size: 8,
                      weight: FontWeight.w700,
                      color: AppColors.secondaryMutedText,
                      tracking: 0.8,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.body(
                      11.5,
                      weight: FontWeight.w600,
                      color: AppColors.primaryInkLight,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    price,
                    style: AppType.label(
                      size: 9.5,
                      weight: FontWeight.w600,
                      color: AppColors.primaryInkLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyArchiveHero(
    BuildContext context,
    AppLocalizations? l10n,
    String? userId,
  ) {
    return Container(
      height: 340,
      decoration: BoxDecoration(
        color: AppColors.paperRaised,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PERSONAL ARCHIVE',
                style: AppType.label(
                  size: 10,
                  weight: FontWeight.w700,
                  tracking: 2.0,
                  color: AppColors.mutedTaupe,
                ),
              ),
              const Icon(
                Icons.checkroom_outlined,
                size: 20,
                color: AppColors.softBlack,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'The Archival Canvas',
                style: AppType.display(34, color: AppColors.softBlack),
              ),
              const SizedBox(height: 8),
              Text(
                'Digitize your garments to initiate automated silhouette harmony, weather calibration, and curated outfit generation.',
                style: AppType.body(14, color: AppColors.mutedText, height: 1.5),
              ),
            ],
          ),
          Pressable(
            scale: 0.96,
            onTap: () => context.push('/wardrobe/add', extra: userId),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.softBlack,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Digitize First Garment',
                    style: AppType.label(
                      size: 11,
                      weight: FontWeight.w700,
                      color: AppColors.warmIvory,
                      tracking: 1.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: AppColors.warmIvory,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Seamless Editor's Note / Pull-Quote Section
  Widget _buildEditorsNoteSection(
    BuildContext context,
    int totalItems,
    AsyncValue<dynamic> gapsAsync,
    AppLocalizations? l10n,
  ) {
    final liveSummary = gapsAsync.asData?.value.summary;
    final fallbackSummary = totalItems == 0
        ? 'Your wardrobe archive is awaiting its foundational pieces. Begin cataloguing tops and tailoring to unlock gap detection.'
        : 'Your active rotation holds $totalItems pieces. Natural fibers and structured neutral layers dominate your current seasonal profile.';

    final quote = liveSummary ?? fallbackSummary;

    return Container(
      decoration: const BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: AppColors.subtleBorder, width: 0.8),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "EDITOR'S NOTE",
                style: AppType.label(
                  size: 9.5,
                  weight: FontWeight.w700,
                  tracking: 2.2,
                  color: AppColors.mutedTaupe,
                ),
              ),
              Text(
                '$totalItems PIECES INDEXED',
                style: AppType.label(
                  size: 9,
                  weight: FontWeight.w600,
                  tracking: 1.5,
                  color: AppColors.mutedText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '“$quote”',
            style: AppType.display(
              22,
              italic: true,
              color: AppColors.softBlack,
            ).copyWith(height: 1.35),
          ),
          const SizedBox(height: 18),
          Pressable(
            onTap: () => context.go('/stylist'),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Consult AI Stylist',
                  style: AppType.label(
                    size: 11,
                    weight: FontWeight.w700,
                    color: AppColors.softBlack,
                    tracking: 1.0,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 13,
                  color: AppColors.softBlack,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Art-directed Editorial Workflows Spread
  Widget _buildEditorialWorkflowSpread(
    BuildContext context,
    String? userId,
    AppLocalizations? l10n,
  ) {
    return Row(
      children: [
        // Digitize / Add piece
        Expanded(
          child: Pressable(
            scale: 0.97,
            onTap: () => context.push('/wardrobe/add', extra: userId),
            child: Container(
              height: 145,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.pureWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.subtleBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Icon(
                    Icons.add_a_photo_outlined,
                    size: 20,
                    color: AppColors.softBlack,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catalogue Piece',
                        style: AppType.body(
                          14,
                          weight: FontWeight.w700,
                          color: AppColors.softBlack,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Digitize new garment',
                        style: AppType.label(
                          size: 9.5,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        // Shop Curated Complements
        Expanded(
          child: Pressable(
            scale: 0.97,
            onTap: () => context.go('/shop'),
            child: Container(
              height: 145,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.pureWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.subtleBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Icon(
                    Icons.shopping_bag_outlined,
                    size: 20,
                    color: AppColors.softBlack,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shop Sense',
                        style: AppType.body(
                          14,
                          weight: FontWeight.w700,
                          color: AppColors.softBlack,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Curated additions',
                        style: AppType.label(
                          size: 9.5,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditorialTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.warmIvory.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: AppType.label(
          size: 8,
          weight: FontWeight.w700,
          color: AppColors.softBlack,
          tracking: 1.2,
        ),
      ),
    );
  }

  Widget _buildGarmentPlaceholder() {
    return Container(
      color: AppColors.paperRaised,
      child: const Center(
        child: Icon(
          Icons.checkroom_outlined,
          size: 32,
          color: AppColors.subtleBorder,
        ),
      ),
    );
  }
}

/// Curated Horizontal Garment Gallery with large portrait crops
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
        height: 290,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (context, index) {
            return Container(
              width: 195,
              height: 290,
              decoration: BoxDecoration(
                color: AppColors.pureWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.subtleBorder),
              ),
            );
          },
        ),
      );
    }

    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.subtleBorder),
          ),
          padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
          child: Column(
            children: [
              const Icon(
                Icons.checkroom_outlined,
                size: 28,
                color: AppColors.mutedText,
              ),
              const SizedBox(height: 12),
              Text(
                'Archive Uninitialized',
                style: AppType.display(22, color: AppColors.softBlack),
              ),
              const SizedBox(height: 6),
              Text(
                'Add your first wardrobe pieces to begin generating combinations.',
                textAlign: TextAlign.center,
                style: AppType.body(13, color: AppColors.mutedText),
              ),
              const SizedBox(height: 18),
              Pressable(
                scale: 0.96,
                onTap: () => context.push('/wardrobe/add', extra: userId),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softBlack,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Add First Piece',
                    style: AppType.label(
                      size: 11,
                      weight: FontWeight.w700,
                      color: AppColors.warmIvory,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final displayItems = items.length > 10 ? items.sublist(0, 10) : items;

    return SizedBox(
      height: 290,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        itemCount: displayItems.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final item = displayItems[index];

          return SizedBox(
            width: 195,
            height: 290,
            child: _WardrobeCarouselCard(
              item: item,
              userId: userId,
              index: index,
            ),
          );
        },
      ),
    );
  }
}

class _WardrobeCarouselCard extends StatelessWidget {
  const _WardrobeCarouselCard({
    required this.item,
    required this.userId,
    required this.index,
  });

  final WardrobeItemModel item;
  final String? userId;
  final int index;

  @override
  Widget build(BuildContext context) {
    final rawImageUrl = item.images.isNotEmpty
        ? (item.images.first.url ?? item.images.first.objectKey)
        : null;
    final resolved = rawImageUrl != null ? resolveImageUrl(rawImageUrl) : null;

    return Pressable(
      scale: 0.97,
      haptic: true,
      onTap: () {
        HapticFeedback.lightImpact();
        context.go('/wardrobe/${item.id}', extra: userId);
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.subtleBorder, width: 0.8),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dominant Garment Photo
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: AppColors.paperRaised,
                    child: AppNetworkImage(
                      rawUrl: resolved,
                      fit: BoxFit.cover,
                      placeholder: Container(
                        color: AppColors.paperRaised,
                        child: const Center(
                          child: Icon(
                            Icons.checkroom_outlined,
                            size: 26,
                            color: AppColors.subtleBorder,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (item.isFavorite)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: AppColors.warmIvory.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.favorite_rounded,
                          size: 11,
                          color: AppColors.softBlack,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Minimal Caption
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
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
                      weight: FontWeight.w600,
                      color: AppColors.softBlack,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    (item.brand != null && item.brand!.trim().isNotEmpty)
                        ? '${item.brand!.toUpperCase()} · ${item.category.name.toUpperCase()}'
                        : item.category.name.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.label(
                      size: 8.5,
                      color: AppColors.mutedText,
                      tracking: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
          sigmaX: isScrolled ? 16.0 : 0.001,
          sigmaY: isScrolled ? 16.0 : 0.001,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: isScrolled
                ? AppColors.warmIvory.withValues(alpha: 0.95)
                : AppColors.warmIvory.withValues(alpha: 0.88),
            border: Border(
              bottom: BorderSide(
                color: isScrolled
                    ? AppColors.subtleBorder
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
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'WARDROBE SENSE',
                    style: AppType.label(
                      size: 11.5,
                      weight: FontWeight.w700,
                      color: AppColors.softBlack,
                      tracking: 3.0,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MinimalHeaderButton(
                        icon: Icons.notifications_none_outlined,
                        tooltip: 'Notifications',
                        onPressed: onNotification,
                      ),
                      const SizedBox(width: 10),
                      _MinimalHeaderButton(
                        icon: Icons.person_outline_rounded,
                        tooltip: 'Profile',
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

class _MinimalHeaderButton extends StatelessWidget {
  const _MinimalHeaderButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Pressable(
        scale: 0.94,
        onTap: onPressed,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.subtleBorder),
          ),
          child: Icon(icon, size: 18, color: AppColors.softBlack),
        ),
      ),
    );
  }
}
