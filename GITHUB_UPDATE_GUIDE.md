# 📤 GitHub Repository Update Guide

## Option 1: Using GitHub Desktop (Easiest)

### Step 1: Install GitHub Desktop
1. Download from [desktop.github.com](https://desktop.github.com)
2. Install and sign in with your GitHub account

### Step 2: Clone/Open Repository
1. **File > Clone Repository** (if not cloned yet)
2. **OR File > Add Local Repository** (if already exists)
3. Select your `SIH` folder: `G:\Projects\SIH`

### Step 3: Commit Changes
1. You'll see all changed files in the left panel
2. **Check all files** you want to upload
3. **Summary**: "Phase 1 Complete - Enhanced WebSocket System"
4. **Description**: 
   ```
   - Enhanced WebSocket server with multi-bus support
   - Updated driver app with connection status
   - Updated passenger app with bus selection
   - Fixed all build issues
   - Added deployment configurations
   ```
5. **Click "Commit to main"**

### Step 4: Push to GitHub
1. **Click "Push origin"** button
2. Wait for upload to complete

## Option 2: Using Command Line

### Step 1: Install Git
Download from [git-scm.com](https://git-scm.com/download/windows)

### Step 2: Open Command Prompt in Project Folder
```bash
cd G:\Projects\SIH
```

### Step 3: Initialize Git (if needed)
```bash
git init
git remote add origin https://github.com/YOUR_USERNAME/YOUR_REPO_NAME.git
```

### Step 4: Add All Changes
```bash
git add .
```

### Step 5: Commit Changes
```bash
git commit -m "Phase 1 Complete - Enhanced WebSocket System

- Enhanced WebSocket server with multi-bus support
- Updated driver app with connection status  
- Updated passenger app with bus selection
- Fixed all build issues
- Added deployment configurations"
```

### Step 6: Push to GitHub
```bash
git push -u origin main
```

## Option 3: Using VS Code (If you have it)

### Step 1: Open Folder in VS Code
1. **File > Open Folder**
2. Select `G:\Projects\SIH`

### Step 2: Source Control
1. **Click Source Control icon** (left sidebar)
2. **Initialize Repository** (if needed)
3. **Stage all changes** (+ button)
4. **Write commit message**: "Phase 1 Complete - Enhanced WebSocket System"
5. **Commit** (✓ button)
6. **Push** (... menu > Push)

## 📋 Files That Changed

Make sure these files are included:

### WebSocket Server:
- `WebSocket/server.js` ✅ Enhanced server
- `WebSocket/package.json` ✅ Updated
- `WebSocket/README.md` ✅ Documentation
- `WebSocket/config.js` ✅ Configuration
- `WebSocket/render.yaml` ✅ Deployment config

### Driver App:
- `driver_app/lib/main.dart` ✅ Enhanced with WebSocket
- `driver_app/lib/config.dart` ✅ IP configuration
- `driver_app/android/app/build.gradle.kts` ✅ Fixed Java version

### Passenger App:
- `bus_tracking_app/lib/main.dart` ✅ New landing page
- `bus_tracking_app/lib/config.dart` ✅ IP configuration
- `bus_tracking_app/lib/screens/bus_selection_page.dart` ✅ New feature
- `bus_tracking_app/lib/screens/passenger/passenger_map_screen.dart` ✅ Enhanced
- `bus_tracking_app/lib/screens/passenger/chatbot_screen.dart` ✅ Updated
- `bus_tracking_app/android/app/build.gradle.kts` ✅ Fixed Java version

### Documentation:
- `DEPLOYMENT_GUIDE.md` ✅ Complete guide
- `TESTING_GUIDE.md` ✅ Testing instructions
- `QUICK_FIX.md` ✅ Build fixes

## 🚀 After GitHub Update

Once uploaded, you can:

1. **Deploy to Render**:
   - Go to [render.com](https://render.com)
   - Connect your GitHub repo
   - Create Web Service
   - Root Directory: `WebSocket`
   - Build: `npm install`
   - Start: `npm start`

2. **Update App Configurations**:
   - Replace `10.0.46.137:8080` with your Render URL
   - In both `config.dart` files

## 🎯 Next Steps

After deployment:
1. ✅ Test with deployed WebSocket server
2. ✅ Start Phase 2 - Driver Login System
3. ✅ Enhanced bus management features

Choose the option that works best for you! GitHub Desktop is usually the easiest for beginners.