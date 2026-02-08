import 'dart:io';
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
    final file = File(filePath);
    final bytes = await file.readAsBytes();

    // 2. Upload to 'Images' bucket
    // Note: Ensure this bucket is created in Supabase dashboard
    final storagePath = 'reports/$fileName';
    await _supabase.storage
        .from('Images')
        .uploadBinary(
          storagePath,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        );

    // 3. Get Public URL
    final publicUrl = _supabase.storage
        .from('Images')
        .getPublicUrl(storagePath);
    return publicUrl;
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
