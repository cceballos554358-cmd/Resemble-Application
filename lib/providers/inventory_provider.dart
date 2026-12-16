import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../controllers/inventory_controller.dart';
import '../models/costume_model.dart';
import '../models/reservation_model.dart';
import '../repositories/reservation_repository.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';

class InventoryProvider extends ChangeNotifier {
  final InventoryController _controller;

  List<CostumeModel> _businessCostumes = [];
  List<ReservationModel> _businessReservations = [];
  bool _isLoading = false;
  String? _errorMessage;

  StreamSubscription? _costumesSubscription;
  StreamSubscription? _reservationsSubscription;

  InventoryProvider({InventoryController? controller})
    : _controller = controller ?? InventoryController();

  List<CostumeModel> get businessCostumes => _businessCostumes;
  List<ReservationModel> get businessReservations => _businessReservations;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Filtered reservations for quick tabs
  List<ReservationModel> get pendingReservations => _businessReservations
      .where((r) => r.reservationStatus == ReservationStatus.pending)
      .toList();

  List<ReservationModel> get approvedReservations => _businessReservations
      .where(
        (r) =>
            r.reservationStatus == ReservationStatus.approved ||
            r.reservationStatus == ReservationStatus.readyForPickup,
      )
      .toList();

  List<ReservationModel> get activeRentals => _businessReservations
      .where((r) => r.reservationStatus == ReservationStatus.activeRental)
      .toList();

  List<ReservationModel> get completedRentals => _businessReservations
      .where((r) => r.reservationStatus == ReservationStatus.returned)
      .toList();

  List<ReservationModel> get pendingDateChangeRequests =>
      _businessReservations.where((r) => r.hasPendingDateChange).toList();

  List<ReservationModel> get pendingProofVerifications =>
      _businessReservations.where((r) => r.hasPendingProof).toList();

  List<ReservationModel> get pendingReturnNotices =>
      _businessReservations.where((r) => r.hasReturnNotice).toList();

  void bindBusiness(String businessId) {
    _costumesSubscription?.cancel();
    _reservationsSubscription?.cancel();

    _isLoading = true;
    notifyListeners();

    _costumesSubscription = _controller
        .streamBusinessCostumes(businessId)
        .listen(
          (list) {
            _businessCostumes = list;
            _isLoading = false;
            notifyListeners();
          },
          onError: (err) {
            _errorMessage = err.toString();
            _isLoading = false;
            notifyListeners();
          },
        );

    _reservationsSubscription = _controller
        .streamBusinessReservations(businessId)
        .listen((list) {
          _businessReservations = list;
          notifyListeners();
        });
  }

  Future<String?> uploadImage(Uint8List bytes, {String? filename}) async {
    return await _controller.uploadCostumeImage(bytes, filename: filename);
  }

  Future<bool> addCostume({
    required String businessId,
    required String costumeName,
    required String description,
    required String categoryId,
    required List<String> imageUrls,
    required List<String> availableSizes,
    required double rentalPrice,
    required int totalQuantity,
    String rentalPolicies =
        'Standard 3-day return policy. Deposit refundable upon inspection.',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _controller.createCostume(
        businessId: businessId,
        costumeName: costumeName,
        description: description,
        categoryId: categoryId,
        imageUrls: imageUrls,
        availableSizes: availableSizes,
        rentalPrice: rentalPrice,
        totalQuantity: totalQuantity,
        rentalPolicies: rentalPolicies,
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

  Future<bool> updateCostume(CostumeModel costume) async {
    try {
      await _controller.updateCostume(costume);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> archiveCostume(String costumeId) async {
    try {
      await _controller.archiveCostume(costumeId);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> approveReservation(String reservationId) async {
    await _controller.approveReservation(reservationId);
  }

  Future<void> rejectReservation(String reservationId) async {
    await _controller.rejectReservation(reservationId);
  }

  Future<void> markReadyForPickup(String reservationId) async {
    await _controller.markReadyForPickup(reservationId);
  }

  Future<void> markActiveRental(ReservationModel reservation) async {
    await _controller.markActiveRental(reservation.reservationId);
  }

  Future<void> markReturned(ReservationModel reservation) async {
    await _controller.markReturned(reservation.reservationId);
  }

  Future<void> approveDateChange(String reservationId) async {
    await _controller.approveDateChange(reservationId);
  }

  Future<void> declineDateChange(String reservationId) async {
    await _controller.declineDateChange(reservationId);
  }

  final ReservationRepository _resRepo = ReservationRepository();

  Future<void> markOwnerNotificationsRead({
    required String reservationId,
    required Set<String> notificationIds,
  }) {
    return _resRepo.markOwnerNotificationsRead(
      reservationId: reservationId,
      notificationIds: notificationIds,
    );
  }

  Future<List<AuditLogEntry>> getAuditLog(String reservationId) {
    return _resRepo.getAuditLog(reservationId);
  }

  Future<void> confirmPaymentReceived({
    required String reservationId,
    required double amountCollected,
    required double cashTendered,
    required String actorId,
    required String actorName,
    bool isBalanceCollection = false,
  }) async {
    await _resRepo.confirmPaymentReceived(
      reservationId: reservationId,
      amountCollected: amountCollected,
      cashTendered: cashTendered,
      actorId: actorId,
      actorName: actorName,
      isBalanceCollection: isBalanceCollection,
    );
  }

  Future<void> rejectPaymentProof({
    required String reservationId,
    required String reason,
    required int resubmitHours,
    required String actorId,
    required String actorName,
  }) async {
    await _resRepo.rejectPaymentProof(
      reservationId: reservationId,
      reason: reason,
      resubmitHours: resubmitHours,
      actorId: actorId,
      actorName: actorName,
    );
  }

  Future<void> updateDeliveryStatus({
    required String reservationId,
    required String deliveryStatus,
    required String actorId,
    required String actorName,
  }) async {
    await _resRepo.updateDeliveryStatus(
      reservationId: reservationId,
      deliveryStatus: deliveryStatus,
      actorId: actorId,
      actorName: actorName,
    );
  }

  Future<void> respondToMeetUp({
    required String reservationId,
    required String meetUpStatus,
    String? counterNote,
    required String actorId,
    required String actorName,
  }) async {
    await _resRepo.respondToMeetUp(
      reservationId: reservationId,
      meetUpStatus: meetUpStatus,
      counterNote: counterNote,
      actorId: actorId,
      actorName: actorName,
    );
  }

  Future<void> confirmReturnAndDeposit({
    required String reservationId,
    required String condition,
    required String notes,
    required List<String> photos,
    required double lateFee,
    required String depositDecision,
    required double depositRefundAmount,
    required String depositReason,
    required String refundMethod,
    required String actorId,
    required String actorName,
  }) async {
    await _resRepo.confirmReturnAndDeposit(
      reservationId: reservationId,
      condition: condition,
      notes: notes,
      photos: photos,
      lateFee: lateFee,
      depositDecision: depositDecision,
      depositRefundAmount: depositRefundAmount,
      depositReason: depositReason,
      refundMethod: refundMethod,
      actorId: actorId,
      actorName: actorName,
    );
  }

  Future<void> liftCustomerDepositFlag(String customerId) async {
    await FirestoreService().collection('users').doc(customerId).update({
      'requireOnlineDeposit': false,
    });
  }

  @override
  void dispose() {
    _costumesSubscription?.cancel();
    _reservationsSubscription?.cancel();
    super.dispose();
  }
}
