import 'package:flutter/material.dart';

import 'user_profile_avatar_image.dart';

class LoginCompanyLogo extends StatelessWidget {
  const LoginCompanyLogo(this.image, {super.key});

  final String? image;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: 36,
        height: 36,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: UserProfileAvatarImage(
          imageValue: image,
          fallbackIcon: Icons.storefront_outlined,
          fallbackColor: colors.onSurfaceVariant,
          fallbackIconSize: 20,
          size: 28,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
