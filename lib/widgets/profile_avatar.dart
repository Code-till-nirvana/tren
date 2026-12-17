import 'package:flutter/material.dart';

import '../state/fit_state.dart';
import '../theme/app_colors.dart';

const kDefaultBanner = AssetImage('assets/img/tren_profile_banner.png');

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, this.size = 52});

  static const defaultPhoto = AssetImage('assets/img/tren_default_avatar.png');

  final double size;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: fit, builder: (context, _) => _avatar(context));

  Widget _avatar(BuildContext context) {
    final gc = context.gc;
    final bytes = fit.profilePhoto;
    final radius = BorderRadius.circular((size * 0.24).clamp(6.0, 20.0));
    final img = Image(
      image: bytes != null ? MemoryImage(bytes) : defaultPhoto,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [gc.bgRaised2, gc.bg],
          ),
        ),
        child: Icon(Icons.fitness_center, size: size * 0.46, color: gc.ember),
      ),
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: gc.bgRaised,
        borderRadius: radius,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: bytes == null ? gc.accent.withValues(alpha: 0.65) : gc.border, width: 1.5),
      ),
      child: bytes != null
          ? img
          : ColorFiltered(
              colorFilter: ColorFilter.mode(gc.accent.withValues(alpha: 0.35), BlendMode.color),
              child: img,
            ),
    );
  }
}
