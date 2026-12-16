import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/onboarding_provider.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';

class OnboardingView extends StatefulWidget {
  final VoidCallback? onFinished;

  const OnboardingView({super.key, this.onFinished});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finish() {
    if (widget.onFinished != null) {
      widget.onFinished!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final onboardingProvider = Provider.of<OnboardingProvider>(context);
    final pages = onboardingProvider.pages;
    final currentIndex = onboardingProvider.currentIndex;
    final isFirst = onboardingProvider.isFirstPage;
    final isLast = onboardingProvider.isLastPage;

    if (pages.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: context.appPalette.background,
      appBar: AppBar(
        backgroundColor: context.appPalette.background,
        elevation: 0,
        leading: isFirst
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () {
                  _pageController.previousPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
              ),
        actions: [
          TextButton(
            onPressed: () async {
              await onboardingProvider.skip();
              _finish();
            },
            child: Text(
              'Skip',
              style: context.appTypography.button.copyWith(
                color: context.appPalette.textSecondary,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Page view carousel
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: pages.length,
                onPageChanged: (index) {
                  onboardingProvider.onPageChanged(index);
                },
                itemBuilder: (context, index) {
                  final page = pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.xxl,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Illustration card
                        Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            color: page.accentColor.withOpacity(0.08),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: page.accentColor.withOpacity(0.2),
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: Container(
                              width: 140,
                              height: 140,
                              decoration: BoxDecoration(
                                color: page.accentColor.withOpacity(0.15),
                                shape: BoxShape.circle,
                              ),
                              child: page.pageIndex == 0
                                  ? Padding(
                                      padding: const EdgeInsets.all(28),
                                      child: Image.asset(
                                        'assets/images/resemble_r_purple.png',
                                        fit: BoxFit.contain,
                                      ),
                                    )
                                  : Icon(
                                      page.icon,
                                      size: 70,
                                      color: page.accentColor,
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppDimensions.xxxl),

                        // Subtitle badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.md,
                            vertical: AppDimensions.xs + 2,
                          ),
                          decoration: BoxDecoration(
                            color: page.accentColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusRound,
                            ),
                          ),
                          child: Text(
                            page.subtitle.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: page.accentColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppDimensions.md),

                        // Title
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: context.appTypography.heading1.copyWith(
                            fontSize: 26,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.md),

                        // Description
                        Text(
                          page.description,
                          textAlign: TextAlign.center,
                          style: context.appTypography.bodySecondary.copyWith(
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom controls: Page Indicator & Action button
            Padding(
              padding: const EdgeInsets.all(AppDimensions.xxl),
              child: Column(
                children: [
                  // Progress indicator (e.g., "1 of 5" + dot indicators)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Text counter
                      Text(
                        '${currentIndex + 1} of ${pages.length}',
                        style: context.appTypography.caption.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.appPalette.textSecondary,
                        ),
                      ),

                      // Animated Dots
                      Row(
                        children: List.generate(
                          pages.length,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == currentIndex ? 22 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: i == currentIndex
                                  ? context.appPalette.primary
                                  : context.appPalette.border,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusRound,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.xl),

                  // Next or Get Started Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.appPalette.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusLg,
                          ),
                        ),
                      ),
                      onPressed: () async {
                        if (isLast) {
                          await onboardingProvider.complete();
                          _finish();
                        } else {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        }
                      },
                      child: Text(
                        isLast ? 'Get Started' : 'Next',
                        style: context.appTypography.button.copyWith(
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
