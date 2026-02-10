import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'config.dart';
import 'screens/bus_selection_page.dart';
import 'screens/passenger/chatbot_screen.dart';
import 'screens/passenger/passenger_map_screen.dart';

void main() {
  runApp(const RouteSyncPassenger());
}

class RouteSyncPassenger extends StatelessWidget {
  const RouteSyncPassenger({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RouteSync Passenger',
      theme: ThemeData(fontFamily: 'Montserrat', primarySwatch: Colors.blue),
      debugShowCheckedModeBanner: false,
      home: const LandingPage(),
    );
  }
}

// ----------------- LANDING PAGE -----------------
class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
    _animation = Tween<double>(begin: -20, end: 20).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildButton(String text, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 28),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
            colors: [
              Color(0xFF6D5DF6),
              Color(0xFF46C2FF)
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 12, offset: const Offset(0, 6)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 26),
            const SizedBox(width: 12),
            Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF1A2A6C),
              Color(0xFFb21f1f),
              Color(0xFFfdbb2d)
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: _animation,
                builder: (context, child) {
                  return Transform.translate(offset: Offset(_animation.value, 0), child: child);
                },
                child: const Icon(Icons.directions_bus, size: 120, color: Colors.white),
              ),
              const SizedBox(height: 20),
              const Text("RouteSync", style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white)),
              const SizedBox(height: 8),
              const Text("Track your bus in real-time", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: Colors.white70)),
              const SizedBox(height: 60),
              _buildButton("Select Bus", Icons.directions_bus, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const BusSelectionPage()));
              }),
              _buildButton("Chat with Assistant", Icons.chat, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatbotScreen()));
              }),
              _buildButton("View Map", Icons.map, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PassengerMapScreen()));
              }),
            ],
          ),
        ),
      ),
    );
  }
}
