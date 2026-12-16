import 'package:flutter_test/flutter_test.dart';
import 'package:resemble/controllers/inventory_controller.dart';
import 'package:resemble/controllers/reservation_controller.dart';
import 'package:resemble/repositories/costume_repository.dart';
import 'package:resemble/repositories/reservation_repository.dart';
import 'package:resemble/services/cloudinary_service.dart';
import 'package:resemble/services/reservation_service.dart';
import 'package:resemble/utils/constants.dart';

void main() {
  test('reservation controller persists a selected payment method', () async {
    final repository = _RecordingReservationRepository();
    final controller = ReservationController(
      repository: repository,
      service: _UnusedReservationService(),
    );

    await controller.selectPaymentMethod(
      reservationId: 'reservation-1',
      paymentMethod: PaymentMethods.cash,
    );

    expect(repository.selectedPaymentMethod, (
      'reservation-1',
      PaymentMethods.cash,
    ));
  });

  test(
    'reservation controllers use the supported status transitions',
    () async {
      final repository = _RecordingReservationRepository();
      final inventoryController = InventoryController(
        costumeRepository: _UnusedCostumeRepository(),
        reservationRepository: repository,
        cloudinaryService: _UnusedCloudinaryService(),
      );

      await inventoryController.approveReservation('reservation-1');
      await inventoryController.rejectReservation('reservation-2');
      await inventoryController.markReadyForPickup('reservation-3');
      await inventoryController.markActiveRental('reservation-4');
      await inventoryController.markReturned('reservation-5');
      await ReservationController(
        repository: repository,
        service: _UnusedReservationService(),
      ).cancelReservation('reservation-6');

      expect(repository.statusTransitions, [
        (
          'reservation-1',
          ReservationStatus.pending,
          ReservationStatus.approved,
        ),
        (
          'reservation-2',
          ReservationStatus.pending,
          ReservationStatus.rejected,
        ),
        (
          'reservation-3',
          ReservationStatus.approved,
          ReservationStatus.readyForPickup,
        ),
        (
          'reservation-6',
          ReservationStatus.pending,
          ReservationStatus.cancelled,
        ),
      ]);
      expect(repository.inventoryTransitions, [
        (
          'reservation-4',
          ReservationStatus.readyForPickup,
          ReservationStatus.activeRental,
          'pickupAt',
          false,
        ),
        (
          'reservation-5',
          ReservationStatus.activeRental,
          ReservationStatus.returned,
          'returnedAt',
          true,
        ),
      ]);
    },
  );
}

class _RecordingReservationRepository extends Fake
    implements ReservationRepository {
  final List<(String, String, String)> statusTransitions = [];
  final List<(String, String, String, String, bool)> inventoryTransitions = [];
  (String, String)? selectedPaymentMethod;

  @override
  Future<void> selectPaymentMethod({
    required String reservationId,
    required String paymentMethod,
  }) async {
    selectedPaymentMethod = (reservationId, paymentMethod);
  }

  @override
  Future<void> transitionReservationStatus(
    String reservationId,
    String expectedStatus,
    String status, {
    Map<String, dynamic>? additionalFields,
  }) async {
    statusTransitions.add((reservationId, expectedStatus, status));
  }

  @override
  Future<void> transitionRentalInventory({
    required String reservationId,
    required String expectedStatus,
    required String status,
    required String timestampField,
    required bool restoreStock,
  }) async {
    inventoryTransitions.add((
      reservationId,
      expectedStatus,
      status,
      timestampField,
      restoreStock,
    ));
  }
}

class _UnusedCostumeRepository extends Fake implements CostumeRepository {}

class _UnusedCloudinaryService extends Fake implements CloudinaryService {}

class _UnusedReservationService extends Fake implements ReservationService {}
