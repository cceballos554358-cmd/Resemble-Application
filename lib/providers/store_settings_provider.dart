import 'dart:async';
import 'package:flutter/material.dart';
import '../models/store_settings_model.dart';
import '../repositories/store_settings_repository.dart';

class StoreSettingsProvider extends ChangeNotifier {
  final StoreSettingsRepository _repository;
  StoreSettingsModel _settings = const StoreSettingsModel();
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<StoreSettingsModel>? _sub;
  String _businessId = StoreSettingsRepository.defaultDocId;

  StoreSettingsProvider({StoreSettingsRepository? repository})
    : _repository = repository ?? StoreSettingsRepository() {
    _bind();
  }

  StoreSettingsModel get settings => _settings;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void _bind([String businessId = StoreSettingsRepository.defaultDocId]) {
    _businessId = businessId;
    _sub?.cancel();
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _sub = _repository
        .streamSettings(businessId)
        .listen(
          (data) {
            _settings = data;
            _isLoading = false;
            _errorMessage = null;
            notifyListeners();
          },
          onError: (e) {
            _isLoading = false;
            _errorMessage = e.toString();
            notifyListeners();
          },
        );
  }

  void bindBusiness(String businessId) {
    if (businessId.isEmpty || businessId == _businessId) return;
    _bind(businessId);
  }

  Future<void> refresh() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _settings = await _repository.getSettings(_settings.businessId);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveSettings(StoreSettingsModel updated) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.saveSettings(updated);
      _settings = updated;
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
