import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resemble/theme/app_theme.dart';
import 'package:resemble/theme/colors.dart';
import 'package:resemble/views/shared/widgets/category_chip.dart';

void main() {
  test('primary buttons use the warm accent and deepen when pressed', () {
    final style = AppTheme.lightTheme.elevatedButtonTheme.style!;

    expect(style.backgroundColor!.resolve(<WidgetState>{}), AppColors.accent);
    expect(
      style.backgroundColor!.resolve({WidgetState.pressed}),
      AppColors.accentPressed,
    );
  });

  test('light palette remains unchanged', () {
    expect(AppTheme.lightTheme.scaffoldBackgroundColor, Colors.white);
    expect(AppPalette.light.primary, const Color(0xFF754260));
    expect(AppPalette.light.textPrimary, const Color(0xFF302638));
  });

  test('dark theme uses the plum and mauve schema', () {
    final theme = AppTheme.darkTheme;

    expect(theme.scaffoldBackgroundColor, const Color(0xFF18131F));
    expect(theme.colorScheme.surface, const Color(0xFF211929));
    expect(theme.colorScheme.primary, const Color(0xFFDEAFE8));
    expect(theme.cardTheme.color, const Color(0xFF241D2D));
    expect(theme.inputDecorationTheme.fillColor, const Color(0xFF2B2234));
    expect(theme.textTheme.bodyMedium?.color, const Color(0xFFF4EEF6));
    expect(AppPalette.dark.textSecondary, const Color(0xFFBEB0C7));
    expect(AppPalette.dark.brandGradient.colors, const [
      Color(0xFF62468C),
      Color(0xFF874567),
    ]);
    expect(AppPalette.dark.logoGradient.colors, const [
      Color(0xFFD3BCFC),
      Color(0xFFDDA8DA),
      Color(0xFFF0ACCA),
    ]);
    expect(AppPalette.dark.statusActiveRental, const Color(0xFF82D6AE));
    expect(AppPalette.dark.statusPending, const Color(0xFFFFC078));
    expect(AppPalette.dark.statusRejected, const Color(0xFFFF8B91));
    expect(theme.elevatedButtonTheme.style?.backgroundBuilder, isNotNull);
  });

  testWidgets('system dark mode uses the updated dark palette', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    late AppPalette palette;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        home: Builder(
          builder: (context) {
            palette = context.appPalette;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(palette.background, const Color(0xFF18131F));
    expect(palette.card, const Color(0xFF241D2D));
  });

  testWidgets('dark selected categories keep a readable label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: Center(
            child: CategoryChip(label: 'All', isSelected: true, onTap: _noop),
          ),
        ),
      ),
    );

    final container = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    final label = tester.widget<Text>(find.text('All'));

    expect(
      (container.decoration! as BoxDecoration).color,
      AppPalette.dark.accentPressed,
    );
    expect(label.style?.color, Colors.white);
  });

  testWidgets('context palette follows the active theme', (tester) async {
    late AppPalette palette;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Builder(
          builder: (context) {
            palette = context.appPalette;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(palette.background, AppPalette.dark.background);
    expect(palette.card, AppPalette.dark.card);
    expect(palette.textPrimary, AppPalette.dark.textPrimary);
  });
}

void _noop() {}
