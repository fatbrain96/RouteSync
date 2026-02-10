import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../config.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final List<Map<String, String>> _messages = [];
  LatLng? _driver;
  LatLng? _passenger;
  String _busName = "Unknown Bus";
  String _driverName = "Unknown Driver";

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
          });
          _addMessage("Bus Update", "$_busName: ${data['lat'].toStringAsFixed(4)}, ${data['lng'].toStringAsFixed(4)}");
        }
      });

      // Subscribe to bus updates (using default bus for now)
      channel!.sink.add(jsonEncode({
        'type': 'passenger_subscribe',
        'busId': 'bus_001',
        'passengerId': 'passenger_${DateTime.now().millisecondsSinceEpoch}'
      }));
    } catch (e) {
      debugPrint("WebSocket connection error: $e");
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

    Geolocator.getPositionStream(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10)).listen((Position position) {
      setState(() {
        _passenger = LatLng(position.latitude, position.longitude);
      });
    });
  }

  void _addMessage(String user, String bot) {
    setState(() {
      _messages.add({
        'user': user,
        'bot': bot
      });
    });
  }

  void _sendLocationButton() {
    String driverLoc = _driver != null ? "${_driver!.latitude.toStringAsFixed(4)}, ${_driver!.longitude.toStringAsFixed(4)}" : "Unknown";
    String passengerLoc = _passenger != null ? "${_passenger!.latitude.toStringAsFixed(4)}, ${_passenger!.longitude.toStringAsFixed(4)}" : "Unknown";

    _addMessage("Get locations", "$_busName: $driverLoc | Passenger: $passengerLoc");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text("Chat - $_busName"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF6D5DF6),
              Color(0xFF46C2FF),
              Color(0xFF00FFF7)
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final msg = _messages[index];
                    return Column(
                      children: [
                        if (msg['user']!.isNotEmpty)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  margin: const EdgeInsets.symmetric(vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(msg['user']!, style: const TextStyle(color: Colors.white)),
                                ),
                              ),
                            ],
                          ),
                        if (msg['bot']!.isNotEmpty)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  margin: const EdgeInsets.symmetric(vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[300],
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(msg['bot']!, style: const TextStyle(color: Colors.black87)),
                                ),
                              ),
                            ],
                          ),
                      ],
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                child: Wrap(
                  spacing: 12,
                  children: [
                    ElevatedButton(
                      onPressed: () => _addMessage("Where is the bus?", "$_busName is being tracked"),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurpleAccent, padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
                      child: const Text("Bus Location"),
                    ),
                    ElevatedButton(
                      onPressed: () => _addMessage("Show bus route", "Bus route is being displayed on map"),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
                      child: const Text("Route Info"),
                    ),
                    ElevatedButton(
                      onPressed: _sendLocationButton,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.cyan, padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
                      child: const Text("Get Locations"),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    channel?.sink.close();
    super.dispose();
  }
}
