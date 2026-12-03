import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../../data/feen_catalog.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../common/user_avatar_with_frame.dart';

class ProfileHeader extends StatelessWidget {
  final String displayName;
  final int level;
  final String? imageUrl;
  final String? frameId;
  final VoidCallback onProfileTap;

  const ProfileHeader({
    super.key,
    required this.displayName,
    required this.level,
    this.imageUrl,
    this.frameId,
    required this.onProfileTap,
  });

  ImageProvider? _getAvatarProvider() {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return CachedNetworkImageProvider(imageUrl!);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final activeProvider = _getAvatarProvider();
    final hasFrame = frameId != null && frameId!.isNotEmpty;
    final String trimmedName = displayName.trim();
    final String greeting =
        trimmedName.isEmpty ? 'Halo!' : 'Halo, $trimmedName!';

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isCompact = constraints.maxWidth < 320;
        final double leftPad = isCompact ? 8 : 16;
        final double rightPad =
            isCompact ? (hasFrame ? 4 : 8) : (hasFrame ? 8 : 16);
        final double avatarSize = isCompact
            ? (hasFrame ? 68 : 54)
            : (hasFrame ? 80 : 62);
        final double placeholderSize = isCompact ? 30 : 34;

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: leftPad, right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: AppTextStyles.headerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    _LevelTierPill(level: level),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(right: rightPad),
              child: GestureDetector(
                onTap: onProfileTap,
                child: UserAvatarWithFrame(
                  avatarImage: activeProvider,
                  frameId: frameId,
                  size: avatarSize,
                  placeholderIconSize: placeholderSize,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Pil level yang warnanya mengikuti tier Feen: Rookie, Saver, atau Pro.
class _LevelTierPill extends StatelessWidget {
  final int level;

  const _LevelTierPill({required this.level});

  @override
  Widget build(BuildContext context) {
    final FeenTier tier = tierForLevel(level);
    final _TierPalette palette = _TierPalette.of(tier);

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [palette.light, palette.base],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: palette.border, width: 1),
          boxShadow: [
            BoxShadow(
              color: palette.base.withValues(alpha: 0.35),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_rounded, size: 11, color: palette.text),
            const SizedBox(width: 3),
            Text(
              'LV. $level',
              style: TextStyle(
                color: palette.text,
                fontSize: 10.5,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '  |  Feen ${tier.label}',
              style: TextStyle(
                color: palette.text.withValues(alpha: 0.85),
                fontSize: 10.5,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TierPalette {
  final Color base;
  final Color light;
  final Color border;
  final Color text;

  const _TierPalette({
    required this.base,
    required this.light,
    required this.border,
    required this.text,
  });

  static _TierPalette of(FeenTier tier) {
    switch (tier) {
      case FeenTier.rookie:
        return _TierPalette(
          base: lightGreen,
          light: const Color(0xFFE7F0D3),
          border: primaryGreen.withValues(alpha: 0.45),
          text: primaryGreen,
        );
      case FeenTier.saver:
        return const _TierPalette(
          base: Color(0xFFD3DCE5),
          light: Color(0xFFEEF3F8),
          border: Color(0xFF9BAAB8),
          text: Color(0xFF41505B),
        );
      case FeenTier.pro:
        return const _TierPalette(
          base: Color(0xFFDAB62C),
          light: Color(0xFFF5E48F),
          border: Color(0xFFB8941A),
          text: Color(0xFF4C3D05),
        );
    }
  }
}
