const WebSocket = require('ws');

const wss = new WebSocket.Server({ port: 8080 });

console.log('🚀 WebSocket server started on ws://localhost:8080');

wss.on('connection', function connection(ws) {
  console.log('📱 New client connected');

  ws.on('message', function incoming(message) {
    try {
      const data = JSON.parse(message);
      console.log('📍 Received location data:', {
        driverId: data.id,
        latitude: data.lat,
        longitude: data.lng,
        timestamp: data.timestamp
      });
      
      // Echo back confirmation
      ws.send(JSON.stringify({
        status: 'received',
        driverId: data.id,
        timestamp: new Date().toISOString()
      }));
    } catch (error) {
      console.log('📥 Received raw message:', message.toString());
    }
  });

  ws.on('close', function() {
    console.log('📱 Client disconnected');
  });

  // Send welcome message
  ws.send(JSON.stringify({
    status: 'connected',
    message: 'WebSocket server ready to receive location data'
  }));
});

console.log('Waiting for driver app connections...');