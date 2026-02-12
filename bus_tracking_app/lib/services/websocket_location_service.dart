import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config.dart';

class WebSocketLocationService extends ChangeNotifier {
  Position? _currentPosition;
  String? _currentAddress;
  bool _isTracking = false;
  bool _isConnected = false;
  String _connectionStatus = "Disconnected";

  StreamSubscription<Position>? _positionStream;
  Timer? _locationTimer;
  Timer? _reconnectTimer;
  WebSocketChannel? _channel;

  Position? get currentPosition => _currentPosition;
  String? get currentAddress => _currentAddress;
  bool get isTracking => _isTracking;
  bool get isConnected => _isConnected;
  String get connectionStatus => _connectionStatus;

  final LocationSettings _locationSettings = const LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 10,
  );

  /// Initialize WebSocket connection
  Future<void> init() async {
    await _connectWebSocket();
  }

  Future<void> _connectWebSocket() async {
    try {
      _channel = WebSocketChannel.connect(Uri.parse(AppConfig.wsUrl));

      _channel!.stream.listen(
        (message) {
          final data = jsonDecode(message);
          _handleWebSocketMessage(data);
        },
        onError: (error) {
          debugPrint("❌ WebSocket error: $error");
          _setConnectionStatus(false, "Connection Error");
          _scheduleReconnect();
        },
        onDone: () {
          debugPrint("🔌 WebSocket connection closed");
          _setConnectionStatus(false, "Disconnected");
          _scheduleReconnect();
        },
      );

      _setConnectionStatus(true, "Connected");
    } catch (e) {
      debugPrint("❌ Failed to connect: $e");
      _setConnectionStatus(false, "Failed to Connect");
      _scheduleReconnect();
    }
  }

  void _handleWebSocketMessage(Map<String, dynamic> data) {
    switch (data['type']) {
      case 'welcome':
        debugPrint("✅ Connected to server");
        _setConnectionStatus(true, "Connected");
        break;
      case 'location_received':
        debugPrint("✅ Location update confirmed");
        break;
      default:
        debugPrint("📥 Received: $data");
    }
  }

  void _setConnectionStatus(bool connected, String status) {
    _isConnected = connected;
    _connectionStatus = status;
    notifyListeners();
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      debugPrint("🔄 Attempting to reconnect...");
      _connectWebSocket();
    });
  }

  /// Request location permissions safely
  Future<bool> requestPermissions() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      debugPrint("❌ Location services are disabled.");
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      debugPrint("❌ Location permission permanently denied.");
      return false;
    }

    return permission == LocationPermission.whileInUse || permission == LocationPermission.always;
  }

  /// Start tracking for a specific bus
  Future<void> startTracking(String busId, {String? busName, String? driverName}) async {
    if (_isTracking) return;

    bool hasPermission = await requestPermissions();
    if (!hasPermission) {
      throw Exception('Location permission denied');
    }

    if (!_isConnected) {
      await init();
    }

    _isTracking = true;
    notifyListeners();

    // Start position stream
    _positionStream = Geolocator.getPositionStream(
      locationSettings: _locationSettings,
    ).listen((Position position) async {
      _currentPosition = position;
      _currentAddress = await _getAddressFromLatLng(position);
      notifyListeners();
      _sendLocationToServer(busId, position, busName: busName, driverName: driverName);
    });

    // Backup timer for location updates
    _locationTimer = Timer.periodic(const Duration(seconds: 15), (timer) async {
      if (_isTracking && _isConnected) {
        try {
          Position position = await Geolocator.getCurrentPosition(
            locationSettings: _locationSettings,
          );
          _currentPosition = position;
          _currentAddress = await _getAddressFromLatLng(position);
          notifyListeners();
          _sendLocationToServer(busId, position, busName: busName, driverName: driverName);
        } catch (e) {
          debugPrint("Error getting location: $e");
        }
      }
    });
  }

  /// Stop tracking
  void stopTracking() {
    _isTracking = false;
    _positionStream?.cancel();
    _locationTimer?.cancel();
    notifyListeners();
  }

  /// Send location to WebSocket server
  Future<void> _sendLocationToServer(String busId, Position position, {String? busName, String? driverName}) async {
    if (!_isConnected || _channel == null) return;

    try {
      final locationData = {
        'type': 'driver_location',
        'busId': busId,
        'busName': busName ?? 'Bus $busId',
        'driverName': driverName ?? 'Unknown Driver',
        'lat': position.latitude,
        'lng': position.longitude,
        'address': _currentAddress ?? "Unknown Location",
        'timestamp': DateTime.now().toIso8601String(),
      };

      _channel!.sink.add(jsonEncode(locationData));
      debugPrint("✅ Sent location for bus $busId: ${position.latitude}, ${position.longitude}");
    } catch (e) {
      debugPrint("❌ Failed to send location: $e");
    }
  }

  /// Convert lat/lng → place name
  Future<String?> _getAddressFromLatLng(Position position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        return "${place.name}, ${place.locality}, ${place.administrativeArea}";
      }
    } catch (e) {
      debugPrint("❌ Failed to get address: $e");
    }
    return null;
  }

  /// One-time location fetch (for passenger)
  Future<Position> getCurrentLocationOnce() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception("Location services are disabled.");
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception("Location permission denied.");
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception("Location permissions are permanently denied.");
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: _locationSettings,
    );
  }

  @override
  void dispose() {
    stopTracking();
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    super.dispose();
  }
}
