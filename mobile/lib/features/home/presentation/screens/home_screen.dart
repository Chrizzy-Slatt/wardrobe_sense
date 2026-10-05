import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/image_url_resolver.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../stylist/presentation/providers/stylist_providers.dart';
import '../../../wardrobe/data/models/wardrobe_enums.dart';
import '../../../wardrobe/data/models/wardrobe_item_model.dart';
import '../../../wardrobe/presentation/providers/wardrobe_list_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning';
    } else if (hour < 17) {
      return 'Good afternoon';
    } else {
      return 'Good evening';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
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
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_getGreeting()},',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.5),
                letterSpacing: 0.5,
              ),
            ),
            Text(
              displayName,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('No new notifications.')),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/profile'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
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
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Today's Look Highlight Card
                _buildTodaysLookCard(context, theme, colorScheme),
                const SizedBox(height: 24),

                // Wardrobe Gap & Intelligence Banner
                _buildWardrobeInsightBanner(
                  context,
                  theme,
                  colorScheme,
                  totalCount,
                  gapsAsync,
                ),
                const SizedBox(height: 28),

                // Wardrobe Overview / Quick Stats
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'DIGITAL WARDROBE',
                      style: theme.textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.go('/wardrobe'),
                      child: Text(
                        'View all ($totalCount)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildRecentItemsList(context, theme, colorScheme, items, userId),
                const SizedBox(height: 28),

                // Core Product Pillars / Actions
                Text(
                  'QUICK ACTIONS',
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildActionTile(
                        context,
                        theme,
                        colorScheme,
                        icon: Icons.add_a_photo_outlined,
                        title: 'Add Garment',
                        subtitle: 'Digitize item',
                        onTap: () => context.push('/wardrobe/add', extra: userId),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildActionTile(
                        context,
                        theme,
                        colorScheme,
                        icon: Icons.auto_awesome_outlined,
                        title: 'AI Stylist',
                        subtitle: 'Generate looks',
                        onTap: () => context.go('/stylist'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildActionTile(
                        context,
                        theme,
                        colorScheme,
                        icon: Icons.shopping_bag_outlined,
                        title: 'Shop Sense',
                        subtitle: 'Complement',
                        onTap: () => context.go('/shop'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTodaysLookCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.onSurface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.surface.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "TODAY'S SUGGESTION",
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.surface,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Text(
                'Casual • 28°C',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.surface.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Smart Streetwear Palette',
            style: theme.textTheme.titleLarge?.copyWith(
              color: colorScheme.surface,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Balanced neutral layers engineered for warm campus days and transition into casual evenings.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.surface.withValues(alpha: 0.75),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: () => context.go('/stylist'),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.surface,
                foregroundColor: colorScheme.onSurface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Open Stylist Recommendation',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWardrobeInsightBanner(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    int totalItems,
    AsyncValue<dynamic> gapsAsync,
  ) {
    final liveSummary = gapsAsync.asData?.value.summary;
    final fallbackSummary = totalItems == 0
        ? 'You have not digitized any clothing items yet. Add pieces to unlock styling and gap detection.'
        : 'You currently have $totalItems clothing item${totalItems == 1 ? '' : 's'} registered. Analyzing your wardrobe coverage...';

    final text = liveSummary ?? fallbackSummary;

    return GestureDetector(
      onTap: () => context.go('/stylist'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.onSurface.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.insights_outlined,
                size: 20,
                color: colorScheme.onSurface,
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
                        'Wardrobe Intelligence',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: colorScheme.onSurface.withValues(alpha: 0.4),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    text,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.65),
                      height: 1.4,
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

  Widget _buildRecentItemsList(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    List<WardrobeItemModel> items,
    String? userId,
  ) {
    if (items.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.onSurface.withValues(alpha: 0.08),
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.checkroom_outlined,
              size: 40,
              color: colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'No items added yet',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Start digitizing your wardrobe to receive smart styling ideas.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.push('/wardrobe/add', extra: userId),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add First Garment'),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 140,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length > 6 ? 6 : items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final item = items[index];

          return GestureDetector(
            onTap: () {
              context.go('/wardrobe/${item.id}', extra: userId);
            },
            child: Container(
              width: 120,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colorScheme.onSurface.withValues(alpha: 0.08),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colorScheme.onSurface.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: resolveImageUrl(item.images.isNotEmpty
                                ? (item.images.first.url ??
                                    item.images.first.objectKey)
                                : null) !=
                            null
                        ? Image.network(
                            resolveImageUrl(item.images.first.url ??
                                item.images.first.objectKey)!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Center(
                              child: Icon(
                                _getCategoryIcon(item.category),
                                size: 20,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          )
                        : Center(
                            child: Icon(
                              _getCategoryIcon(item.category),
                              size: 20,
                              color: colorScheme.onSurface,
                            ),
                          ),
                  ),
                  const Spacer(),
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.primaryColor,
                    maxLines: 1,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.5),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActionTile(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.onSurface.withValues(alpha: 0.08),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: colorScheme.onSurface),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.55),
                fontSize: 12,
              ),
            ),
          ],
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
