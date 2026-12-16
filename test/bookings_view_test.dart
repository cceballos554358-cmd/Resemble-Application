import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:resemble/controllers/auth_controller.dart';
import 'package:resemble/controllers/reservation_controller.dart';
import 'package:resemble/providers/auth_provider.dart';
import 'package:resemble/providers/reservation_provider.dart';
import 'package:resemble/views/authentication/login_view.dart';
import 'package:resemble/views/customer/bookings_view.dart';

void main() {
  testWidgets('guest bookings prompt opens login', (tester) async {
    final auth = AuthProvider(controller: _GuestAuthController());
    final reservations = ReservationProvider(
      controller: _UnusedReservationController(),
    );
    addTearDown(auth.dispose);
    addTearDown(reservations.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<ReservationProvider>.value(
            value: reservations,
          ),
        ],
        child: const MaterialApp(home: BookingsView()),
      ),
    );

    expect(
      find.textContaining('Reservations require an account'),
      findsOneWidget,
    );
    await tester.tap(find.text('Log In to View Bookings'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginView), findsOneWidget);
  });
}

class _GuestAuthController extends Fake implements AuthController {
  @override
  bool get isAuthenticated => false;

  @override
  User? get currentFirebaseUser => null;

  @override
  Stream<User?> get authStateChanges => const Stream.empty();
}

class _UnusedReservationController extends Fake
    implements ReservationController {}
