@echo off
echo ========================================
echo    FIXING LOCATION SERVICE ISSUES
echo ========================================

echo.
echo [1/6] Cleaning Flutter projects...
cd bus_tracking_app
call flutter clean
call flutter pub get
cd ..

cd driver_app
call flutter clean
call flutter pub get
cd ..

echo.
echo [2/6] Starting WebSocket Server...
cd WebSocket
start "WebSocket Server" cmd /k "node server.js"
cd ..

echo.
echo [3/6] Building bus_tracking_app (debug)...
cd bus_tracking_app
call flutter build apk --debug
cd ..

echo.
echo [4/6] Building driver_app (debug)...
cd driver_app
call flutter build apk --debug
cd ..

echo.
echo [5/6] Installing apps on connected device...
cd bus_tracking_app
call flutter install
cd ..

cd driver_app
call flutter install
cd ..

echo.
echo [6/6] FIXES APPLIED:
echo ✅ Added INTERNET permissions to AndroidManifest.xml
echo ✅ Created network security config files
echo ✅ Fixed deprecated location accuracy usage
echo ✅ Created WebSocket location service
echo ✅ Updated driver dashboard to use WebSocket
echo ✅ Added connection status indicators
echo.
echo 📱 Both apps should now connect to WebSocket server
echo 🌐 Server running at: ws://localhost:8080
echo 🚀 Production server: wss://routesync-edi2.onrender.com
echo.
echo Press any key to exit...
pause > nul