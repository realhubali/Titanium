# Titanium — desktop UI starter

This is the first-stage Electron interface for Titanium. It includes a dark dashboard, Activity Log, Settings and About pages. Activity events and settings are saved locally using Electron's app data folder.

**Important:** this is currently a UI preview. Start/Stop and the four switches do not control the Idle Mafia game yet. The emergency-stop key is saved as a preference but is not registered as a system-wide hotkey yet. We will connect these to the existing AutoHotkey routines in the next stage.

## Requirements
- Windows 10/11
- Node.js LTS (includes npm)
- Visual Studio Code

## Run it
1. Extract this folder somewhere convenient, e.g. `C:\Users\YourName\Documents\TitaniumProject`.
2. Open Visual Studio Code.
3. Choose **File → Open Folder...** and select `TitaniumProject`.
4. In VS Code choose **Terminal → New Terminal**.
5. Run:
   ```powershell
   npm install
   npm start
   ```

The first `npm install` needs an internet connection. After it completes, `npm start` opens Titanium.

## Project layout
- `electron/main.js` — desktop window and local data storage
- `electron/preload.js` — safe bridge between UI and Electron
- `ui/index.html` — page structure
- `ui/styles.css` — visual theme and layout
- `ui/app.js` — navigation, preview controls, metrics and logs
- `automation/` — place for the existing AutoHotkey files during integration
