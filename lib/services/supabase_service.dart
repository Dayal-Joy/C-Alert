import 'package:supabase_flutter/supabase_flutter.dart';
import '../providers/report_provider.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  final _supabase = Supabase.instance.client;

  Future<void> insertReport(Report report) async {
    // Convert Report to Map. We might need to adjust specific fields
    // if the Supabase schema expects different types (e.g., bool instead of int for isAnonymous).
    final data = report.toMap();

    // Supabase expects proper booleans and ISO strings usually, but let's see.
    // Adapting for typical Supabase schema:
    final supabaseData = {
      ...data,
      'timestamp': report.timestamp.toIso8601String(),
      'isAnonymous': report.isAnonymous, // boolean
    };

    await _supabase.from('reports').insert(supabaseData);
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
