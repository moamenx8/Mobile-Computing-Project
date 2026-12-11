import 'package:flutter/material.dart';

/// Everything about the app's brand in one place.
/// To rename the app, change [AppBrand.name] (and the wordmark parts below).
class AppBrand {
  AppBrand._();

  static const String name = 'MyQampus';
  static const String tagline = 'Your campus, in your pocket';

  // Brand colours (deep teal + amber).
  static const Color teal = Color(0xFF00796B);
  static const Color tealDark = Color(0xFF004D40);
  static const Color amber = Color(0xFFFFC94D);

  /// Teal gradient used by the logo and the home greeting card.
  /// White text on it meets WCAG AA contrast.
  static const LinearGradient gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [teal, tealDark],
  );
}

/// Rounded-square app logo: a graduation cap on the teal gradient with a
/// small amber badge.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${AppBrand.name} logo',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: AppBrand.gradient,
                borderRadius: BorderRadius.circular(size * 0.3),
                boxShadow: [
                  BoxShadow(
                    color: AppBrand.teal.withValues(alpha: 0.35),
                    blurRadius: size * 0.25,
                    offset: Offset(0, size * 0.08),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.school_rounded,
                  color: Colors.white,
                  size: size * 0.56,
                ),
              ),
            ),
            Positioned(
              right: size * 0.12,
              top: size * 0.12,
              child: Container(
                width: size * 0.18,
                height: size * 0.18,
                decoration: const BoxDecoration(
                  color: AppBrand.amber,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The name "MyQampus" with the Q highlighted in amber.
/// [onDark] = true when it sits on the teal gradient.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.style, this.onDark = false});

  final TextStyle? style;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = (style ?? Theme.of(context).textTheme.titleLarge)!.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      color: onDark ? Colors.white : scheme.primary,
    );
    // On light backgrounds use the theme's darker amber so the Q stays readable.
    final qColor = onDark ? AppBrand.amber : scheme.tertiary;
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'My'),
          TextSpan(text: 'Q', style: TextStyle(color: qColor)),
          const TextSpan(text: 'ampus'),
        ],
      ),
      semanticsLabel: AppBrand.name,
    );
  }
}
