const WebSocket = require('ws');

const PORT = process.env.PORT || 8080;
const wss = new WebSocket.Server({ port: PORT });

// Store active buses and their data
const activeBuses = new Map();
const connectedClients = new Map();

console.log(`🚀 Enhanced WebSocket Server running on port ${PORT}`);
console.log(`📍 Server URL: ws://localhost:${PORT}`);

wss.on('connection', (ws) => {
  console.log('📱 New client connected');
  
  // Send welcome message with current active buses
  ws.send(JSON.stringify({
    type: 'welcome',
    message: 'Connected to RouteSync Server',
    activeBuses: Array.from(activeBuses.keys()),
    timestamp: new Date().toISOString()
  }));

  ws.on('message', (message) => {
    try {
      const data = JSON.parse(message);
      console.log('📥 Received:', data);

      switch(data.type) {
        case 'driver_location':
          handleDriverLocation(ws, data);
          break;
        
        case 'passenger_subscribe':
          handlePassengerSubscribe(ws, data);
          break;
        
        case 'get_buses':
          handleGetBuses(ws);
          break;
        
        default:
          // Legacy support for old format
          if (data.id && data.lat && data.lng) {
            handleDriverLocation(ws, {
              type: 'driver_location',
              busId: data.id,
              busName: data.busName || `Bus ${data.id}`,
              driverName: data.driverName || 'Unknown Driver',
              lat: data.lat,
              lng: data.lng,
              timestamp: data.timestamp || new Date().toISOString()
            });
          }
          break;
      }
    } catch (error) {
      console.log('❌ Error parsing message:', error);
      console.log('📥 Raw message:', message.toString());
    }
  });

  ws.on('close', () => {
    console.log('📱 Client disconnected');
    // Remove client from tracking
    for (let [clientId, client] of connectedClients) {
      if (client === ws) {
        connectedClients.delete(clientId);
        break;
      }
    }
  });
});

function handleDriverLocation(ws, data) {
  const { busId, busName, driverName, lat, lng, timestamp } = data;
  
  // Store/update bus data
  activeBuses.set(busId, {
    busId,
    busName: busName || `Bus ${busId}`,
    driverName: driverName || 'Unknown Driver',
    lat,
    lng,
    timestamp: timestamp || new Date().toISOString(),
    lastSeen: new Date().toISOString()
  });

  console.log(`🚌 Bus Update: ${busName} (${busId}) at ${lat.toFixed(4)}, ${lng.toFixed(4)}`);

  // Broadcast to all passengers subscribed to this bus
  const locationUpdate = {
    type: 'bus_location_update',
    busId,
    busName: busName || `Bus ${busId}`,
    driverName: driverName || 'Unknown Driver',
    lat,
    lng,
    timestamp: timestamp || new Date().toISOString()
  };

  broadcastToPassengers(busId, locationUpdate);
  
  // Send confirmation to driver
  ws.send(JSON.stringify({
    type: 'location_received',
    busId,
    status: 'success',
    timestamp: new Date().toISOString()
  }));
}

function handlePassengerSubscribe(ws, data) {
  const { busId, passengerId } = data;
  
  // Store passenger connection
  connectedClients.set(passengerId || `passenger_${Date.now()}`, {
    ws,
    type: 'passenger',
    subscribedBus: busId
  });

  console.log(`👤 Passenger subscribed to bus: ${busId}`);

  // Send current bus location if available
  if (activeBuses.has(busId)) {
    const busData = activeBuses.get(busId);
    ws.send(JSON.stringify({
      type: 'bus_location_update',
      ...busData
    }));
  } else {
    ws.send(JSON.stringify({
      type: 'bus_not_found',
      busId,
      message: `Bus ${busId} is not currently active`
    }));
  }
}

function handleGetBuses(ws) {
  const busList = Array.from(activeBuses.values()).map(bus => ({
    busId: bus.busId,
    busName: bus.busName,
    driverName: bus.driverName,
    lastSeen: bus.lastSeen
  }));

  ws.send(JSON.stringify({
    type: 'buses_list',
    buses: busList,
    count: busList.length
  }));
}

function broadcastToPassengers(busId, message) {
  connectedClients.forEach((client, clientId) => {
    if (client.type === 'passenger' && 
        client.subscribedBus === busId && 
        client.ws.readyState === WebSocket.OPEN) {
      client.ws.send(JSON.stringify(message));
    }
  });
}

// Clean up inactive buses every 5 minutes
setInterval(() => {
  const now = new Date();
  const fiveMinutesAgo = new Date(now.getTime() - 5 * 60 * 1000);
  
  activeBuses.forEach((bus, busId) => {
    const lastSeen = new Date(bus.lastSeen);
    if (lastSeen < fiveMinutesAgo) {
      console.log(`🗑️ Removing inactive bus: ${bus.busName} (${busId})`);
      activeBuses.delete(busId);
    }
  });
}, 5 * 60 * 1000);

// Health check endpoint for deployment
const http = require('http');
const server = http.createServer((req, res) => {
  if (req.url === '/health') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({
      status: 'healthy',
      activeBuses: activeBuses.size,
      connectedClients: connectedClients.size,
      uptime: process.uptime()
    }));
  } else {
    res.writeHead(200, { 'Content-Type': 'text/html' });
    res.end(`
      <h1>RouteSync WebSocket Server</h1>
      <p>Server is running on port ${PORT}</p>
      <p>Active Buses: ${activeBuses.size}</p>
      <p>Connected Clients: ${connectedClients.size}</p>
      <p>WebSocket URL: ws://localhost:${PORT}</p>
    `);
  }
});

// Start HTTP server on PORT + 1, but only if not in production
if (process.env.NODE_ENV !== 'production') {
  server.listen(PORT + 1, () => {
    console.log(`🌐 HTTP health check available at http://localhost:${PORT + 1}/health`);
  });
}
