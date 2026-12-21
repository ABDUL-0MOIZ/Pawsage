import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../constants/accents.dart';

/// Pet ki photo. Photo na ho (ya load fail ho) to paw icon dikhta hai.
class PetAvatar extends StatelessWidget {
  const PetAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.size = 52,
    this.accent = Accent.green,
  });

  final String name;
  final String? photoUrl;
  final double size;
  final Accent accent;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: accent.background,
      alignment: Alignment.center,
      child: Icon(Icons.pets, color: accent.foreground, size: size * 0.45),
    );

    return Semantics(
      image: true,
      label: 'Photo of $name',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: SizedBox(
          width: size,
          height: size,
          child: photoUrl == null
              ? fallback
              : CachedNetworkImage(
                  imageUrl: photoUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => fallback,
                  errorWidget: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }
}
