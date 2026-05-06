import 'dart:io';
import 'package:exif/exif.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'dart:typed_data';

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

      // DEBUG: Print all keys to see what's available
      debugPrint('ℹ️ Available EXIF tags: ${tags.keys.where((k) => k.contains('GPS')).toList()}');

      // Extract Date/Time
      if (tags.containsKey('Image DateTime')) {
        result['timestamp'] = tags['Image DateTime'].toString();
      }

      // Extract GPS - Try multiple possible keys
      final gpsLat = tags['GPS GPSLatitude'] ?? tags['GPSLatitude'];
      final gpsLatRef = tags['GPS GPSLatitudeRef'] ?? tags['GPSLatitudeRef'];
      final gpsLng = tags['GPS GPSLongitude'] ?? tags['GPSLongitude'];
      final gpsLngRef = tags['GPS GPSLongitudeRef'] ?? tags['GPSLongitudeRef'];

      debugPrint('🔍 EXIF Raw GPS: Lat=$gpsLat ($gpsLatRef), Lng=$gpsLng ($gpsLngRef)');

      if (gpsLat != null && gpsLng != null) {
        final lat = _convertRationalToDouble(gpsLat.values.toList());
        final lng = _convertRationalToDouble(gpsLng.values.toList());

        if (lat != null && lng != null && !lat.isNaN && lat != 0.0) {
          // Normalize Reference tags (handle [N], "N", etc.)
          final latRefStr = gpsLatRef?.toString().toUpperCase() ?? 'N';
          final lngRefStr = gpsLngRef?.toString().toUpperCase() ?? 'E';

          result['latitude'] = (latRefStr.contains('S')) ? -lat : lat;
          result['longitude'] = (lngRefStr.contains('W')) ? -lng : lng;
          
          debugPrint('📍 EXIF GPS extracted (package:exif): ${result['latitude']}, ${result['longitude']}');
        } else {
          debugPrint('⚠️ package:exif returned invalid GPS ($lat, $lng). Trying fallback...');
          // FALLBACK: Use 'image' package which handles some EXIF formats differently
          try {
            final imgObj = img.decodeImage(bytes);
            if (imgObj != null && imgObj.exif.gpsIfd.hasGPSLatitude) {
              final lat = imgObj.exif.gpsIfd.gpsLatitude;
              final lng = imgObj.exif.gpsIfd.gpsLongitude;
              final latRef = imgObj.exif.gpsIfd.gpsLatitudeRef ?? 'N';
              final lngRef = imgObj.exif.gpsIfd.gpsLongitudeRef ?? 'E';
              
              if (lat != null && lng != null) {
                result['latitude'] = latRef.contains('S') ? -lat : lat;
                result['longitude'] = lngRef.contains('W') ? -lng : lng;
                debugPrint('📍 EXIF GPS extracted (fallback:image): ${result['latitude']}, ${result['longitude']}');
              }
            }
          } catch (fallbackError) {
            debugPrint('⚠️ Fallback EXIF parsing failed: $fallbackError');
          }
        }
      } else {
        debugPrint('ℹ️ No GPS tags found in EXIF.');
      }

      // Extract Device Info
      if (tags.containsKey('Image Make')) {
        result['make'] = tags['Image Make'].toString();
      }
      if (tags.containsKey('Image Model')) {
        result['model'] = tags['Image Model'].toString();
      }
    } catch (e) {
      debugPrint('❌ Error reading EXIF: $e');
    }

    return result;
  }

  /// Helper to convert rational GPS coordinates (deg, min, sec) to double
  static double? _convertRationalToDouble(List<dynamic> rationals) {
    if (rationals.isEmpty) return null;

    try {
      // Some devices might provide only degrees, or degrees and minutes
      double d = _rationalToDouble(rationals[0]);
      double m = rationals.length > 1 ? _rationalToDouble(rationals[1]) : 0.0;
      double s = rationals.length > 2 ? _rationalToDouble(rationals[2]) : 0.0;

      return d + (m / 60.0) + (s / 3600.0);
    } catch (e) {
      debugPrint('⚠️ Error converting rational: $e');
      return null;
    }
  }

  static double _rationalToDouble(dynamic rational) {
    if (rational == null) return 0.0;
    if (rational is double) return rational;
    if (rational is int) return rational.toDouble();
    if (rational is num) return rational.toDouble();

    // Check for Ratio class from exif package
    try {
      // The 'exif' package uses 'Ratio' class which has numerator and denominator
      final dynamic r = rational;
      final n = r.numerator as int;
      final d = r.denominator as int;
      if (d == 0) return 0.0;
      return n / d;
    } catch (_) {
      // Fallback to string parsing if it's a "numerator/denominator" string
      final str = rational.toString();
      if (str.contains('/')) {
        final parts = str.split('/');
        final n = double.tryParse(parts[0].trim()) ?? 0.0;
        final d = double.tryParse(parts[1].trim()) ?? 1.0;
        return n / d;
      }
      return double.tryParse(str) ?? 0.0;
    }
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
