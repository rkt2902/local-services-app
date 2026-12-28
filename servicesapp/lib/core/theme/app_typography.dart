import 'package:flutter/material.dart';

abstract final class AppTypography {
  const AppTypography._();

  static const TextStyle display = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 26,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
  );

  static const TextStyle title = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 19,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle subtitle = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle body = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontSize: 11,
    fontWeight: FontWeight.w600,
  );

  // Página de entrada pública (`/`, landing): títulos maiores do que os da
  // app, porque é uma página de apresentação, sobretudo na web.
  static const double landingHeroSize = 46;
  static const double landingHeroCompactSize = 31;
  static const double landingSectionSize = 32;
  static const double landingSectionCompactSize = 25;
  static const double landingStatSize = 30;
  static const double landingEyebrowSpacing = 1.4;
}
