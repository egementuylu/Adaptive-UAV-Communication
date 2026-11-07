const { app, BrowserWindow, session, dialog } = require('electron');
const path = require('node:path');
const fs = require('node:fs');
if (app.isPackaged) {
  const configPath = path.join(path.dirname(process.execPath), 'studio.config.json');
  if (fs.existsSync(configPath)) {
    const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));
    if (typeof config.dataDirectory !== 'string' || !path.isAbsolute(config.dataDirectory)) throw Error('dataDirectory must be an absolute local path');
    fs.mkdirSync(config.dataDirectory, {recursive:true});
    app.setPath('userData', config.dataDirectory);
    app.setPath('sessionData', config.dataDirectory);
  }
}
if (process.env.STUDIO_LIFECYCLE_OUTPUT) require('./lifecycle-check.cjs').install();
let shutdown = () => {};
const locked = app.requestSingleInstanceLock();
if (!locked) app.quit();
app.on('second-instance', () => { const win=BrowserWindow.getAllWindows()[0]; if(win){win.show();win.focus();} });
if (locked) app.whenReady().then(async () => {
  const workspace = app.isPackaged ? path.join(process.resourcesPath, 'workspace') : path.resolve(__dirname, '../..');
  process.env.STUDIO_REPO = workspace;
  process.env.STUDIO_RUNTIME = path.join(app.getPath('userData'), 'runs');
  process.env.STUDIO_PORT = '0';
  if (app.isPackaged) process.env.STUDIO_BUILD_SHA = fs.readFileSync(path.join(workspace, 'BUILD_SHA'), 'utf8').trim();
  const api = await import('../server/index.mjs');
  shutdown = api.shutdown;
  await new Promise(resolve => api.server.listening ? resolve() : api.server.once('listening', resolve));
  const origin = 'http://127.0.0.1:' + api.server.address().port;
  session.defaultSession.setPermissionRequestHandler((_wc, _permission, callback) => callback(false));
  session.defaultSession.webRequest.onBeforeRequest((details, callback) => callback({cancel: !details.url.startsWith(origin + '/') && !details.url.startsWith('blob:' + origin + '/') && !details.url.startsWith('data:')}));
  const win = new BrowserWindow({width:1600,height:1000,minWidth:1100,minHeight:720,backgroundColor:'#191c1b',autoHideMenuBar:true,show:true,webPreferences:{contextIsolation:true,nodeIntegration:false,sandbox:true,webSecurity:true}});
  win.webContents.setWindowOpenHandler(() => ({action:'deny'}));
  win.webContents.on('will-navigate', (event, url) => { if (!url.startsWith(origin + '/')) event.preventDefault(); });
  session.defaultSession.on('will-download', event => event.preventDefault());
  win.once('ready-to-show', () => win.show());
  await win.loadURL(origin);
  win.show();
  win.focus();
  if (process.env.STUDIO_SMOKE_OUTPUT) {
    const out = process.env.STUDIO_SMOKE_OUTPUT;
    fs.mkdirSync(out, {recursive:true});
    await new Promise(resolve => setTimeout(resolve, 6000));
    await win.webContents.executeJavaScript('document.activeElement?.blur()');
    const probe = await win.webContents.executeJavaScript('({title:document.title,text:document.body.innerText,buttons:[...document.querySelectorAll("nav button")].map(b=>b.innerText),node:typeof require})');
    fs.writeFileSync(path.join(out,'desktop-smoke.json'),JSON.stringify({packaged:app.isPackaged,origin,...probe},null,2));
    fs.writeFileSync(path.join(out,'flight.png'),(await win.webContents.capturePage()).toPNG());
    await win.webContents.executeJavaScript('[...document.querySelectorAll("nav button")].find(b=>/Run history/i.test(b.innerText))?.click()');
    await new Promise(resolve=>setTimeout(resolve,1500));
    fs.writeFileSync(path.join(out,'history.png'),(await win.webContents.capturePage()).toPNG());
    await win.webContents.executeJavaScript('[...document.querySelectorAll("button")].find(b=>b.innerText==="Play frames")?.click()');
    await new Promise(resolve=>setTimeout(resolve,300));
    const framePlayback=await win.webContents.executeJavaScript('document.querySelector("input[type=range]")?.value');
    await win.webContents.executeJavaScript('[...document.querySelectorAll("button")].find(b=>b.innerText==="Pause frames")?.click()');
    fs.writeFileSync(path.join(out,'playback.json'),JSON.stringify({framePlayback},null,2));
    await win.webContents.executeJavaScript('[...document.querySelectorAll("nav button")].find(b=>/Test explorer/i.test(b.innerText))?.click()');
    await new Promise(resolve=>setTimeout(resolve,1000));
    fs.writeFileSync(path.join(out,'tests.png'),(await win.webContents.capturePage()).toPNG());
  }
}).catch(error => { console.error(error); if(process.env.STUDIO_SMOKE_OUTPUT){fs.mkdirSync(process.env.STUDIO_SMOKE_OUTPUT,{recursive:true});fs.writeFileSync(path.join(process.env.STUDIO_SMOKE_OUTPUT,'startup-error.txt'),error.stack || error.message);} dialog.showErrorBox('Studio startup failed', error.message); app.quit(); });
app.on('before-quit', () => shutdown());
app.on('window-all-closed', () => app.quit());
