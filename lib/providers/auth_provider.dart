import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class User {
  final int id;
  final String name;
  final String email;
  final String role;
  final String? phone;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      role: json['role'],
      phone: json['phone'],
    );
  }
}

class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  User? _user;
  bool _isLoading = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  bool get isAdmin => _user?.role == 'admin';

  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token != null) {
        final userData = await _apiService.getUser();
        _user = User.fromJson(userData);
      }
    } catch (e) {
      // Token might be invalid, clear it
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
      _user = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      debugPrint('Attempting login for email: $email');
      final data = await _apiService.login(email, password);
      debugPrint('Login successful, user data: ${data['user']}');
      _user = User.fromJson(data['user']);
    } catch (e) {
      debugPrint('Login failed with error: $e');
      _isLoading = false;
      notifyListeners();
      rethrow;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> register(String name, String email, String password, String role, {String? phone}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = await _apiService.register(name, email, password, role, phone: phone);
      _user = User.fromJson(data['user']);
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _apiService.logout();
    } catch (e) {
      // Even if logout fails, clear local data
    }

    _user = null;
    _isLoading = false;
    notifyListeners();
  }
}