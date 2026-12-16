import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static Future<bool> requestWithExplanation({
    required BuildContext context,
    required Permission permission,
    required String title,
    required String explanation,
  }) async {
    final current = await permission.status;
    if (current.isGranted || current.isLimited) return true;

    if (current.isPermanentlyDenied) {
      if (context.mounted) {
        await _showOpenSettingsDialog(context, title, explanation);
      }
      return false;
    }

    if (!context.mounted) return false;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(explanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (proceed != true) return false;

    final result = await permission.request();
    if (result.isGranted || result.isLimited) return true;

    if (result.isPermanentlyDenied && context.mounted) {
      await _showOpenSettingsDialog(context, title, explanation);
    }
    return false;
  }

  static Future<Position?> getCurrentLocation(BuildContext context) async {
    final granted = await requestWithExplanation(
      context: context,
      permission: Permission.locationWhenInUse,
      title: 'Location Access',
      explanation:
          'Resemble uses your location while the app is open to fill your delivery address or pin a meet-up spot.',
    );
    if (!granted) return null;

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );
  }

  static Future<void> _showOpenSettingsDialog(
    BuildContext context,
    String title,
    String explanation,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$title Disabled'),
        content: Text(
          '$explanation\n\nYou can still use the manual option, or enable it in system settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Use Manual Fallback'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }
}
