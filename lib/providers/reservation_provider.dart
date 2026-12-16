import 'dart:async';
import 'package:flutter/material.dart';
import '../controllers/reservation_controller.dart';
import '../models/costume_model.dart';
import '../models/reservation_model.dart';
import '../models/saved_address_model.dart';
import '../models/user_model.dart';
import '../services/local_notification_service.dart';
import '../utils/constants.dart';

class ReservationProvider extends ChangeNotifier {
  final ReservationController _controller;
  final Future<void> Function(ReservationModel) _scheduleReminders;

  List<ReservationModel> _customerReservations = [];
  bool _isLoading = false;
  bool _isSubmittingReservation = false;
  String? _errorMessage;
  StreamSubscription? _bookingsSubscription;
  final Set<String> _seenResponseKeys = {};

  ReservationProvider({
    ReservationController? controller,
    Future<void> Function(ReservationModel)? scheduleReminders,
  }) : _controller = controller ?? ReservationController(),
       _scheduleReminders =
           scheduleReminders ??
           LocalNotificationService.instance.scheduleBookingReminders;

  List<ReservationModel> get customerReservations => _customerReservations;
  bool get isLoading => _isLoading;
  bool get isSubmittingReservation => _isSubmittingReservation;
  String? get errorMessage => _errorMessage;
  int get unreadResponseCount => _customerReservations.where((reservation) {
    final isResponse =
        reservation.reservationStatus == ReservationStatus.approved ||
        reservation.reservationStatus == ReservationStatus.readyForPickup ||
        reservation.reservationStatus == ReservationStatus.activeRental ||
        reservation.reservationStatus == ReservationStatus.returned ||
        reservation.reservationStatus == ReservationStatus.rejected;
    if (!isResponse) return false;
    return !_seenResponseKeys.contains(
      '${reservation.reservationId}:${reservation.reservationStatus}',
    );
  }).length;

  void bindCustomer(String customerId) {
    _bookingsSubscription?.cancel();
    _isLoading = true;
    notifyListeners();

    _bookingsSubscription = _controller
        .streamCustomerBookings(customerId)
        .listen(
          (list) {
            _customerReservations = list;
            _isLoading = false;
            for (final booking in list) {
              unawaited(_scheduleReminders(booking));
            }
            notifyListeners();
          },
          onError: (err) {
            _errorMessage = err.toString();
            _isLoading = false;
            notifyListeners();
          },
        );
  }

  void markResponsesSeen() {
    for (final reservation in _customerReservations) {
      _seenResponseKeys.add(
        '${reservation.reservationId}:${reservation.reservationStatus}',
      );
    }
    notifyListeners();
  }

  Future<ReservationModel?> makeReservation({
    required UserModel customer,
    required CostumeModel costume,
    required String selectedSize,
    required int quantity,
    required DateTime pickupDate,
    required DateTime returnDate,
    String? reservationId,
    String fulfillmentType = FulfillmentType.storePickup,
    SavedAddressModel? deliveryAddress,
    double deliveryFee = 0.0,
    String paymentMethod = PaymentMethods.cash,
    double? amountDueNow,
    double? balanceDueLater,
    double? depositAmountLocked,
    String depositFormulaText = '',
    DateTime? holdExpiresAt,
    String? paymentProofUrl,
    String? paymentReferenceNumber,
  }) async {
    if (_isSubmittingReservation) {
      _errorMessage = 'A reservation request is already being submitted.';
      return null;
    }

    _isSubmittingReservation = true;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _controller.submitReservation(
        customer: customer,
        costume: costume,
        selectedSize: selectedSize,
        quantity: quantity,
        pickupDate: pickupDate,
        returnDate: returnDate,
        reservationId: reservationId,
        fulfillmentType: fulfillmentType,
        deliveryAddress: deliveryAddress,
        deliveryFee: deliveryFee,
        paymentMethod: paymentMethod,
        amountDueNow: amountDueNow,
        balanceDueLater: balanceDueLater,
        depositAmountLocked: depositAmountLocked,
        depositFormulaText: depositFormulaText,
        holdExpiresAt: holdExpiresAt,
        paymentProofUrl: paymentProofUrl,
        paymentReferenceNumber: paymentReferenceNumber,
      );
      await _scheduleReminders(created);
      return created;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      return null;
    } finally {
      _isSubmittingReservation = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> uploadManualPaymentProof({
    required String reservationId,
    required String proofUrl,
    required String referenceNumber,
    required String paymentMethod,
    required DateTime holdExpiresAt,
  }) async {
    _errorMessage = null;
    try {
      await _controller.uploadManualPaymentProof(
        reservationId: reservationId,
        proofUrl: proofUrl,
        referenceNumber: referenceNumber,
        paymentMethod: paymentMethod,
        holdExpiresAt: holdExpiresAt,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> selectPaymentMethod({
    required String reservationId,
    required String paymentMethod,
  }) async {
    _errorMessage = null;
    try {
      await _controller.selectPaymentMethod(
        reservationId: reservationId,
        paymentMethod: paymentMethod,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> submitReturnNotice({
    required String reservationId,
    required String returnOption,
    required DateTime preferredDateTime,
    String? meetUpLocation,
    double? meetUpLat,
    double? meetUpLng,
  }) async {
    _errorMessage = null;
    try {
      await _controller.submitReturnNotice(
        reservationId: reservationId,
        returnOption: returnOption,
        preferredDateTime: preferredDateTime,
        meetUpLocation: meetUpLocation,
        meetUpLat: meetUpLat,
        meetUpLng: meetUpLng,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelBooking(String reservationId) async {
    try {
      await _controller.cancelReservation(reservationId);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> requestDateChange({
    required ReservationModel booking,
    required double dailyPrice,
    required int totalQuantity,
    required DateTime newPickupDate,
    required DateTime newReturnDate,
  }) async {
    _errorMessage = null;
    try {
      await _controller.requestDateChange(
        booking: booking,
        dailyPrice: dailyPrice,
        totalQuantity: totalQuantity,
        newPickupDate: newPickupDate,
        newReturnDate: newReturnDate,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _bookingsSubscription?.cancel();
    super.dispose();
  }
}
