import 'package:flutter/material.dart';
import 'colors.dart';

class AppTypography {
  AppTypography._();

  static const TextStyle heading1 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w500, // Inter Medium
    fontFamily: 'Inter',
    letterSpacing: -0.5,
  );

  static const TextStyle heading2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w500, // Inter Medium
    fontFamily: 'Inter',
    letterSpacing: -0.3,
  );

  static const TextStyle heading3 = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500, // Inter Medium
    fontFamily: 'Inter',
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    fontFamily: 'Inter',
    height: 1.4,
  );

  static const TextStyle bodySecondary = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    fontFamily: 'Inter',
    height: 1.4,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    fontFamily: 'Inter',
  );

  static const TextStyle button = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    fontFamily: 'Inter',
    letterSpacing: 0.2,
  );

  static const TextStyle price = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    fontFamily: 'Inter',
  );
}

class AppTypographyStyles {
  const AppTypographyStyles(this.palette);

  final AppPalette palette;

  TextStyle get heading1 =>
      AppTypography.heading1.copyWith(color: palette.textPrimary);
  TextStyle get heading2 =>
      AppTypography.heading2.copyWith(color: palette.textPrimary);
  TextStyle get heading3 =>
      AppTypography.heading3.copyWith(color: palette.textPrimary);
  TextStyle get body => AppTypography.body.copyWith(color: palette.textPrimary);
  TextStyle get bodySecondary =>
      AppTypography.bodySecondary.copyWith(color: palette.textSecondary);
  TextStyle get caption =>
      AppTypography.caption.copyWith(color: palette.textMuted);
  TextStyle get button =>
      AppTypography.button.copyWith(color: palette.textLight);
  TextStyle get price => AppTypography.price.copyWith(color: palette.primary);
}

extension AppTypographyContext on BuildContext {
  AppTypographyStyles get appTypography => AppTypographyStyles(appPalette);
}
