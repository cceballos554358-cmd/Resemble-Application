import 'package:flutter/material.dart';

class AppColors {
  // Primary brand colors (Figma plum-rose palette)
  static const Color primary = Color(0xFF754260);
  static const Color primaryDark = Color(0xFF534464);
  static const Color primaryLight = Color(0xFF945572);
  static const Color primarySubtle = Color(0xFFF2EDF5);
  static const Color lavenderSurface = Color(0xFFECE3F1);
  static const Color preservedSurface = Color(0xFFF1E9F4);
  static const Color inputFill = Color(0xFFF6F1F7);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF594566), Color(0xFF804762)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient logoGradient = LinearGradient(
    colors: [Color(0xFF534464), Color(0xFF73465F), Color(0xFF945572)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // Accent
  static const Color accent = Color(0xFF754260);
  static const Color secondary = accent;
  static const Color accentPressed = Color(0xFF594566);

  // Background & Surface
  static const Color background = Colors.white;
  static const Color surface = Colors.white;
  static const Color card = Colors.white;

  // Text
  static const Color textPrimary = Color(0xFF302638);
  static const Color textSecondary = Color(0xFF62536D);
  static const Color textMuted = Color(0xFF685972);
  static const Color textLight = Colors.white;
  static const Color successText = Color(0xFF30664F);

  // Borders & Dividers
  static const Color border = Color(0xFFE3D8E8);
  static const Color borderSubtle = Color(0xFFF2EDF5);

  // Status colors
  static const Color statusPending = Color(0xFFF59E0B);
  static const Color statusApproved = Color(0xFF3B82F6);
  static const Color statusReadyForPickup = Color(0xFF754260);
  static const Color statusActiveRental = Color(0xFF30664F);
  static const Color statusReturned = Color(0xFF62536D);
  static const Color statusRejected = Color(0xFFEF4444);
  static const Color statusCancelled = Color(0xFF9CA3AF);

  // Payment statuses
  static const Color paymentPaid = Color(0xFF30664F);
  static const Color paymentPending = Color(0xFFF59E0B);
  static const Color paymentFailed = Color(0xFFEF4444);
  static const Color paymentRefunded = Color(0xFF754260);

  // UI elements
  static const Color shadow = Color(0x0D000000);
  static const Color shimmerBase = Color(0xFFE3D8E8);
  static const Color shimmerHighlight = Color(0xFFF6F1F7);
}

class AppPalette {
  const AppPalette({
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
    required this.primarySubtle,
    required this.lavenderSurface,
    required this.preservedSurface,
    required this.inputFill,
    required this.brandGradient,
    required this.logoGradient,
    required this.accent,
    required this.accentPressed,
    required this.background,
    required this.surface,
    required this.card,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textLight,
    required this.successText,
    required this.border,
    required this.borderSubtle,
    required this.statusPending,
    required this.statusApproved,
    required this.statusReadyForPickup,
    required this.statusActiveRental,
    required this.statusReturned,
    required this.statusRejected,
    required this.statusCancelled,
    required this.paymentPaid,
    required this.paymentPending,
    required this.paymentFailed,
    required this.paymentRefunded,
    required this.shadow,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  final Color primary;
  final Color primaryDark;
  final Color primaryLight;
  final Color primarySubtle;
  final Color lavenderSurface;
  final Color preservedSurface;
  final Color inputFill;
  final LinearGradient brandGradient;
  final LinearGradient logoGradient;
  final Color accent;
  final Color accentPressed;
  Color get secondary => accent;
  final Color background;
  final Color surface;
  final Color card;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textLight;
  final Color successText;
  final Color border;
  final Color borderSubtle;
  final Color statusPending;
  final Color statusApproved;
  final Color statusReadyForPickup;
  final Color statusActiveRental;
  final Color statusReturned;
  final Color statusRejected;
  final Color statusCancelled;
  final Color paymentPaid;
  final Color paymentPending;
  final Color paymentFailed;
  final Color paymentRefunded;
  final Color shadow;
  final Color shimmerBase;
  final Color shimmerHighlight;

  static const light = AppPalette(
    primary: AppColors.primary,
    primaryDark: AppColors.primaryDark,
    primaryLight: AppColors.primaryLight,
    primarySubtle: AppColors.primarySubtle,
    lavenderSurface: AppColors.lavenderSurface,
    preservedSurface: AppColors.preservedSurface,
    inputFill: AppColors.inputFill,
    brandGradient: AppColors.brandGradient,
    logoGradient: AppColors.logoGradient,
    accent: AppColors.accent,
    accentPressed: AppColors.accentPressed,
    background: AppColors.background,
    surface: AppColors.surface,
    card: AppColors.card,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    textLight: AppColors.textLight,
    successText: AppColors.successText,
    border: AppColors.border,
    borderSubtle: AppColors.borderSubtle,
    statusPending: AppColors.statusPending,
    statusApproved: AppColors.statusApproved,
    statusReadyForPickup: AppColors.statusReadyForPickup,
    statusActiveRental: AppColors.statusActiveRental,
    statusReturned: AppColors.statusReturned,
    statusRejected: AppColors.statusRejected,
    statusCancelled: AppColors.statusCancelled,
    paymentPaid: AppColors.paymentPaid,
    paymentPending: AppColors.paymentPending,
    paymentFailed: AppColors.paymentFailed,
    paymentRefunded: AppColors.paymentRefunded,
    shadow: AppColors.shadow,
    shimmerBase: AppColors.shimmerBase,
    shimmerHighlight: AppColors.shimmerHighlight,
  );

  static const dark = AppPalette(
    primary: Color(0xFFDEAFE8),
    primaryDark: Color(0xFF874567),
    primaryLight: Color(0xFFDDA8DA),
    primarySubtle: Color(0xFF33283B),
    lavenderSurface: Color(0xFF241D2D),
    preservedSurface: Color(0xFF211929),
    inputFill: Color(0xFF2B2234),
    brandGradient: LinearGradient(
      colors: [Color(0xFF62468C), Color(0xFF874567)],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    ),
    logoGradient: LinearGradient(
      colors: [Color(0xFFD3BCFC), Color(0xFFDDA8DA), Color(0xFFF0ACCA)],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    ),
    accent: Color(0xFFDEAFE8),
    accentPressed: Color(0xFF62468C),
    background: Color(0xFF18131F),
    surface: Color(0xFF211929),
    card: Color(0xFF241D2D),
    textPrimary: Color(0xFFF4EEF6),
    textSecondary: Color(0xFFBEB0C7),
    textMuted: Color(0xFFBEB0C7),
    textLight: Colors.white,
    successText: Color(0xFF82D6AE),
    border: Color(0xFF493D53),
    borderSubtle: Color(0xFF382F41),
    statusPending: Color(0xFFFFC078),
    statusApproved: Color(0xFF8EBBFF),
    statusReadyForPickup: Color(0xFFC28BAA),
    statusActiveRental: Color(0xFF82D6AE),
    statusReturned: Color(0xFFC0B7C8),
    statusRejected: Color(0xFFFF8B91),
    statusCancelled: Color(0xFFAAA2B2),
    paymentPaid: Color(0xFF82D6AE),
    paymentPending: Color(0xFFFFC078),
    paymentFailed: Color(0xFFFF8B91),
    paymentRefunded: Color(0xFFC28BAA),
    shadow: Color(0x40000000),
    shimmerBase: Color(0xFF302038),
    shimmerHighlight: Color(0xFF484050),
  );
}

extension AppPaletteContext on BuildContext {
  AppPalette get appPalette => Theme.of(this).brightness == Brightness.dark
      ? AppPalette.dark
      : AppPalette.light;
}
