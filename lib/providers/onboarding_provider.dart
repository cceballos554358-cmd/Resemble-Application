import 'package:flutter/material.dart';
import '../controllers/onboarding_controller.dart';
import '../models/onboarding_model.dart';

class OnboardingProvider extends ChangeNotifier {
  final OnboardingController _controller;

  List<OnboardingModel> _pages = [];
  int _currentIndex = 0;
  bool _hasCompleted = false;
  bool _isLoading = true;

  OnboardingProvider({OnboardingController? controller})
      : _controller = controller ?? OnboardingController() {
    _init();
  }

  List<OnboardingModel> get pages => _pages;
  int get currentIndex => _currentIndex;
  int get totalPages => _pages.length;
  bool get hasCompleted => _hasCompleted;
  bool get isLoading => _isLoading;

  bool get isFirstPage => _currentIndex == 0;
  bool get isLastPage => _currentIndex == _pages.length - 1;

  Future<void> _init() async {
    _pages = _controller.getPages();
    _hasCompleted = await _controller.hasCompletedOnboarding();
    _isLoading = false;
    notifyListeners();
  }

  void onPageChanged(int index) {
    _currentIndex = index;
    notifyListeners();
  }

  void next() {
    if (_currentIndex < _pages.length - 1) {
      _currentIndex++;
      notifyListeners();
    }
  }

  void previous() {
    if (_currentIndex > 0) {
      _currentIndex--;
      notifyListeners();
    }
  }

  Future<void> complete() async {
    await _controller.completeOnboarding();
    _hasCompleted = true;
    notifyListeners();
  }

  Future<void> skip() async {
    await _controller.completeOnboarding();
    _hasCompleted = true;
    notifyListeners();
  }

  Future<void> replay() async {
    _currentIndex = 0;
    _hasCompleted = false;
    notifyListeners();
  }
}
