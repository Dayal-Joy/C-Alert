import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';

class AuthProvider extends ChangeNotifier {
  bool _isLoading = false;
  User? _user = SupabaseService().currentUser;
  String? _role = SupabaseService().currentUser != null ? 'authority' : null;

  bool get isLoading => _isLoading;
  bool get isLoggedIn =>
      _user != null || _role == 'citizen'; // Treat citizen as logged in
  User? get user => _user;
  String? get role => _role;

  Future<void> login(String email, String password, {String? asRole}) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await SupabaseService().signIn(email, password);
      _user = response.user;
      _role = asRole;
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void loginAsGuest() {
    _role = 'citizen';
    _user = null; // No supabase user for guest
    notifyListeners();
  }

  Future<void> logout() async {
    if (_user != null) {
      await SupabaseService().signOut();
    }
    _user = null;
    _role = null;
    notifyListeners();
  }
}
