const { contextBridge, ipcRenderer } = require('electron');
contextBridge.exposeInMainWorld('titanium', {
  readLogs: () => ipcRenderer.invoke('logs:read'),
  addLog: (entry) => ipcRenderer.invoke('logs:add', entry),
  clearLogs: () => ipcRenderer.invoke('logs:clear'),
  readSettings: () => ipcRenderer.invoke('settings:read'),
  saveSettings: (settings) => ipcRenderer.invoke('settings:save', settings),
  minimizeWindow: () => ipcRenderer.send('window:minimize'),
  toggleMaximizeWindow: () => ipcRenderer.send('window:toggle-maximize'),
  closeWindow: () => ipcRenderer.send('window:close')
});
