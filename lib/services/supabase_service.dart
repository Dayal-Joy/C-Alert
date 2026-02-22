import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../providers/report_provider.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  final _supabase = Supabase.instance.client;

  Future<void> insertReport(Report report) async {
    final data = report.toMap();
    await _supabase.from('reports').insert(data);
  }

  Future<String?> findMatchingGroupId(
    double lat,
    double lng,
    String description,
  ) async {
    try {
      // 300m range in degrees (approximate)
      const double rangeInDegrees = 0.0027;

      final response = await _supabase
          .from('reports')
          .select('id, group_id, description, latitude, longitude')
          .gte('latitude', lat - rangeInDegrees)
          .lte('latitude', lat + rangeInDegrees)
          .gte('longitude', lng - rangeInDegrees)
          .lte('longitude', lng + rangeInDegrees);

      final List<dynamic> data = response as List<dynamic>;

      if (data.isEmpty) return null;

      // Simple word matching logic (ignore small common words)
      final newWords = description
          .toLowerCase()
          .split(RegExp(r'\W+'))
          .where((w) => w.length > 3)
          .toSet();

      for (var report in data) {
        final existingDesc = (report['description'] as String? ?? '')
            .toLowerCase();
        final existingWords = existingDesc.split(RegExp(r'\W+')).toSet();

        // Check for matching words
        final intersection = newWords.intersection(existingWords);
        if (intersection.isNotEmpty) {
          // If match found, return its group_id, or its id if group_id is null
          final groupId = report['group_id'] as String?;
          if (groupId != null) {
            return groupId;
          } else {
            // First time this report is being grouped, use its ID as group ID
            // We should ideally update the existing report's group_id too,
            // but for now, we'll just link the new one.
            return report['id'] as String;
          }
        }
      }
    } catch (e) {
      debugPrint('Error finding matching group: $e');
    }
    return null;
  }

  Future<String> getNextCaseNumber() async {
    try {
      final response = await _supabase
          .from('reports')
          .select('case_number')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response == null || response['case_number'] == null) {
        return 'CASE-0001';
      }

      final String lastCase = response['case_number'] as String;
      // Handle different formats: 'CASE 123', 'CASE-123', etc.
      // Extract the last sequence of digits
      final RegExp regExp = RegExp(r'(\d+)$');
      final match = regExp.firstMatch(lastCase);

      if (match != null) {
        final int lastNumber = int.parse(match.group(1)!);
        final int nextNumber = lastNumber + 1;
        // Pad with zeros to 4 digits for consistency
        return 'CASE-${nextNumber.toString().padLeft(4, '0')}';
      }

      // Fallback if no number found
      return 'CASE-0001';
    } catch (e) {
      // Fallback on error
      return 'CASE-${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  Future<String> uploadImage(String filePath, String fileName) async {
    // 1. Read file

    // 2. Upload to 'Images' bucket
    // Note: Ensure 'Images' bucket exists and has PUBLIC RLS policy for insert/select
    final fileName = filePath.split('/').last;
    final fileExt = fileName.split('.').last;
    final storagePath = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';

    await _supabase.storage
        .from('Images')
        .upload(
          storagePath,
          File(filePath),
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
        );

    // 3. Get Signed URL (since bucket appears to be private)
    // Request a signed URL valid for 365 days (approx)
    final String signedUrl = await _supabase.storage
        .from('Images')
        .createSignedUrl(storagePath, 60 * 60 * 24 * 365);
    return signedUrl;
  }

  Future<List<Report>> getReports() async {
    final response = await _supabase
        .from('reports')
        .select()
        .order('timestamp', ascending: false);

    final List<dynamic> data = response as List<dynamic>;
    return data.map((json) {
      // Handle Supabase response format (ISO string for dates)
      // We need a helper or modifying the Report.fromMap to handle dynamic types
      return Report.fromMap(json as Map<String, dynamic>);
    }).toList();
  }

  Future<void> updateReportStatus(String id, String status) async {
    await _supabase.from('reports').update({'status': status}).eq('id', id);
  }

  Future<void> updateReportGroupId(String id, String groupId) async {
    await _supabase.from('reports').update({'group_id': groupId}).eq('id', id);
  }

  Future<void> deleteReport(String id) async {
    await _supabase.from('reports').delete().eq('id', id);
  }

  Future<AuthResponse> signIn(String email, String password) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  User? get currentUser => _supabase.auth.currentUser;
}
