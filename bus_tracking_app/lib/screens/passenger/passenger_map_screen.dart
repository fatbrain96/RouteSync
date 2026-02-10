import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../config.dart';

class PassengerMapScreen extends StatefulWidget {
  final String? selectedBusId;

  const PassengerMapScreen({super.key, this.selectedBusId});

  @override
  State<PassengerMapScreen> createState() => _PassengerMapScreenState();
}

class _PassengerMapScreenState extends State<PassengerMapScreen> {
  final MapController _mapController = MapController();
  LatLng? _passenger;
  LatLng? _driver;
  String _busName = "Unknown Bus";
  String _driverName = "Unknown Driver";
  bool _isConnected = false;

  WebSocketChannel? channel;

  @override
  void initState() {
    super.initState();
    _connectWebSocket();
    _initPassengerLocation();
  }

  void _connectWebSocket() {
    try {
      channel = WebSocketChannel.connect(Uri.parse(AppConfig.wsUrl));

      channel!.stream.listen((message) {
        final data = jsonDecode(message);
        if (data['type'] == 'bus_location_update') {
          setState(() {
            _driver = LatLng(data['lat'], data['lng']);
            _busName = data['busName'] ?? 'Unknown Bus';
            _driverName = data['driverName'] ?? 'Unknown Driver';
            _isConnected = true;
          });
        } else if (data['type'] == 'welcome') {
          setState(() => _isConnected = true);
          final busId = widget.selectedBusId ?? 'bus_001';
          channel!.sink.add(jsonEncode({
            'type': 'passenger_subscribe',
            'busId': busId,
            'passengerId': 'passenger_${DateTime.now().millisecondsSinceEpoch}'
          }));
        }
      }, onError: (error) {
        setState(() => _isConnected = false);
      });
    } catch (e) {
      setState(() => _isConnected = false);
    }
  }

  Future<void> _initPassengerLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }
    if (permission == LocationPermission.deniedForever) return;

    Position pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.bestForNavigation),
    );

    setState(() {
      _passenger = LatLng(pos.latitude, pos.longitude);
    });

    Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 5,
      ),
    ).listen((Position position) {
      setState(() {
        _passenger = LatLng(position.latitude, position.longitude);
      });
    });
  }

  void _centerOnPassenger() {
    if (_passenger != null) {
      _mapController.move(_passenger!, 17);
    }
  }

  void _centerOnBus() {
    if (_driver != null) {
      _mapController.move(_driver!, 17);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("$_busName Map"),
        backgroundColor: Colors.deepPurple,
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
                  _isConnected ? "Live" : "Offline",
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
      body: _passenger == null
          ? const Center(child: CircularProgressIndicator())
          : FlutterMap(
              mapController: _mapController,
              options: MapOptions(initialCenter: _passenger!, initialZoom: 15),
              children: [
                TileLayer(
                  urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                  userAgentPackageName: "com.example.bus_tracking_app",
                ),
                MarkerLayer(markers: [
                  if (_driver != null)
                    Marker(
                      point: _driver!,
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.directions_bus, color: Colors.red, size: 36),
                    ),
                  if (_passenger != null)
                    Marker(
                      point: _passenger!,
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.person_pin_circle, color: Colors.blue, size: 36),
                    ),
                ]),
              ],
            ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (_driver != null)
            FloatingActionButton(
              onPressed: _centerOnBus,
              backgroundColor: Colors.red,
              heroTag: "bus",
              child: const Icon(Icons.directions_bus),
            ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: _centerOnPassenger,
            backgroundColor: Colors.deepPurple,
            heroTag: "passenger",
            child: const Icon(Icons.my_location),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    channel?.sink.close();
    super.dispose();
  }
}
