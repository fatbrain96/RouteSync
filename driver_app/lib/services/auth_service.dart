import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/driver.dart';

class AuthService extends ChangeNotifier {
  Driver? _currentDriver;
  Bus? _assignedBus;
  bool _isLoggedIn = false;
  bool _isLoading = false;

  Driver? get currentDriver => _currentDriver;
  Bus? get assignedBus => _assignedBus;
  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;

  // Mock driver database - In production, this would be API calls
  final Map<String, Map<String, dynamic>> _mockDrivers = {
    'driver001': {
      'id': 'driver001',
      'name': 'John Smith',
      'email': 'john.smith@transport.com',
      'phone': '+1234567890',
      'licenseNumber': 'DL123456789',
      'password': 'driver123', // In production, this would be hashed
      'busId': 'bus_001',
    },
    'driver002': {
      'id': 'driver002',
      'name': 'Sarah Johnson',
      'email': 'sarah.johnson@transport.com',
      'phone': '+1234567891',
      'licenseNumber': 'DL987654321',
      'password': 'driver456',
      'busId': 'bus_002',
    },
    'driver003': {
      'id': 'driver003',
      'name': 'Mike Wilson',
      'email': 'mike.wilson@transport.com',
      'phone': '+1234567892',
      'licenseNumber': 'DL456789123',
      'password': 'driver789',
      'busId': 'bus_003',
    },
  };

  final Map<String, Map<String, dynamic>> _mockBuses = {
    'bus_001': {
      'id': 'bus_001',
      'routeName': 'City Center - Airport',
      'routeNumber': 'Route 42',
      'capacity': 50,
      'assignedDriverId': 'driver001',
    },
    'bus_002': {
      'id': 'bus_002',
      'routeName': 'University - Tech Park',
      'routeNumber': 'Route 15',
      'capacity': 45,
      'assignedDriverId': 'driver002',
    },
    'bus_003': {
      'id': 'bus_003',
      'routeName': 'Hospital - Mall',
      'routeNumber': 'Route 28',
      'capacity': 40,
      'assignedDriverId': 'driver003',
    },
  };

  /// Initialize auth service and check for saved login
  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedDriverData = prefs.getString('driver_data');
      final savedBusData = prefs.getString('bus_data');

      if (savedDriverData != null && savedBusData != null) {
        _currentDriver = Driver.fromJson(jsonDecode(savedDriverData));
        _assignedBus = Bus.fromJson(jsonDecode(savedBusData));
        _isLoggedIn = true;
        debugPrint('✅ Auto-login successful for ${_currentDriver!.name}');
      }
    } catch (e) {
      debugPrint('❌ Auto-login failed: $e');
      await logout(); // Clear any corrupted data
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Login with driver ID and password
  Future<bool> login(String driverId, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Simulate API delay
      await Future.delayed(const Duration(seconds: 1));

      final driverData = _mockDrivers[driverId];
      if (driverData == null || driverData['password'] != password) {
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Create driver object
      _currentDriver = Driver(
        id: driverData['id'],
        name: driverData['name'],
        email: driverData['email'],
        phone: driverData['phone'],
        licenseNumber: driverData['licenseNumber'],
        lastLogin: DateTime.now(),
      );

      // Get assigned bus
      final busData = _mockBuses[driverData['busId']];
      if (busData != null) {
        _assignedBus = Bus.fromJson(busData);
      }

      _isLoggedIn = true;

      // Save to local storage
      await _saveLoginData();

      debugPrint('✅ Login successful for ${_currentDriver!.name}');
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ Login error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Logout and clear saved data
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('driver_data');
      await prefs.remove('bus_data');

      _currentDriver = null;
      _assignedBus = null;
      _isLoggedIn = false;

      debugPrint('✅ Logout successful');
    } catch (e) {
      debugPrint('❌ Logout error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Save login data to local storage
  Future<void> _saveLoginData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (_currentDriver != null) {
        await prefs.setString('driver_data', jsonEncode(_currentDriver!.toJson()));
      }

      if (_assignedBus != null) {
        await prefs.setString('bus_data', jsonEncode(_assignedBus!.toJson()));
      }
    } catch (e) {
      debugPrint('❌ Failed to save login data: $e');
    }
  }

  /// Get available demo credentials for testing
  List<Map<String, String>> getDemoCredentials() {
    return _mockDrivers.entries.map((entry) {
      final data = entry.value;
      return {
        'driverId': entry.key,
        'name': data['name'] as String,
        'password': data['password'] as String,
        'route': (_mockBuses[data['busId']]?['routeName'] as String?) ?? 'Unknown Route',
      };
    }).toList();
  }
}
