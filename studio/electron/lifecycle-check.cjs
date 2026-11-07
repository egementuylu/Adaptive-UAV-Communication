// Developer-only fault injection. No HTTP/IPC control surface is added.
const {app}=require('electron');
const fs=require('node:fs');
const path=require('node:path');
let installed=false;
function install(){
if(installed)return;installed=true;
const out=process.env.STUDIO_LIFECYCLE_OUTPUT;
const mode=process.env.STUDIO_LIFECYCLE_MODE;
if(!out || !['timeout','quit'].includes(mode)) throw Error('Specify isolated diagnostic output and mode');
fs.mkdirSync(out,{recursive:true});
app.setPath('userData',path.join(out,'profile'));
let base;
app.on('browser-window-created',(_event,win)=>{
 win.webContents.once('did-finish-load',async()=>{
  try {
   base=new URL(win.webContents.getURL()).origin;
   const {jobs}=await import('../server/catalog.mjs');
   if(mode==='timeout') jobs.tests.timeout=1500;
   const state=await(await fetch(base+'/api/state')).json();
   const response=await fetch(base+'/api/jobs',{method:'POST',headers:{'Content-Type':'application/json','X-Studio-Token':state.token},body:JSON.stringify({id:'tests'})});
   if(response.status!==202)throw Error(await response.text());
   const job=await response.json();
   fs.writeFileSync(path.join(out,'started.json'),JSON.stringify({mode,base,job},null,2));
   if(mode==='quit'){setTimeout(()=>app.quit(),5000);return;}
   const poll=setInterval(async()=>{
    const state=await(await fetch(base+'/api/state')).json();
    if(!state.active){clearInterval(poll);fs.writeFileSync(path.join(out,'finished.json'),JSON.stringify(state.runs.find(r=>r.runId===job.runId),null,2));app.quit();}
   },300);
  }catch(error){fs.writeFileSync(path.join(out,'error.txt'),error.stack);app.quit();}
 });
});
setTimeout(()=>app.quit(),90000).unref();
}
module.exports={install};
if(require.main===module){install();require('./main.cjs');}
