import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class OnboardingService {
  final SharedPreferences? _prefs;

  OnboardingService({SharedPreferences? this._prefs});

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ?? await SharedPreferences.getInstance();
  }

  Future<bool> isOnboardingCompleted() async {
    final prefs = await _getPrefs();
    return prefs.getBool(AppConstants.prefOnboardingCompleted) ?? false;
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    final prefs = await _getPrefs();
    await prefs.setBool(AppConstants.prefOnboardingCompleted, completed);
  }

  Future<void> resetOnboarding() async {
    final prefs = await _getPrefs();
    await prefs.remove(AppConstants.prefOnboardingCompleted);
  }
}
