import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'config.dart';

void main() {
  runApp(const DriverApp());
}

class DriverApp extends StatelessWidget {
  const DriverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Driver Location',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Montserrat',
      ),
      home: const DriverHome(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class DriverHome extends StatefulWidget {
  const DriverHome({super.key});

  @override
  State<DriverHome> createState() => _DriverHomeState();
}

class _DriverHomeState extends State<DriverHome> with TickerProviderStateMixin {
  String _location = "Unknown";
  bool _isLoading = false;
  bool _isConnected = false;
  String _connectionStatus = "Disconnected";

  late AnimationController _bgController;
  late Animation<Color?> _color1;
  late Animation<Color?> _color2;
  late AnimationController _pulseController;
  late AnimationController _rippleController;

  // WebSocket
  WebSocketChannel? channel;
  Timer? _trackingTimer;
  Timer? _reconnectTimer;

  // Driver & Bus Info (temporary - will be from login in Phase 2)
  final String driverId = "driver_1";
  final String busId = "bus_001";
  final String busName = "Route 42";
  final String driverName = "Test Driver";

  @override
  void initState() {
    super.initState();

    // Smooth background animation
    _bgController = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat(reverse: true);
    _color1 = ColorTween(begin: Colors.indigo.shade700, end: Colors.purple.shade400).animate(CurvedAnimation(parent: _bgController, curve: Curves.easeInOut));
    _color2 = ColorTween(begin: Colors.blue.shade300, end: Colors.pink.shade300).animate(CurvedAnimation(parent: _bgController, curve: Curves.easeInOut));

    // Button pulse
    _pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 2), lowerBound: 0.95, upperBound: 1.05)..repeat(reverse: true);

    // Ripple effect
    _rippleController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

    _connectWebSocket();
    _startAutoTracking();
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
          print("❌ WebSocket error: $error");
          _setConnectionStatus(false, "Connection Error");
          _scheduleReconnect();
        },
        onDone: () {
          print("🔌 WebSocket connection closed");
          _setConnectionStatus(false, "Disconnected");
          _scheduleReconnect();
        },
      );

      _setConnectionStatus(true, "Connected");
    } catch (e) {
      print("❌ Failed to connect: $e");
      _setConnectionStatus(false, "Failed to Connect");
      _scheduleReconnect();
    }
  }

  void _handleWebSocketMessage(Map<String, dynamic> data) {
    switch (data['type']) {
      case 'welcome':
        print("✅ Connected to server");
        _setConnectionStatus(true, "Connected");
        break;
      case 'location_received':
        print("✅ Location update confirmed");
        break;
      default:
        print("📥 Received: $data");
    }
  }

  void _setConnectionStatus(bool connected, String status) {
    setState(() {
      _isConnected = connected;
      _connectionStatus = status;
    });
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      print("🔄 Attempting to reconnect...");
      _connectWebSocket();
    });
  }

  void _startAutoTracking() {
    _trackingTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_isConnected) {
        _sendLocation();
      }
    });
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

  Future<void> _sendLocation() async {
    if (!_isConnected || channel == null) {
      print("❌ Not connected to server");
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
      Position pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);

      setState(() {
        _location = "Lat: ${pos.latitude.toStringAsFixed(4)}, Lng: ${pos.longitude.toStringAsFixed(4)}";
        _isLoading = false;
      });

      // Send location using new WebSocket protocol
      final locationData = {
        'type': 'driver_location',
        'busId': busId,
        'busName': busName,
        'driverName': driverName,
        'lat': pos.latitude,
        'lng': pos.longitude,
        'timestamp': DateTime.now().toIso8601String(),
      };

      channel!.sink.add(jsonEncode(locationData));
      print("📍 Sent location: $busName at ${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}");
    } catch (e) {
      setState(() {
        _location = "Error getting location: $e";
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text("$busName - Driver"),
            elevation: 0,
            backgroundColor: Colors.transparent,
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 16),
                child: Row(
                  children: [
                    Icon(
                      _isConnected ? Icons.wifi : Icons.wifi_off,
                      color: _isConnected ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _connectionStatus,
                      style: TextStyle(
                        color: _isConnected ? Colors.green : Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _color1.value!,
                  _color2.value!
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Bus Info Card
                  Container(
                    margin: const EdgeInsets.all(20),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.directions_bus, size: 40, color: Colors.white),
                        const SizedBox(height: 10),
                        Text(
                          busName,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        Text(
                          "Driver: $driverName",
                          style: const TextStyle(fontSize: 16, color: Colors.white70),
                        ),
                        Text(
                          "Bus ID: $busId",
                          style: const TextStyle(fontSize: 14, color: Colors.white60),
                        ),
                      ],
                    ),
                  ),

                  // Location display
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
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  const SizedBox(height: 50),

                  // Pulse + ripple button
                  Stack(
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
                                width: 140,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      ScaleTransition(
                        scale: _pulseController,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                            backgroundColor: _isConnected ? Colors.white : Colors.grey,
                            foregroundColor: Colors.deepPurple,
                            elevation: 12,
                          ),
                          onPressed: _isConnected ? _sendLocation : null,
                          child: Text(
                            _isConnected ? "Send Location" : "Connecting...",
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
