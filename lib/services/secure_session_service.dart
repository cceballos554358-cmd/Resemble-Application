import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StoredSession {
  final String uid;
  final String role;
  final String email;
  final String? lastRoute;

  const StoredSession({
    required this.uid,
    required this.role,
    required this.email,
    this.lastRoute,
  });
}

class SecureSessionService {
  static const _keyUid = 'resemble_session_uid';
  static const _keyRole = 'resemble_session_role';
  static const _keyEmail = 'resemble_session_email';
  static const _keyLastRoute = 'resemble_session_last_route';

  final FlutterSecureStorage _storage;

  SecureSessionService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  Future<void> saveSession({
    required String uid,
    required String role,
    required String email,
    String? lastRoute,
  }) async {
    await Future.wait([
      _storage.write(key: _keyUid, value: uid),
      _storage.write(key: _keyRole, value: role),
      _storage.write(key: _keyEmail, value: email),
      if (lastRoute != null)
        _storage.write(key: _keyLastRoute, value: lastRoute),
    ]);
  }

  Future<void> saveLastRoute(String route) async {
    await _storage.write(key: _keyLastRoute, value: route);
  }

  Future<StoredSession?> readSession() async {
    try {
      final values = await _storage.readAll();
      final uid = values[_keyUid];
      final role = values[_keyRole];
      if (uid == null || uid.isEmpty || role == null || role.isEmpty) {
        return null;
      }
      return StoredSession(
        uid: uid,
        role: role,
        email: values[_keyEmail] ?? '',
        lastRoute: values[_keyLastRoute],
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clearSession() async {
    await Future.wait([
      _storage.delete(key: _keyUid),
      _storage.delete(key: _keyRole),
      _storage.delete(key: _keyEmail),
      _storage.delete(key: _keyLastRoute),
    ]);
  }
}
