const { app, BrowserWindow } = require('electron');
const path = require('path');

function createWindow() {
  const win = new BrowserWindow({
    width: 1400,
    height: 900,
    title: "Chemical Store Manager",
    webPreferences: {
      nodeIntegration: false,
      contextIsolation: true
    },
    titleBarStyle: 'default',
    autoHideMenuBar: true
  });

  // Load the web app served by the Node.js backend
  win.loadURL('http://localhost:5000');
  
  // Handle failed loading (e.g. backend not ready yet)
  win.webContents.on('did-fail-load', () => {
    console.log('Backend not ready, waiting 2 seconds...');
    setTimeout(() => {
      win.loadURL('http://localhost:5000');
    }, 2000);
  });
}

app.whenReady().then(() => {
  createWindow();

  app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0) {
      createWindow();
    }
  });
});

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') {
    app.quit();
  }
});
