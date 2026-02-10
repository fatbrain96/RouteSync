# RouteSync WebSocket Server

Enhanced WebSocket server for real-time bus tracking with multi-bus support.

## Features

- ✅ Multiple bus tracking
- ✅ Real-time location broadcasting  
- ✅ Passenger subscription system
- ✅ Bus discovery
- ✅ Automatic cleanup of inactive buses
- ✅ Health check endpoint

## Local Development

```bash
cd WebSocket
npm install
npm start
```

Server will run on `ws://localhost:8080`

## Free Deployment Options

### 1. Railway (Recommended)
1. Go to [railway.app](https://railway.app/)
2. Connect your GitHub repo
3. Select the `WebSocket` folder
4. Deploy automatically

### 2. Render
1. Go to [render.com](https://render.com/)
2. Create new Web Service
3. Connect your GitHub repo
4. Set build command: `npm install`
5. Set start command: `npm start`

### 3. Cyclic
1. Go to [cyclic.sh](https://cyclic.sh/)
2. Connect GitHub repo
3. Auto-deploy

## Message Types

### Driver Location Update
```json
{
  "type": "driver_location",
  "busId": "bus_001",
  "busName": "Route 42",
  "driverName": "John Doe",
  "lat": 20.5937,
  "lng": 78.9629,
  "timestamp": "2024-01-01T12:00:00Z"
}
```

### Passenger Subscribe
```json
{
  "type": "passenger_subscribe",
  "busId": "bus_001",
  "passengerId": "passenger_123"
}
```

### Get Available Buses
```json
{
  "type": "get_buses"
}
```

## Health Check

Visit `http://your-server-url:port/health` to check server status.

## Configuration

Update the WebSocket URL in your Flutter apps:
- Development: `ws://localhost:8080`
- Production: `ws://your-deployed-url`