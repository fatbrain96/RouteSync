@echo off
echo ========================================
echo    PHASE 2 DRIVER APP ENHANCEMENT
echo ========================================

echo.
echo [1/5] Cleaning and updating dependencies...
cd driver_app
call flutter clean
call flutter pub get
cd ..

echo.
echo [2/5] Removing driver option from passenger app...
cd bus_tracking_app
call flutter clean
call flutter pub get
cd ..

echo.
echo [3/5] Building enhanced driver app...
cd driver_app
call flutter build apk --debug
cd ..

echo.
echo [4/5] Building updated passenger app...
cd bus_tracking_app
call flutter build apk --debug
cd ..

echo.
echo [5/5] Installing updated apps...
cd driver_app
call flutter install
cd ..

cd bus_tracking_app
call flutter install
cd ..

echo.
echo ========================================
echo         PHASE 2 ENHANCEMENTS COMPLETE
echo ========================================
echo.
echo ✅ PASSENGER APP CHANGES:
echo    - Removed "I'm a Driver" option
echo    - Clean passenger-only interface
echo    - Focused on bus tracking features
echo.
echo ✅ DRIVER APP ENHANCEMENTS:
echo    - Professional login system
echo    - Driver authentication with demo credentials
echo    - Enhanced dashboard with driver/bus info
echo    - Improved tracking controls (Start/Stop)
echo    - Real-time connection status
echo    - Location update counter
echo    - Automatic session management
echo    - Logout functionality
echo.
echo 🔐 DEMO LOGIN CREDENTIALS:
echo    Driver ID: driver001 | Password: driver123 | Route: City Center - Airport
echo    Driver ID: driver002 | Password: driver456 | Route: University - Tech Park  
echo    Driver ID: driver003 | Password: driver789 | Route: Hospital - Mall
echo.
echo 📱 FEATURES ADDED:
echo    - Auto-login (remembers last session)
echo    - Professional UI with animations
echo    - Enhanced location tracking
echo    - Better error handling
echo    - Improved WebSocket connectivity
echo.
echo Press any key to exit...
pause > nul