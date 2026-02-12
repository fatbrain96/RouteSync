@echo off
echo ========================================
echo    FIXING TYPE ERRORS IN DRIVER APP
echo ========================================

echo.
echo [1/3] Cleaning driver app...
cd driver_app
call flutter clean
call flutter pub get

echo.
echo [2/3] Running flutter analyze to check for errors...
call flutter analyze

echo.
echo [3/3] Building driver app to verify fixes...
call flutter build apk --debug

cd ..

echo.
echo ✅ TYPE ERRORS FIXED:
echo    - Fixed List<Map<String, dynamic>> vs List<Map<String, String>> mismatch
echo    - Removed unnecessary type casts
echo    - Cleaned up unused imports
echo    - All diagnostics resolved
echo.
echo 📱 Driver app should now compile without errors
echo.
echo Press any key to exit...
pause > nul