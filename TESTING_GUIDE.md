# 📱 Testing Guide - USB Debugging Setup

## ✅ All Issues Fixed!

### Fixed Issues:
- ✅ Test file imports corrected
- ✅ Bus selection page import paths fixed  
- ✅ Home screen parameter issues resolved
- ✅ IP configuration updated for USB debugging (10.0.46.137:8080)
- ✅ All const constructor warnings addressed

## 🚀 How to Test with USB Debugging

### Step 1: Start WebSocket Server
```bash
# Open terminal in WebSocket folder
cd WebSocket
node server.js
```
**Expected Output:**
```
🚀 Enhanced WebSocket Server running on port 8080
📍 Server URL: ws://localhost:8080
🌐 HTTP health check available at http://localhost:8081/health
```

### Step 2: Enable USB Debugging on Phone
1. Go to **Settings > About Phone**
2. Tap **Build Number** 7 times to enable Developer Options
3. Go to **Settings > Developer Options**
4. Enable **USB Debugging**
5. Connect phone to computer via USB
6. Allow USB debugging when prompted

### Step 3: Run Driver App
```bash
# Open new terminal
cd driver_app
flutter clean
flutter pub get
flutter run
```

**What to expect:**
- App should show "Route 42 - Driver" 
- Connection status should show "Connected" (green wifi icon)
- "Send Location" button should be enabled
- Location should update every 5 seconds

### Step 4: Run Passenger App  
```bash
# Open another terminal
cd bus_tracking_app
flutter clean
flutter pub get
flutter run
```

**What to expect:**
- Landing page with "RouteSync" title
- "Select Bus" button should work
- Should show available buses (Route 42)
- Map should show both bus and passenger locations

## 🧪 Testing Checklist

### WebSocket Server Tests:
- [ ] Server starts without errors
- [ ] Health check works: `http://localhost:8081/health`
- [ ] Shows "Active Buses: 0" initially

### Driver App Tests:
- [ ] App launches successfully
- [ ] Shows "Route 42 - Driver" in title
- [ ] Connection status shows "Connected" 
- [ ] Location permission granted
- [ ] "Send Location" button works
- [ ] Location updates every 5 seconds
- [ ] Server console shows location updates

### Passenger App Tests:
- [ ] App launches successfully  
- [ ] "Select Bus" shows available buses
- [ ] Can select "Route 42" bus
- [ ] Map loads with passenger location (blue marker)
- [ ] Bus location appears (red bus icon)
- [ ] Real-time updates work
- [ ] Connection status shows "Live"

### Real-time Communication Tests:
- [ ] Driver location updates appear on passenger map
- [ ] Multiple passengers can track same bus
- [ ] Connection indicators work properly
- [ ] Apps reconnect after network interruption

## 🐛 Troubleshooting

### "Connection Failed" Issues:
1. **Check IP Address**: Ensure both apps use `10.0.46.137:8080`
2. **Firewall**: Windows may block port 8080
   - Go to Windows Defender Firewall
   - Allow Node.js through firewall
3. **Network**: Ensure phone and computer on same WiFi network

### Location Permission Issues:
1. **Android**: Settings > Apps > [App Name] > Permissions > Location > Allow
2. **Test on real device**: Emulator location may not work properly

### Build Issues:
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run
```

### WebSocket Server Issues:
```bash
# If port 8080 is busy, kill process:
netstat -ano | findstr :8080
taskkill /PID [PID_NUMBER] /F

# Restart server
node server.js
```

## 📊 Success Indicators

### Server Console Should Show:
```
📱 New client connected
📍 Received location data: Route 42 at 20.5937, 78.9629
🚌 Bus Update: Route 42 (bus_001) at 20.5937, 78.9629
👤 Passenger subscribed to bus: bus_001
```

### Driver App Should Show:
- ✅ "Connected" status (green)
- ✅ Current coordinates displayed
- ✅ "Route 42 - Driver" title
- ✅ Location updates every 5 seconds

### Passenger App Should Show:
- ✅ "Live" status (green) 
- ✅ Bus list with "Route 42"
- ✅ Map with both markers
- ✅ Real-time location updates

## 🎯 Expected Behavior

1. **Start Server** → Server runs on port 8080
2. **Start Driver App** → Connects and sends location every 5s
3. **Start Passenger App** → Shows available buses
4. **Select Bus** → Real-time tracking begins
5. **Move Phone (Driver)** → Passenger sees live updates

## 📱 Device Requirements

- **Android 6.0+** or **iOS 10.0+**
- **Location Services** enabled
- **USB Debugging** enabled (Android)
- **Same WiFi Network** as computer

The system is now ready for testing! 🚀