import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../services/auth_service.dart';
import '../config.dart';
import 'login_screen.dart';

class DriverDashboard extends StatefulWidget {
  const DriverDashboard({super.key});

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> with TickerProviderStateMixin {
  String _location = "Getting location...";
  bool _isLoading = false;
  bool _isConnected = false;
  bool _isTracking = false;
  String _connectionStatus = "Disconnected";
  int _locationUpdateCount = 0;
  DateTime? _lastLocationUpdate;

  late AnimationController _bgController;
  late AnimationController _pulseController;
  late AnimationController _rippleController;
  late Animation<Color?> _color1;
  late Animation<Color?> _color2;

  // WebSocket
  WebSocketChannel? channel;
  Timer? _trackingTimer;
  Timer? _reconnectTimer;

  @override
  void initState() {
    super.initState();

    // Animations
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
      lowerBound: 0.95,
      upperBound: 1.05,
    )..repeat(reverse: true);

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _color1 = ColorTween(
      begin: Colors.indigo.shade700,
      end: Colors.purple.shade400,
    ).animate(CurvedAnimation(
      parent: _bgController,
      curve: Curves.easeInOut,
    ));

    _color2 = ColorTween(
      begin: Colors.blue.shade300,
      end: Colors.pink.shade300,
    ).animate(CurvedAnimation(
      parent: _bgController,
      curve: Curves.easeInOut,
    ));

    _connectWebSocket();
  }

  @override
  void dispose() {
    _bgController.dispose();
    _pulseController.dispose();
    _rippleController.dispose();
    _trackingTimer?.cancel();
    _reconnectTimer?.cancel();
    channel?.sink.close();
    super.dispose();
  }

  void _connectWebSocket() {
    try {
      channel = WebSocketChannel.connect(Uri.parse(AppConfig.wsUrl));

      channel!.stream.listen(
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
    if (mounted) {
      setState(() {
        _isConnected = connected;
        _connectionStatus = status;
      });
    }
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      debugPrint("🔄 Attempting to reconnect...");
      _connectWebSocket();
    });
  }

