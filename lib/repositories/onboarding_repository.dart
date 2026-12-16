import '../models/onboarding_model.dart';
import '../services/onboarding_service.dart';

class OnboardingRepository {
  final OnboardingService _service;

  OnboardingRepository({OnboardingService? service})
      : _service = service ?? OnboardingService();

  List<OnboardingModel> getTutorialPages() {
    return OnboardingModel.defaultPages;
  }

  Future<bool> hasCompletedOnboarding() async {
    return await _service.isOnboardingCompleted();
  }

  Future<void> saveOnboardingCompleted() async {
    await _service.setOnboardingCompleted(true);
  }

  Future<void> resetOnboarding() async {
    await _service.resetOnboarding();
  }
}
