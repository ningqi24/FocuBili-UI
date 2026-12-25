import 'package:flutter/material.dart';

import '../../theme/palettes/media.dart';

/// Overlay for an explicitly private Bilibili folder, including empty covers.
class FavoriteFolderPrivacyBadge extends StatelessWidget {
  const FavoriteFolderPrivacyBadge({super.key});

  static const _description = '私密收藏夹';

  @override
  Widget build(BuildContext context) => Semantics(
    label: _description,
    child: Tooltip(
      message: _description,
      excludeFromSemantics: true,
      // Hover shows the description; touch long press still goes to the folder.
      triggerMode: TooltipTriggerMode.manual,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppMediaPalette.badge,
          borderRadius: AppMediaPalette.badgeRadius,
        ),
        child: const Padding(
          padding: EdgeInsets.all(3),
          child: Icon(
            Icons.lock_outline_rounded,
            size: 12,
            color: AppMediaPalette.onMedia,
          ),
        ),
      ),
    ),
  );
}
