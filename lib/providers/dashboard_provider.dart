import 'package:flutter/material.dart';
import '../repositories/dashboard_repository.dart';
import '../controllers/dashboard_controller.dart';

class DashboardProvider extends ChangeNotifier {
  final DashboardController _controller;

  DashboardStats? _stats;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isAuthenticated = false;

  DashboardProvider({
    required DashboardController controller,
    bool autoInit = true,
  }) : _controller = controller {
    if (autoInit) {
      _isAuthenticated = true;
      loadStats();
    }
  }

  void updateAuthState(bool isAuthenticated) {
    if (_isAuthenticated == isAuthenticated) return;
    _isAuthenticated = isAuthenticated;

    if (isAuthenticated) {
      loadStats();
    } else {
      _stats = null;
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
    }
  }

  DashboardStats? get stats => _stats;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadStats({bool silent = false}) async {
    if (!_isAuthenticated) return;
    if (!silent || _stats == null) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      _stats = await _controller.loadDashboardStats();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }
}

