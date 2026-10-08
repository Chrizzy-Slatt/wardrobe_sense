import 'package:flutter/material.dart';

import '../effects/aurora_background.dart';
import '../motion/motion_widgets.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_typography.dart';
import 'primitives.dart';

/// Page scaffold for the editorial look: optional aurora backdrop, safe-area
/// aware, no app bar chrome. Pair with [EditorialHeader] as the first sliver.
class EditorialScaffold extends StatelessWidget {
  const EditorialScaffold({
    required this.body,
    super.key,
    this.aurora = false,
    this.bottomBar,
    this.floatingAction,
    this.auroraOpacity = 0.9,
  });

  final Widget body;
  final bool aurora;
  final double auroraOpacity;
  final Widget? bottomBar;
  final Widget? floatingAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.voidBlack,
      extendBody: true,
      floatingActionButton: floatingAction,
      bottomNavigationBar: bottomBar,
      body: aurora
          ? AuroraBackground(opacity: auroraOpacity, child: body)
          : body,
    );
  }
}

/// Large serif title that collapses into a compact bar as you scroll.
class EditorialHeader extends StatelessWidget {
  const EditorialHeader({
    required this.title,
    super.key,
    this.eyebrow,
    this.actions = const [],
    this.expandedHeight = 148,
    this.onBack,
    this.italicWord,
  });

  final String title;
  final String? eyebrow;
  final List<Widget> actions;
  final double expandedHeight;
  final VoidCallback? onBack;

  /// Optional word rendered in italic accent inside [title].
  final String? italicWord;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return SliverPersistentHeader(
      pinned: true,
      delegate: _HeaderDelegate(
        title: title,
        eyebrow: eyebrow,
        actions: actions,
        top: top,
        expanded: expandedHeight + top,
        collapsed: 64 + top,
        onBack: onBack,
        italicWord: italicWord,
      ),
    );
  }
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  _HeaderDelegate({
    required this.title,
    required this.eyebrow,
    required this.actions,
    required this.top,
    required this.expanded,
    required this.collapsed,
    required this.onBack,
    required this.italicWord,
  });

  final String title;
  final String? eyebrow;
  final List<Widget> actions;
  final double top;
  final double expanded;
  final double collapsed;
  final VoidCallback? onBack;
  final String? italicWord;

  @override
  double get maxExtent => expanded;

  @override
  double get minExtent => collapsed;

  @override
  bool shouldRebuild(covariant _HeaderDelegate old) =>
      old.title != title ||
      old.eyebrow != eyebrow ||
      old.actions != actions ||
      old.top != top;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final range = expanded - collapsed;
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final eased = AppMotion.expoOut.transform(t);

    final size = 46 - 22 * eased;
    final bottomPad = 18 - 4 * eased;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.voidBlack.withValues(alpha: eased * 0.86),
        border: Border(
          bottom: BorderSide(
            color: AppColors.hairline.withValues(alpha: eased),
          ),
        ),
      ),
      padding: EdgeInsets.fromLTRB(AppSpace.gutter, top, AppSpace.gutter - 6, 0),
      child: Stack(
        children: [
          Positioned(
            right: 0,
            top: 8,
            child: Row(children: actions),
          ),
          if (onBack != null)
            Positioned(
              left: -8,
              top: 8,
              child: IconButton(
                tooltip: 'Back',
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
          Positioned(
            left: onBack != null ? 40 : 0,
            right: 0,
            bottom: bottomPad,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null)
                  Opacity(
                    opacity: (1 - eased * 1.6).clamp(0.0, 1.0),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: MonoLabel(eyebrow!, color: AppColors.acid),
                    ),
                  ),
                _title(size),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _title(double size) {
    final base = AppType.display(size);
    final word = italicWord;
    if (word == null || !title.contains(word)) {
      return Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: base);
    }
    final i = title.indexOf(word);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: title.substring(0, i)),
          TextSpan(
            text: word,
            style: base.copyWith(
              fontStyle: FontStyle.italic,
              color: AppColors.acid,
            ),
          ),
          TextSpan(text: title.substring(i + word.length)),
        ],
        style: base,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Round glass icon button used for header actions and overlays.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    super.key,
    this.size = 44,
    this.badge,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final int? badge;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Pressable(
        onTap: onPressed,
        semanticLabel: tooltip,
        child: SizedBox(
          width: size + 4,
          height: size + 4,
          child: Stack(
            alignment: Alignment.center,
            children: [
              GlassSurface(
                radius: size,
                blur: 16,
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Icon(
                    icon,
                    size: 20,
                    color: active ? AppColors.acid : AppColors.bone,
                  ),
                ),
              ),
              if (badge != null && badge! > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.acid,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badge',
                      style: AppType.label(
                        size: 9,
                        color: AppColors.voidBlack,
                        weight: FontWeight.w700,
                        tracking: 0,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