  void _startTracking() {
    if (_isTracking) return;

    setState(() {
      _isTracking = true;
      _locationUpdateCount = 0;
    });

    _trackingTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_isConnected && _isTracking) {
        _sendLocation();
      }
    });

    // Send initial location
    _sendLocation();
  }

  void _stopTracking() {
    setState(() {
      _isTracking = false;
    });
    _trackingTimer?.cancel();
  }

  Future<void> _sendLocation() async {
    if (!_isConnected || channel == null) {
      debugPrint("❌ Not connected to server");
      return;
    }

    final authService = Provider.of<AuthService>(context, listen: false);
    final driver = authService.currentDriver;
    final bus = authService.assignedBus;

    if (driver == null || bus == null) {
      debugPrint("❌ No driver or bus data available");
      return;
    }

    _rippleController.forward(from: 0);
    setState(() => _isLoading = true);

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _location = "Location services are disabled.";
        _isLoading = false;
      });
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _location = "Location permissions are denied";
          _isLoading = false;
        });
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _location = "Location permissions are permanently denied.";
        _isLoading = false;
      });
      return;
    }

    try {
      Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 0,
        ),
      );

      setState(() {
        _location = "Lat: ${pos.latitude.toStringAsFixed(4)}, Lng: ${pos.longitude.toStringAsFixed(4)}";
        _isLoading = false;
        _locationUpdateCount++;
        _lastLocationUpdate = DateTime.now();
      });

      // Send location using WebSocket protocol
      final locationData = {
        'type': 'driver_location',
        'busId': bus.id,
        'busName': bus.routeNumber,
        'driverName': driver.name,
        'driverId': driver.id,
        'lat': pos.latitude,
        'lng': pos.longitude,
        'timestamp': DateTime.now().toIso8601String(),
      };

      channel!.sink.add(jsonEncode(locationData));
      debugPrint("📍 Sent location: ${bus.routeNumber} at ${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}");
    } catch (e) {
      setState(() {
        _location = "Error getting location: $e";
        _isLoading = false;
      });
    }
  }

  Future<void> _handleLogout() async {
    final authService = Provider.of<AuthService>(context, listen: false);

    // Stop tracking first
    _stopTracking();

    // Close WebSocket connection
    channel?.sink.close();

    // Logout
    await authService.logout();

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        final driver = authService.currentDriver;
        final bus = authService.assignedBus;

        if (driver == null || bus == null) {
          return const LoginScreen();
        }

        return AnimatedBuilder(
          animation: _bgController,
          builder: (context, child) {
            return Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                title: Text("${bus.routeNumber} - ${driver.name}"),
                elevation: 0,
                backgroundColor: Colors.transparent,
                actions: [
                  // Connection Status
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    child: Row(
                      children: [
                        Icon(
                          _isConnected ? Icons.wifi : Icons.wifi_off,
                          color: _isConnected ? Colors.green : Colors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _connectionStatus,
                          style: TextStyle(
                            color: _isConnected ? Colors.green : Colors.red,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Logout Button
                  IconButton(
                    icon: const Icon(Icons.logout),
                    onPressed: _handleLogout,
                  ),
                ],
              ),
              body: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _color1.value!,
                      _color2.value!,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        // Driver Info Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.person,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          driver.name,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          'ID: ${driver.id}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.white70,
                                          ),
                                        ),
                                        Text(
                                          'License: ${driver.licenseNumber}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.directions_bus,
                                      size: 32,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      bus.routeNumber,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Text(
                                      bus.routeName,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Colors.white70,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    Text(
                                      'Capacity: ${bus.capacity} passengers',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.white60,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Tracking Status
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _isTracking ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _isTracking ? Colors.green.withValues(alpha: 0.5) : Colors.red.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _isTracking ? Icons.gps_fixed : Icons.gps_off,
                                    color: _isTracking ? Colors.green : Colors.red,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _isTracking ? 'TRACKING ACTIVE' : 'TRACKING INACTIVE',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: _isTracking ? Colors.green : Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                              if (_isTracking) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Updates sent: $_locationUpdateCount',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white70,
                                  ),
                                ),
                                if (_lastLocationUpdate != null)
                                  Text(
                                    'Last update: ${_lastLocationUpdate!.toLocal().toString().substring(11, 19)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Location Display
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            children: [
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.location_on,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Current Location',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (_isLoading)
                                const CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                )
                              else
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 500),
                                  child: Text(
                                    _location,
                                    key: ValueKey<String>(_location),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.white,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Spacer(),

                        // Control Buttons
                        Row(
                          children: [
                            Expanded(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  AnimatedBuilder(
                                    animation: _rippleController,
                                    builder: (context, child) {
                                      double scale = 1 + _rippleController.value * 2.0;
                                      double opacity = 1 - _rippleController.value;
                                      return Transform.scale(
                                        scale: scale,
                                        child: Opacity(
                                          opacity: opacity,
                                          child: Container(
                                            height: 50,
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.2),
                                              borderRadius: BorderRadius.circular(25),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  ScaleTransition(
                                    scale: _pulseController,
                                    child: SizedBox(
                                      width: double.infinity,
                                      height: 50,
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _isTracking ? Colors.red : Colors.green,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(25),
                                          ),
                                          elevation: 8,
                                        ),
                                        onPressed: _isConnected ? (_isTracking ? _stopTracking : _startTracking) : null,
                                        child: Text(
                                          _isTracking ? 'Stop Tracking' : 'Start Tracking',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            SizedBox(
                              width: 50,
                              height: 50,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(25),
                                  ),
                                  padding: EdgeInsets.zero,
                                ),
                                onPressed: _isConnected ? _sendLocation : null,
                                child: const Icon(Icons.refresh),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
