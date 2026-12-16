import '../models/user_model.dart';
import '../repositories/user_repository.dart';

class UserController {
  final UserRepository _repository;

  UserController({UserRepository? repository})
      : _repository = repository ?? UserRepository();

  Future<void> updateProfile({
    required UserModel user,
    required String fullName,
    required String contactNumber,
    String? profileImage,
  }) async {
    final updated = user.copyWith(
      fullName: fullName.trim(),
      contactNumber: contactNumber.trim(),
      profileImage: profileImage ?? user.profileImage,
      updatedAt: DateTime.now(),
    );
    await _repository.updateUser(updated);
  }
}
