import 'dart:async';
import 'package:flutter/material.dart';
import '../controllers/auth_controller.dart';
import '../controllers/user_controller.dart';
import '../models/business_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

class AuthProvider extends ChangeNotifier {
  final AuthController _controller;
  final UserController? _userController;

  UserModel? _currentUser;
  BusinessModel? _currentBusiness;
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription? _authSubscription;

  AuthProvider({AuthController? controller, UserController? userController})
    : _controller = controller ?? AuthController(),
      _userController = userController {
    _init();
  }

  UserModel? get currentUser => _currentUser;
  BusinessModel? get currentBusiness => _currentBusiness;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get isAuthenticated => _currentUser != null;
  bool get isGuest => _currentUser == null;
  bool get isBusinessOwner => _currentUser?.role == UserRoles.businessOwner;
  bool get hasActiveSession => _controller.isAuthenticated || isAuthenticated;
  String? get currentAccountId =>
      _currentUser?.userId ?? _controller.currentFirebaseUser?.uid;

  bool _rejectIfAlreadySignedIn() {
    if (!hasActiveSession) return false;

    _errorMessage =
        'An account is already signed in. Log out before signing in to another account.';
    notifyListeners();
    return true;
  }

  void _init() {
    _authSubscription = _controller.authStateChanges.listen((
      firebaseUser,
    ) async {
      if (firebaseUser != null) {
        await refreshUser();
      } else {
        _currentUser = null;
        _currentBusiness = null;
        notifyListeners();
      }
    });
  }

  Future<void> refreshUser() async {
    try {
      _currentUser = await _controller.getCurrentUserProfile();
      if (_currentUser != null && _currentUser!.isBusinessOwner) {
        _currentBusiness = await _controller.registerOrGetBusiness(
          user: _currentUser!,
        );
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error refreshing user profile: $e');
    }
  }

  Future<bool> login(String email, String password) async {
    if (_rejectIfAlreadySignedIn()) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _controller.login(email: email, password: password);
      if (_currentUser != null && _currentUser!.isBusinessOwner) {
        _currentBusiness = await _controller.registerOrGetBusiness(
          user: _currentUser!,
        );
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    if (_rejectIfAlreadySignedIn()) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _controller.loginWithGoogle();
      if (_currentUser != null && _currentUser!.isBusinessOwner) {
        _currentBusiness = await _controller.registerOrGetBusiness(
          user: _currentUser!,
        );
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    String contactNumber = '',
  }) async {
    if (_rejectIfAlreadySignedIn()) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _controller.registerCustomer(
        fullName: fullName,
        email: email,
        password: password,
        contactNumber: contactNumber,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> enableBusinessAccess({
    required String businessName,
    String businessDescription = '',
    String businessAddress = '',
    String contactInformation = '',
  }) async {
    if (_currentUser == null) return false;

    _isLoading = true;
    notifyListeners();

    try {
      _currentBusiness = await _controller.registerOrGetBusiness(
        user: _currentUser!,
        businessName: businessName,
        businessDescription: businessDescription,
        businessAddress: businessAddress,
        contactInformation: contactInformation,
      );
      _currentUser = _currentUser!.copyWith(role: UserRoles.businessOwner);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String contactNumber,
    String? profileImage,
  }) async {
    final user = _currentUser;
    if (user == null) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await (_userController ?? UserController()).updateProfile(
        user: user,
        fullName: fullName,
        contactNumber: contactNumber,
        profileImage: profileImage,
      );
      _currentUser = user.copyWith(
        fullName: fullName.trim(),
        contactNumber: contactNumber.trim(),
        profileImage: profileImage ?? user.profileImage,
        updatedAt: DateTime.now(),
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateBusinessProfile({
    required String businessName,
    required String businessDescription,
    required String businessAddress,
    required String contactInformation,
  }) async {
    final user = _currentUser;
    final business = _currentBusiness;
    if (user == null ||
        !user.isBusinessOwner ||
        business == null ||
        business.ownerId != user.userId) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = business.copyWith(
        businessName: businessName.trim(),
        businessDescription: businessDescription.trim(),
        businessAddress: businessAddress.trim(),
        contactInformation: contactInformation.trim(),
        updatedAt: DateTime.now(),
      );
      await _controller.updateBusinessProfile(updated);
      _currentBusiness = updated;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _controller.logout();
    _currentUser = null;
    _currentBusiness = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
