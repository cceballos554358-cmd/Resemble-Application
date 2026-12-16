import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter_test/flutter_test.dart';
import 'package:resemble/controllers/auth_controller.dart';
import 'package:resemble/models/user_model.dart';
import 'package:resemble/providers/auth_provider.dart';

void main() {
  test('login attempts do not replace an active account session', () async {
    final controller = _SignedInAuthController();
    final auth = AuthProvider(controller: controller);
    addTearDown(auth.dispose);

    expect(await auth.login('another@example.com', 'password123'), isFalse);
    expect(await auth.loginWithGoogle(), isFalse);
    expect(controller.emailLoginCalls, 0);
    expect(controller.googleLoginCalls, 0);
    expect(auth.errorMessage, contains('already signed in'));
  });
}

class _SignedInAuthController extends Fake implements AuthController {
  int emailLoginCalls = 0;
  int googleLoginCalls = 0;

  @override
  bool get isAuthenticated => true;

  @override
  User? get currentFirebaseUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream.empty();

  @override
  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    emailLoginCalls++;
    return null;
  }

  @override
  Future<UserModel?> loginWithGoogle() async {
    googleLoginCalls++;
    return null;
  }
}
