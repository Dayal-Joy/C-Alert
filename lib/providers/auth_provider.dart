import 'package:flutter/material.dart';

class AuthProvider extends ChangeNotifier {
  bool isLoggedIn = false;
  String? role; // 'citizen' or 'authority'

  void login({String? asRole}) {
    isLoggedIn = true;
    role = asRole;
    notifyListeners();
  }

  void logout() {
    isLoggedIn = false;
    role = null;
    notifyListeners();
  }
}