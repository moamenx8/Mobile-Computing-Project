import 'package:flutter/material.dart';

import '../utils/validators.dart';

/// Circular profile picture loaded from a URL with [NetworkImage].
///
/// Falls back to the user's initials when the URL is empty, while the image
/// is loading, or when it fails to load (broken link, not an image, offline).
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.photoUrl,
    required this.name,
    this.email = '',
    this.radius = 24,
  });

  final String photoUrl;
  final String name;
  final String email;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initials = initialsFor(name, fallbackEmail: email);
    final size = radius * 2;

    final Widget fallback = _Initials(
      initials: initials,
      size: size,
      background: scheme.primaryContainer,
      foreground: scheme.onPrimaryContainer,
    );

    final url = photoUrl.trim();
    final Widget content = url.isEmpty
        ? fallback
        : ClipOval(
            child: Image(
              image: NetworkImage(url),
              width: size,
              height: size,
              fit: BoxFit.cover,
              // Initials are shown until the first frame has been decoded…
              frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
                  (frame == null && !wasSynchronouslyLoaded) ? fallback : child,
              // …and if it cannot be loaded at all.
              errorBuilder: (context, error, stackTrace) => fallback,
            ),
          );

    return Semantics(
      label: name.isEmpty ? 'Profile picture' : 'Profile picture of $name',
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(width: size, height: size, child: content),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({
    required this.initials,
    required this.size,
    required this.background,
    required this.foreground,
  });

  final String initials;
  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('avatar-initials'),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      padding: EdgeInsets.all(size * 0.18),
      // FittedBox keeps the initials inside the circle even with very large
      // accessibility font sizes.
      child: FittedBox(
        child: Text(
          initials,
          style: TextStyle(
            color: foreground,
            fontWeight: FontWeight.w600,
            fontSize: size * 0.4,
          ),
        ),
      ),
    );
  }
}
