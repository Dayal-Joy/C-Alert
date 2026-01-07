import 'dart:io';

import 'package:exif/exif.dart' as exif_lib;
import 'package:flutter_exif_rotation/flutter_exif_rotation.dart';

/// Service for handling EXIF data and image rotation correction.
///
/// Features:
/// - Normalizes image rotation based on EXIF orientation
/// - Reads EXIF metadata (timestamp, GPS, device info)
/// - Handles missing or corrupted EXIF gracefully
class ExifService {
  /// Corrects image rotation based on EXIF orientation data.
  ///
  /// Takes an image file path and returns the path to the corrected image.
  /// If the image has EXIF rotation data, it will be rotated and saved.
  /// If no rotation is needed, the original path is returned.
  ///
  /// Parameters:
  /// - [filePath]: Path to the image file
  ///
  /// Returns: Path to the corrected image (may be same as input if no rotation needed)
  /// Throws: [Exception] if file doesn't exist or rotation fails
  static Future<String> normalize(String filePath) async {
    try {
      // Check if file exists
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Image file does not exist: $filePath');
      }

      // Rotate image based on EXIF orientation
      final rotatedImage = await FlutterExifRotation.rotateImage(
        path: filePath,
      );

      // rotateImage returns a File object, get its path
      return rotatedImage.path;
    } catch (e) {
      throw Exception('Failed to normalize image rotation: $e');
    }
  }

  /// Reads EXIF metadata from an image file.
  ///
  /// Extracts the following fields (when available):
  /// - `timestamp`: DateTime of photo capture (from DateTime tag)
  /// - `gps_lat`: GPS latitude (from GPSInfo)
  /// - `gps_lng`: GPS longitude (from GPSInfo)
  /// - `device_make`: Camera manufacturer (from Make tag)
  /// - `device_model`: Camera model (from Model tag)
  ///
  /// Returns a map with extracted EXIF data. Missing fields are omitted.
  /// If no EXIF data is found, returns an empty map.
  ///
  /// Parameters:
  /// - [filePath]: Path to the image file
  ///
  /// Returns: Map<String, dynamic> with EXIF data
  static Future<Map<String, dynamic>> readExif(String filePath) async {
    final exifMap = <String, dynamic>{};

    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return exifMap; // Return empty map if file doesn't exist
      }

      // Read EXIF data from file
      final fileBytes = await file.readAsBytes();
      final exifData = await exif_lib.readExifFromBytes(fileBytes);

      if (exifData.isEmpty) {
        return exifMap; // No EXIF data found
      }

      // Extract timestamp
      final dateTimeTag = exifData['DateTime'];
      if (dateTimeTag != null) {
        try {
          final dateStr = dateTimeTag.toString().trim();
          // EXIF datetime format: "2023:12:11 10:30:45"
          // Convert to ISO 8601: "2023-12-11T10:30:45"
          if (dateStr.contains(':')) {
            final parts = dateStr.split(' ');
            if (parts.length >= 2) {
              final datePart = parts[0].replaceAll(':', '-');
              final timePart = parts[1];
              final isoString = '${datePart}T$timePart';
              final dateTime = DateTime.parse(isoString);
              exifMap['timestamp'] = dateTime;
            }
          }
        } catch (e) {
          // If parsing fails, skip timestamp
        }
      }

      // Extract device make
      final make = exifData['Make'];
      if (make != null) {
        exifMap['device_make'] = make.toString().trim();
      }

      // Extract device model
      final model = exifData['Model'];
      if (model != null) {
        exifMap['device_model'] = model.toString().trim();
      }

      // Extract GPS data (if present)
      _extractGpsData(exifData, exifMap);

      return exifMap;
    } catch (e) {
      // Gracefully handle corrupted EXIF or other errors
      // Return partial or empty map instead of throwing
      return exifMap;
    }
  }

  /// Extract GPS coordinates from EXIF data safely.
  static void _extractGpsData(Map<String, dynamic> exifData, Map<String, dynamic> exifMap) {
    try {
      final gpsInfo = exifData['GPSInfo'];
      if (gpsInfo == null) return;

      // Convert IfdTag to Map if needed
      Map<String, dynamic> gpsMap = {};
      if (gpsInfo is Map) {
        gpsMap = gpsInfo.cast<String, dynamic>();
      } else {
        // Try to access values property
        final values = gpsInfo.toString();
        if (values.isEmpty) return;
      }

      // Try to parse GPS latitude
      if (gpsMap.isNotEmpty) {
        final gpsLatData = gpsMap['GPSLatitude'];
        if (gpsLatData != null) {
          final gpsLat = _parseGpsCoordinate(gpsLatData);
          if (gpsLat != null) {
            exifMap['gps_lat'] = gpsLat;
          }
        }

        // Try to parse GPS longitude
        final gpsLngData = gpsMap['GPSLongitude'];
        if (gpsLngData != null) {
          final gpsLng = _parseGpsCoordinate(gpsLngData);
          if (gpsLng != null) {
            exifMap['gps_lng'] = gpsLng;
          }
        }
      }
    } catch (e) {
      // Silently handle GPS extraction errors
    }
  }

  /// Parse GPS coordinate from EXIF GPSInfo data.
  ///
  /// GPS coordinates in EXIF are stored as [degrees, minutes, seconds]
  /// Converts to decimal format: degrees + (minutes / 60) + (seconds / 3600)
  static double? _parseGpsCoordinate(dynamic gpsData) {
    try {
      if (gpsData == null) return null;

      // Handle different formats of GPS data
      if (gpsData is List && gpsData.length >= 3) {
        final degrees = _toDouble(gpsData[0]);
        final minutes = _toDouble(gpsData[1]);
        final seconds = _toDouble(gpsData[2]);

        if (degrees != null && minutes != null && seconds != null) {
          return degrees + (minutes / 60.0) + (seconds / 3600.0);
        }
      }

      return null;
    } catch (e) {
      // Return null if parsing fails
      return null;
    }
  }

  /// Convert various types to double safely.
  static double? _toDouble(dynamic value) {
    try {
      if (value == null) return null;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) return double.parse(value);
      // Handle Rational types from exif package
      return double.tryParse(value.toString());
    } catch (e) {
      return null;
    }
  }
}
