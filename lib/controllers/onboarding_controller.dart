import '../models/onboarding_model.dart';
import '../repositories/onboarding_repository.dart';

class OnboardingController {
  final OnboardingRepository _repository;

  OnboardingController({OnboardingRepository? repository})
      : _repository = repository ?? OnboardingRepository();

  List<OnboardingModel> getPages() {
    return _repository.getTutorialPages();
  }

  Future<bool> hasCompletedOnboarding() async {
    return await _repository.hasCompletedOnboarding();
  }

  Future<void> completeOnboarding() async {
    await _repository.saveOnboardingCompleted();
  }

  Future<void> resetOnboarding() async {
    await _repository.resetOnboarding();
  }
}
