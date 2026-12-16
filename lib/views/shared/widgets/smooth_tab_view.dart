import 'package:flutter/material.dart';
import 'motion_widgets.dart';

class SmoothTabView extends StatefulWidget {
  const SmoothTabView({
    required this.index,
    required this.onPageChanged,
    required this.children,
    super.key,
  });

  final int index;
  final ValueChanged<int> onPageChanged;
  final List<Widget> children;

  @override
  State<SmoothTabView> createState() => _SmoothTabViewState();
}

class _SmoothTabViewState extends State<SmoothTabView> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.index);
  }

  @override
  void didUpdateWidget(covariant SmoothTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      if (AppMotion.reduceMotion(context)) {
        _pageController.jumpToPage(widget.index);
      } else {
        _pageController.animateToPage(
          widget.index,
          duration: const Duration(milliseconds: 240),
          curve: AppMotion.ease,
        );
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageView(
      controller: _pageController,
      physics: const NeverScrollableScrollPhysics(),
      onPageChanged: (index) {
        if (index == widget.index) {
          widget.onPageChanged(index);
        }
      },
      children: [
        for (final child in widget.children) _KeepAlivePage(child: child),
      ],
    );
  }
}

class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.child});

  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin<_KeepAlivePage> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
