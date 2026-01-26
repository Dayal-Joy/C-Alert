import 'dart:io';
import 'package:exif/exif.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';

class ExifService {
  /// Reads EXIF metadata from an image file.
  static Future<Map<String, dynamic>> readExif(String filePath) async {
    final Map<String, dynamic> result = {};

    try {
      final file = File(filePath);
      final bytes = await file.readAsBytes();
      final tags = await readExifFromBytes(bytes);

      if (tags.isEmpty) {
        debugPrint('⚠️ No EXIF tags found in image.');
        return result;
      }

      // Extract Date/Time
      if (tags.containsKey('Image DateTime')) {
        result['timestamp'] = tags['Image DateTime'].toString();
      }

      // Extract GPS
      final gpsLat = tags['GPS GPSLatitude'];
      final gpsLatRef = tags['GPS GPSLatitudeRef'];
      final gpsLng = tags['GPS GPSLongitude'];
      final gpsLngRef = tags['GPS GPSLongitudeRef'];

      if (gpsLat != null &&
          gpsLng != null &&
          gpsLatRef != null &&
          gpsLngRef != null) {
        final lat = _convertRationalToDouble(gpsLat.values.toList());
        final lng = _convertRationalToDouble(gpsLng.values.toList());

        final latRef = gpsLatRef.toString();
        final lngRef = gpsLngRef.toString();

        if (lat != null && lng != null) {
          result['latitude'] = (latRef == 'S') ? -lat : lat;
          result['longitude'] = (lngRef == 'W') ? -lng : lng;
        }
      }

      // Extract Device Info
      if (tags.containsKey('Image Make'))
        result['make'] = tags['Image Make'].toString();
      if (tags.containsKey('Image Model'))
        result['model'] = tags['Image Model'].toString();
    } catch (e) {
      debugPrint('❌ Error reading EXIF: $e');
    }

    return result;
  }

  /// Helper to convert rational GPS coordinates (deg, min, sec) to double
  static double? _convertRationalToDouble(List<dynamic> rationals) {
    if (rationals.length < 3) return null;

    try {
      final d = _rationalToDouble(rationals[0]);
      final m = _rationalToDouble(rationals[1]);
      final s = _rationalToDouble(rationals[2]);

      return d + (m / 60.0) + (s / 3600.0);
    } catch (e) {
      return null;
    }
  }

  static double _rationalToDouble(dynamic rational) {
    if (rational is double) return rational;
    if (rational is int) return rational.toDouble();
    // ratio typically has numerator and denominator
    if (rational.toString().contains('/')) {
      final parts = rational.toString().split('/');
      final num = double.tryParse(parts[0]) ?? 0;
      final den = double.tryParse(parts[1]) ?? 1;
      return num / den;
    }
    // Accessing Ratio properties if available depends on the package version,
    // usually toString() handling is safer for general parsing if direct access fails.
    // The 'exif' package uses 'Ratio' class.
    if (rational is Ratio) {
      return rational.numerator.toDouble() / rational.denominator.toDouble();
    }
    return 0.0;
  }

  /// Calculates distance in meters between image location and device location.
  /// Returns null if image has no location data.
  static double? calculateDistance(
    double? imgLat,
    double? imgLng,
    double devLat,
    double devLng,
  ) {
    if (imgLat == null || imgLng == null) return null;
    return Geolocator.distanceBetween(imgLat, imgLng, devLat, devLng);
  }
}
