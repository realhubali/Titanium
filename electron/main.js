const { app, BrowserWindow, ipcMain } = require('electron');
const path = require('node:path');
const fs = require('node:fs');

const dataDir = () => path.join(app.getPath('userData'), 'titanium-data');
const logFile = () => path.join(dataDir(), 'activity.json');
const settingsFile = () => path.join(dataDir(), 'settings.json');
function readJson(file, fallback) {
  try { return JSON.parse(fs.readFileSync(file, 'utf8')); } catch { return fallback; }
}
function writeJson(file, value) {
  fs.mkdirSync(dataDir(), { recursive: true });
  fs.writeFileSync(file, JSON.stringify(value, null, 2));
}

function createWindow() {
  const win = new BrowserWindow({
    width: 1450, height: 920, minWidth: 1080, minHeight: 720,
    frame: false,
    backgroundColor: '#090c11', title: 'Titanium',
    webPreferences: { preload: path.join(__dirname, 'preload.js'), contextIsolation: true, nodeIntegration: false }
  });
  win.loadFile(path.join(__dirname, '..', 'ui', 'index.html'));
}

app.whenReady().then(() => {
  ipcMain.on('window:minimize', (event) => {
    BrowserWindow.fromWebContents(event.sender)?.minimize();
  });
  ipcMain.on('window:toggle-maximize', (event) => {
    const win = BrowserWindow.fromWebContents(event.sender);
    if (!win) return;
    if (win.isMaximized()) win.unmaximize();
    else win.maximize();
  });
  ipcMain.on('window:close', (event) => {
    BrowserWindow.fromWebContents(event.sender)?.close();
  });
  ipcMain.handle('logs:read', () => readJson(logFile(), []));
  ipcMain.handle('logs:add', (_event, entry) => {
    const logs = readJson(logFile(), []);
    logs.unshift({ ...entry, id: Date.now() + Math.random(), timestamp: new Date().toISOString() });
    writeJson(logFile(), logs.slice(0, 5000));
    return logs[0];
  });
  ipcMain.handle('logs:clear', () => { writeJson(logFile(), []); return true; });
  ipcMain.handle('settings:read', () => readJson(settingsFile(), { emergencyKey: 'F12' }));
  ipcMain.handle('settings:save', (_event, settings) => { writeJson(settingsFile(), settings); return settings; });
  createWindow();
  app.on('activate', () => { if (BrowserWindow.getAllWindows().length === 0) createWindow(); });
});
app.on('window-all-closed', () => { if (process.platform !== 'darwin') app.quit(); });
