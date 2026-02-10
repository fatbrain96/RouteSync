@echo off
echo Fixing Gradle cache corruption...

echo Step 1: Cleaning Flutter projects...
cd driver_app
call flutter clean
cd ..

cd bus_tracking_app  
call flutter clean
cd ..

echo Step 2: Clearing Gradle caches...
rmdir /s /q "%USERPROFILE%\.gradle\caches" 2>nul
rmdir /s /q "driver_app\build" 2>nul
rmdir /s /q "driver_app\android\.gradle" 2>nul
rmdir /s /q "bus_tracking_app\build" 2>nul
rmdir /s /q "bus_tracking_app\android\.gradle" 2>nul

echo Step 3: Getting dependencies...
cd driver_app
call flutter pub get
cd ..

cd bus_tracking_app
call flutter pub get
cd ..

echo Done! Try running flutter run again.
pause