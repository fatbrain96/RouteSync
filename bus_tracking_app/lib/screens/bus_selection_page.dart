import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config.dart';
import 'passenger/passenger_map_screen.dart';

class BusSelectionPage extends StatefulWidget {
  const BusSelectionPage({super.key});

  @override
  State<BusSelectionPage> createState() => _BusSelectionPageState();
}

class _BusSelectionPageState extends State<BusSelectionPage> {
  WebSocketChannel? channel;
  List<Map<String, dynamic>> availableBuses = [];
  bool isLoading = true;
  String connectionStatus = "Connecting...";

  @override
  void initState() {
    super.initState();
    _connectAndGetBuses();
  }

  void _connectAndGetBuses() {
    try {
      channel = WebSocketChannel.connect(Uri.parse(AppConfig.wsUrl));

      channel!.stream.listen((message) {
        final data = jsonDecode(message);
        if (data['type'] == 'buses_list') {
          setState(() {
            availableBuses = List<Map<String, dynamic>>.from(data['buses']);
            isLoading = false;
            connectionStatus = "Connected";
          });
        } else if (data['type'] == 'welcome') {
          channel!.sink.add(jsonEncode({
            'type': 'get_buses'
          }));
        }
      }, onError: (error) {
        setState(() {
          isLoading = false;
          connectionStatus = "Connection Error";
        });
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        connectionStatus = "Failed to Connect";
      });
    }
  }

  @override
  void dispose() {
    channel?.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Select Bus"),
        backgroundColor: Colors.deepPurple,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF6D5DF6),
              Color(0xFF46C2FF)
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: Colors.white),
                    const SizedBox(height: 20),
                    Text(connectionStatus, style: const TextStyle(color: Colors.white, fontSize: 16)),
                  ],
                ),
              )
            : availableBuses.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.directions_bus_filled, size: 80, color: Colors.white70),
                        SizedBox(height: 20),
                        Text("No buses available", style: TextStyle(color: Colors.white, fontSize: 20)),
                        Text("Ask your driver to start the app", style: TextStyle(color: Colors.white70, fontSize: 16)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: availableBuses.length,
                    itemBuilder: (context, index) {
                      final bus = availableBuses[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          elevation: 8,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: const CircleAvatar(
                              backgroundColor: Colors.deepPurple,
                              child: Icon(Icons.directions_bus, color: Colors.white),
                            ),
                            title: Text(
                              bus['busName'] ?? 'Unknown Bus',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Driver: ${bus['driverName'] ?? 'Unknown'}"),
                                Text("Bus ID: ${bus['busId'] ?? 'Unknown'}"),
                                Text("Last seen: ${_formatTime(bus['lastSeen'])}"),
                              ],
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PassengerMapScreen(selectedBusId: bus['busId']),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }

  String _formatTime(String? timestamp) {
    if (timestamp == null) return 'Unknown';
    try {
      final time = DateTime.parse(timestamp);
      final now = DateTime.now();
      final diff = now.difference(time);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      return '${diff.inHours}h ago';
    } catch (e) {
      return 'Unknown';
    }
  }
}
