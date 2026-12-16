import 'package:firebase_auth/firebase_auth.dart';
import '../models/business_model.dart';
import '../models/user_model.dart';
import '../repositories/business_repository.dart';
import '../repositories/user_repository.dart';
import '../services/firebase_auth_service.dart';
import '../utils/constants.dart';

class AuthController {
  final FirebaseAuthService _authService;
  final UserRepository _userRepository;
  final BusinessRepository _businessRepository;

  AuthController({
    FirebaseAuthService? authService,
    UserRepository? userRepository,
    BusinessRepository? businessRepository,
  }) : _authService = authService ?? FirebaseAuthService(),
       _userRepository = userRepository ?? UserRepository(),
       _businessRepository = businessRepository ?? BusinessRepository();

  User? get currentFirebaseUser => _authService.currentUser;
  bool get isAuthenticated => _authService.currentUser != null;

  Stream<User?> get authStateChanges => _authService.authStateChanges;

  Future<UserModel> registerCustomer({
    required String fullName,
    required String email,
    required String password,
    String contactNumber = '',
  }) async {
    final creds = await _authService.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = UserModel(
      userId: creds.user!.uid,
      fullName: fullName.trim(),
      email: email.trim(),
      contactNumber: contactNumber.trim(),
      role: UserRoles.customer,
      accountStatus: 'active',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await _userRepository.createUser(user);
    await _authService.sendEmailVerification();
    return user;
  }

  Future<UserModel?> loginWithGoogle() async {
    final creds = await _authService.signInWithGoogle();
    final firebaseUser = creds.user!;

    var user = await _userRepository.getUserById(firebaseUser.uid);
    if (user == null) {
      final email = firebaseUser.email ?? '';
      user = UserModel(
        userId: firebaseUser.uid,
        fullName:
            firebaseUser.displayName ??
            (email.isNotEmpty ? email.split('@').first : 'Resemble User'),
        email: email,
        contactNumber: firebaseUser.phoneNumber ?? '',
        profileImage: firebaseUser.photoURL,
        role: UserRoles.customer,
        accountStatus: 'active',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _userRepository.createUser(user);
    }
    return user;
  }

  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    final creds = await _authService.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    var user = await _userRepository.getUserById(creds.user!.uid);
    if (user == null) {
      // Create user doc if not yet existing
      user = UserModel(
        userId: creds.user!.uid,
        fullName: creds.user!.displayName ?? email.split('@').first,
        email: email,
        role: UserRoles.customer,
      );
      await _userRepository.createUser(user);
    }
    return user;
  }

  Future<void> logout() async {
    await _authService.signOut();
  }

  Future<UserModel?> getCurrentUserProfile() async {
    final user = _authService.currentUser;
    if (user == null) return null;
    return await _userRepository.getUserById(user.uid);
  }

  /// Upgrade / switch customer account to business owner or create default business profile
  Future<BusinessModel> registerOrGetBusiness({
    required UserModel user,
    String businessName = 'Resemble Boutique',
    String businessDescription = 'Premium costume rentals and accessories.',
    String businessAddress = 'Metro Manila, Philippines',
    String contactInformation = '',
  }) async {
    // 1. Check if business already exists
    var business = await _businessRepository.getBusinessByOwnerId(user.userId);
    if (business == null) {
      business = BusinessModel(
        businessId: 'biz_${user.userId}',
        ownerId: user.userId,
        businessName: businessName,
        businessDescription: businessDescription,
        businessAddress: businessAddress,
        contactInformation: contactInformation.isNotEmpty
            ? contactInformation
            : user.contactNumber,
      );
      await _businessRepository.createBusiness(business);
    }

    // 2. Ensure user role is updated to businessOwner
    if (user.role != UserRoles.businessOwner) {
      await _userRepository.updateUserFields(user.userId, {
        'role': UserRoles.businessOwner,
      });
    }

    return business;
  }

  Future<void> updateBusinessProfile(BusinessModel business) async {
    await _businessRepository.updateBusiness(business);
  }
}
