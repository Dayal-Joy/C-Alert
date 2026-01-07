import 'dart:async';
import 'package:geolocator/geolocator.dart';

/// Custom exception for location permission denied.
class LocationPermissionDenied implements Exception {
  final String message;

  LocationPermissionDenied(this.message);

  @override
  String toString() => 'LocationPermissionDenied: $message';
}

/// Custom exception for location service disabled.
class LocationServiceDisabled implements Exception {
  final String message;

  LocationServiceDisabled(this.message);

  @override
  String toString() => 'LocationServiceDisabled: $message';
}

/// Result object containing location data.
class LocationData {
  final double latitude;
  final double longitude;
  final double accuracy;
  final DateTime timestamp;

  LocationData({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.timestamp,
  });

  @override
  String toString() {
    return 'LocationData(lat: $latitude, lng: $longitude, accuracy: ${accuracy.toStringAsFixed(2)}m, timestamp: $timestamp)';
  }
}

/// LocationService - Handles GPS location requests with permission management.
///
/// Features:
/// - Requests location permission (prompts if not granted)
/// - Throws [LocationPermissionDenied] if permission is permanently denied
/// - Checks if location service is enabled (prompts user if disabled)
/// - Returns high-accuracy location with latitude, longitude, accuracy, and timestamp
class LocationService {
  /// Request current location with automatic permission handling.
  ///
  /// Throws:
  /// - [LocationPermissionDenied]: If permission is permanently denied
  /// - [LocationServiceDisabled]: If location service is disabled
  /// - [Exception]: For other errors (e.g., timeout)
  static Future<LocationData> getCurrentLocation() async {
    // Check if location service is enabled
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationServiceDisabled(
        'Location service is disabled. Please enable location services in your device settings.',
      );
    }

    // Check current permission status
    LocationPermission permission = await Geolocator.checkPermission();

    // If permission is denied, request it
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    // If permission is permanently denied, throw custom exception
    if (permission == LocationPermission.deniedForever) {
      throw LocationPermissionDenied(
        'Location permission is permanently denied. Please enable it in app settings.',
      );
    }

    // If still denied after request, throw exception
    if (permission == LocationPermission.denied) {
      throw LocationPermissionDenied(
        'Location permission denied by user.',
      );
    }

    // Permission granted, fetch location with high accuracy
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw TimeoutException('Location request timed out'),
      );

      return LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        timestamp: position.timestamp,
      );
    } on TimeoutException {
      rethrow;
    } catch (e) {
      throw Exception('Failed to get location: $e');
    }
  }

  /// Open app settings to allow user to enable location service.
  ///
  /// This can be called when [LocationServiceDisabled] is thrown.
  static Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }

  /// Open app settings to allow user to grant location permission.
  ///
  /// This can be called when [LocationPermissionDenied] is thrown.
  static Future<bool> openAppSettings() async {
    return await Geolocator.openAppSettings();
  }
}
