import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';

/// Result of an upload operation.
///
/// `progress` is a broadcast stream that emits values between 0.0 and 1.0
/// representing the upload progress. `response` completes with the
/// parsed server JSON once the upload finishes.
class UploadTask {
  final Stream<double> progress;
  final Future<Map<String, dynamic>> response;

  UploadTask({required this.progress, required this.response});
}

/// ApiService - Responsible for communicating with the C-Alert backend.
///
/// Contains `uploadReport` which uploads a single report
/// (image + fields) using multipart/form-data and streams progress.
class ApiService {
  ApiService({String? baseUrl}) : _baseUrl = baseUrl ?? _defaultBaseUrl;

  static const String _defaultBaseUrl = 'https://example.com/api';
  final String _baseUrl;

  final Duration _timeout = const Duration(seconds: 20);
  final int _maxRetries = 2; // retry 2 times on network/timeout errors

  /// Upload a report to the backend.
  ///
  /// Parameters:
  /// - [imageFile]: image file to upload
  /// - [description]: textual description
  /// - [latitude], [longitude]: GPS coordinates
  /// - [exifData]: map of EXIF metadata (will be JSON-encoded)
  ///
  /// Returns an [UploadTask] containing a `progress` stream (0.0-1.0)
  /// and a `response` future which resolves to the server JSON map.
  UploadTask uploadReport(
    File imageFile,
    String description,
    double latitude,
    double longitude,
    Map<String, dynamic> exifData,
  ) {
    // Progress controller: broadcast so multiple listeners can tap in.
    final progressController = StreamController<double>.broadcast();

    // Response completer
    final responseCompleter = Completer<Map<String, dynamic>>();

    // Kick off upload asynchronously; consumers can listen to progress
    // and await the response future.
    () async {
      int attempt = 0;
      while (true) {
        try {
          attempt++;
          final result = await _attemptUpload(
            imageFile,
            description,
            latitude,
            longitude,
            exifData,
            progressController,
          ).timeout(_timeout);

          if (!responseCompleter.isCompleted) responseCompleter.complete(result);
          await progressController.close();
          break;
        } on TimeoutException catch (e) {
          if (attempt <= _maxRetries) {
            final backoff = Duration(seconds: 1 << (attempt - 1));
            await Future.delayed(backoff);
            continue;
          }
          if (!responseCompleter.isCompleted) {
            responseCompleter.completeError(TimeoutException('Upload timed out', e.duration));
          }
          progressController.addError(e);
          await progressController.close();
          break;
        } on SocketException catch (e) {
          // Network-level error; retry with exponential backoff
          if (attempt <= _maxRetries) {
            final backoff = Duration(seconds: 1 << (attempt - 1));
            await Future.delayed(backoff);
            continue;
          }
          if (!responseCompleter.isCompleted) responseCompleter.completeError(e);
          progressController.addError(e);
          await progressController.close();
          break;
        } catch (e, st) {
          if (!responseCompleter.isCompleted) responseCompleter.completeError(e, st);
          progressController.addError(e);
          await progressController.close();
          break;
        }
      }
    }();

    return UploadTask(
      progress: progressController.stream,
      response: responseCompleter.future,
    );
  }

  /// Internal helper: performs one upload attempt and streams progress
  /// into [progressController]. Returns parsed JSON map on success.
  Future<Map<String, dynamic>> _attemptUpload(
    File imageFile,
    String description,
    double latitude,
    double longitude,
    Map<String, dynamic> exifData,
    StreamController<double> progressController,
  ) async {
    final uri = Uri.parse('$_baseUrl/reports/upload');

    final request = http.MultipartRequest('POST', uri);

    // Add form fields
    request.fields['description'] = description;
    request.fields['latitude'] = latitude.toString();
    request.fields['longitude'] = longitude.toString();
    request.fields['exif'] = jsonEncode(exifData);

    // Determine mime type
    final mimeType = lookupMimeType(imageFile.path) ?? 'application/octet-stream';
    final parts = mimeType.split('/');
    final contentType = MediaType(parts[0], parts.length > 1 ? parts[1] : 'octet-stream');

    // Attach file (use filename from path)
    final filename = imageFile.path.split(Platform.pathSeparator).last;
    final fileStream = http.ByteStream(imageFile.openRead());
    final fileLength = await imageFile.length();

    final multipartFile = http.MultipartFile('image', fileStream, fileLength,
        filename: filename, contentType: contentType);

    request.files.add(multipartFile);

    final client = http.Client();

    try {
      // Finalize request to obtain byte stream and content length
      final finalized = request.finalize();
      final contentLength = request.contentLength;

      var bytesSent = 0;

      // Create a StreamedRequest so we can pipe bytes and report progress
      final streamedRequest = http.StreamedRequest('POST', uri);
      if (contentLength > 0) streamedRequest.contentLength = contentLength;
      // Copy headers (this includes the multipart boundary)
      streamedRequest.headers.addAll(request.headers);

      // Listen to the finalized byte stream and forward to streamedRequest
      final completer = Completer<http.StreamedResponse>();

      finalized.listen(
        (List<int> chunk) {
          streamedRequest.sink.add(chunk);
          bytesSent += chunk.length;
          try {
            if (contentLength > 0) {
              final progress = bytesSent / contentLength;
              progressController.add(progress.clamp(0.0, 1.0));
            }
          } catch (_) {}
        },
        onDone: () async {
          await streamedRequest.sink.close();
          try {
            final resp = await client.send(streamedRequest);
            completer.complete(resp);
          } catch (e) {
            completer.completeError(e);
          }
        },
        onError: (e) async {
          try {
            streamedRequest.sink.close();
          } catch (_) {}
          completer.completeError(e);
        },
        cancelOnError: true,
      );

      final streamedResponse = await completer.future;

      // Ensure final progress event is 1.0
      progressController.add(1.0);

      // Read response
      final bodyBytes = await streamedResponse.stream.toBytes();
      final body = utf8.decode(bodyBytes);

      // Parse JSON
      Map<String, dynamic> jsonResp;
      try {
        jsonResp = jsonDecode(body) as Map<String, dynamic>;
      } catch (e) {
        throw FormatException('Invalid JSON response from server');
      }

      // Status handling
      final status = streamedResponse.statusCode;
      if (status >= 200 && status < 300) {
        return jsonResp;
      } else if (status >= 400 && status < 500) {
        throw HttpException('Client error ${status}: ${jsonResp['message'] ?? body}');
      } else if (status >= 500) {
        throw HttpException('Server error ${status}: ${jsonResp['message'] ?? body}');
      }

      // Fallback
      throw HttpException('Unexpected response ${status}: $body');
    } finally {
      client.close();
    }
  }
}
