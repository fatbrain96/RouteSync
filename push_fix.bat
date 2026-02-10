@echo off
echo Pushing port fix to GitHub...

git add WebSocket/server.js
git commit -m "Fix: Remove HTTP server causing port conflict on Render"
git push

echo Done! Render will auto-redeploy in 1-2 minutes.
pause