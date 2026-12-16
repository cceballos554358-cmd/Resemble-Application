import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:resemble/controllers/auth_controller.dart';
import 'package:resemble/controllers/onboarding_controller.dart';
import 'package:resemble/controllers/user_controller.dart';
import 'package:resemble/models/business_model.dart';
import 'package:resemble/models/onboarding_model.dart';
import 'package:resemble/models/user_model.dart';
import 'package:resemble/providers/auth_provider.dart';
import 'package:resemble/providers/onboarding_provider.dart';
import 'package:resemble/providers/theme_provider.dart';
import 'package:resemble/views/customer/profile_view.dart';

void main() {
  testWidgets('business owner can update business information', (tester) async {
    final controller = _OwnerAuthController();
    final auth = AuthProvider(controller: controller);
    final onboarding = OnboardingProvider(
      controller: _NoopOnboardingController(),
    );
    addTearDown(auth.dispose);
    addTearDown(onboarding.dispose);

    await auth.login('owner@example.com', 'password123');
    await tester.pumpWidget(_settingsApp(auth, onboarding));

    await tester.tap(find.widgetWithText(ListTile, 'Business Information'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Updated Boutique',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await tester.pumpAndSettle();

    expect(controller.updatedBusiness?.businessName, 'Updated Boutique');
    expect(find.text('Business information updated.'), findsOneWidget);
  });

  testWidgets('business owner can update account profile details', (
    tester,
  ) async {
    final controller = _OwnerAuthController();
    final userController = _RecordingUserController();
    final auth = AuthProvider(
      controller: controller,
      userController: userController,
    );
    final onboarding = OnboardingProvider(
      controller: _NoopOnboardingController(),
    );
    addTearDown(auth.dispose);
    addTearDown(onboarding.dispose);

    await auth.login('owner@example.com', 'password123');
    await tester.pumpWidget(_settingsApp(auth, onboarding));

    await tester.tap(find.widgetWithText(ListTile, 'Account Settings'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Updated Owner');
    await tester.enterText(find.byType(TextFormField).last, '555-0101');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await tester.pumpAndSettle();

    expect(userController.updatedProfile?.fullName, 'Updated Owner');
    expect(userController.updatedProfile?.contactNumber, '555-0101');
    expect(auth.currentUser?.fullName, 'Updated Owner');
  });

  testWidgets('backing out of sign-out confirmation keeps the session', (
    tester,
  ) async {
    final controller = _OwnerAuthController();
    final auth = AuthProvider(controller: controller);
    final onboarding = OnboardingProvider(
      controller: _NoopOnboardingController(),
    );
    addTearDown(auth.dispose);
    addTearDown(onboarding.dispose);

    await auth.login('owner@example.com', 'password123');
    await tester.pumpWidget(_settingsApp(auth, onboarding));

    final signOutButton = find.widgetWithText(OutlinedButton, 'Sign Out');
    await tester.ensureVisible(signOutButton);
    await tester.tap(signOutButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(controller.logoutCalls, 0);
    expect(auth.isAuthenticated, isTrue);
  });
}

Widget _settingsApp(AuthProvider auth, OnboardingProvider onboarding) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<OnboardingProvider>.value(value: onboarding),
      ChangeNotifierProvider<ThemePreference>(create: (_) => ThemePreference()),
    ],
    child: const MaterialApp(home: ProfileView()),
  );
}

class _OwnerAuthController extends Fake implements AuthController {
  final UserModel _user = UserModel(
    userId: 'owner-1',
    fullName: 'Owner',
    email: 'owner@example.com',
    role: 'businessOwner',
  );
  final BusinessModel _business = BusinessModel(
    businessId: 'business-1',
    ownerId: 'owner-1',
    businessName: 'Original Boutique',
  );
  BusinessModel? updatedBusiness;
  int logoutCalls = 0;

  @override
  bool get isAuthenticated => false;

  @override
  User? get currentFirebaseUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream.empty();

  @override
  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    return _user;
  }

  @override
  Future<BusinessModel> registerOrGetBusiness({
    required UserModel user,
    String businessName = 'Resemble Boutique',
    String businessDescription = 'Premium costume rentals and accessories.',
    String businessAddress = 'Metro Manila, Philippines',
    String contactInformation = '',
  }) async {
    return _business;
  }

  @override
  Future<void> updateBusinessProfile(BusinessModel business) async {
    updatedBusiness = business;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
  }
}

class _RecordingUserController extends Fake implements UserController {
  UserModel? updatedProfile;

  @override
  Future<void> updateProfile({
    required UserModel user,
    required String fullName,
    required String contactNumber,
    String? profileImage,
  }) async {
    updatedProfile = user.copyWith(
      fullName: fullName.trim(),
      contactNumber: contactNumber.trim(),
    );
  }
}

class _NoopOnboardingController extends Fake implements OnboardingController {
  @override
  List<OnboardingModel> getPages() => [];

  @override
  Future<bool> hasCompletedOnboarding() async => true;

  @override
  Future<void> completeOnboarding() async {}

  @override
  Future<void> resetOnboarding() async {}
}
