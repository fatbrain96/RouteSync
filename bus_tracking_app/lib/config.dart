class AppConfig {
  // WebSocket Configuration
  static const String wsUrl = 'wss://routesync-edi2.onrender.com'; // Your computer's IP for USB debugging

  // For production, use your deployed server:
  // static const String wsUrl = 'ws://your-railway-app.railway.app';
  // static const String wsUrl = 'ws://your-render-app.onrender.com';

  // App Configuration
  static const String appName = 'RouteSync Passenger';
  static const String version = '1.0.0';
}
