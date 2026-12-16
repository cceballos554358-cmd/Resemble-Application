import 'dart:typed_data';
import 'package:uuid/uuid.dart';
import '../models/costume_model.dart';
import '../models/reservation_model.dart';
import '../repositories/costume_repository.dart';
import '../repositories/reservation_repository.dart';
import '../services/cloudinary_service.dart';
import '../utils/constants.dart';

class InventoryController {
  final CostumeRepository _costumeRepository;
  final ReservationRepository _reservationRepository;
  final CloudinaryService _cloudinaryService;

  InventoryController({
    CostumeRepository? costumeRepository,
    ReservationRepository? reservationRepository,
    CloudinaryService? cloudinaryService,
  }) : _costumeRepository = costumeRepository ?? CostumeRepository(),
       _reservationRepository =
           reservationRepository ?? ReservationRepository(),
       _cloudinaryService = cloudinaryService ?? CloudinaryService();

  Stream<List<CostumeModel>> streamBusinessCostumes(String businessId) {
    return _costumeRepository.streamBusinessCostumes(businessId);
  }

  Stream<List<ReservationModel>> streamBusinessReservations(String businessId) {
    return _reservationRepository.streamBusinessReservations(businessId);
  }

  Future<String?> uploadCostumeImage(
    Uint8List imageBytes, {
    String? filename,
  }) async {
    return await _cloudinaryService.uploadImageBytes(
      imageBytes,
      folder: 'costumes',
      filename: filename,
    );
  }

  Future<CostumeModel> createCostume({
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
    final costume = CostumeModel(
      costumeId: const Uuid().v4(),
      businessId: businessId,
      costumeName: costumeName.trim(),
      description: description.trim(),
      categoryId: categoryId,
      imageUrls: imageUrls,
      availableSizes: availableSizes,
      rentalPrice: rentalPrice,
      totalQuantity: totalQuantity,
      availableQuantity: totalQuantity,
      rentalPolicies: rentalPolicies,
      isActive: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await _costumeRepository.addCostume(costume);
    return costume;
  }

  Future<void> updateCostume(CostumeModel costume) async {
    await _costumeRepository.updateCostume(costume);
  }

  Future<void> archiveCostume(String costumeId) async {
    await _costumeRepository.archiveCostume(costumeId);
  }

  // Reservation management actions for business owners

  Future<void> approveReservation(String reservationId) async {
    await _reservationRepository.transitionReservationStatus(
      reservationId,
      ReservationStatus.pending,
      ReservationStatus.approved,
      additionalFields: {'approvedAt': DateTime.now()},
    );
  }

  Future<void> rejectReservation(String reservationId) async {
    await _reservationRepository.transitionReservationStatus(
      reservationId,
      ReservationStatus.pending,
      ReservationStatus.rejected,
      additionalFields: {'rejectedAt': DateTime.now()},
    );
  }

  Future<void> markReadyForPickup(String reservationId) async {
    await _reservationRepository.transitionReservationStatus(
      reservationId,
      ReservationStatus.approved,
      ReservationStatus.readyForPickup,
    );
  }

  Future<void> markActiveRental(String reservationId) async {
    await _reservationRepository.transitionRentalInventory(
      reservationId: reservationId,
      expectedStatus: ReservationStatus.readyForPickup,
      status: ReservationStatus.activeRental,
      timestampField: 'pickupAt',
      restoreStock: false,
    );
  }

  Future<void> approveDateChange(String reservationId) async {
    await _reservationRepository.resolveDateChangeRequest(
      reservationId: reservationId,
      approve: true,
    );
  }

  Future<void> declineDateChange(String reservationId) async {
    await _reservationRepository.resolveDateChangeRequest(
      reservationId: reservationId,
      approve: false,
    );
  }

  Future<void> markReturned(String reservationId) async {
    await _reservationRepository.transitionRentalInventory(
      reservationId: reservationId,
      expectedStatus: ReservationStatus.activeRental,
      status: ReservationStatus.returned,
      timestampField: 'returnedAt',
      restoreStock: true,
    );
  }
}
