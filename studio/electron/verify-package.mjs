import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import {listPackage,statFile,extractFile,getRawHeader} from '@electron/asar';
const dir=path.resolve(process.argv[2] || 'release/win-unpacked');
const archive=path.join(dir,'resources/app.asar');
let checked=0;
for(const entry of listPackage(archive)){
 const name=entry.replace(/^[/\\]+/,'');
 const stat=statFile(archive,name);
 if(!stat.integrity || stat.unpacked)continue;
 const bytes=extractFile(archive,name);
 const actual=crypto.createHash('sha256').update(bytes).digest('hex');
 if(actual!==stat.integrity.hash)throw Error('Corrupt packaged file: '+name);
 checked++;
}
JSON.parse(extractFile(archive,'package.json').toString());
const headerHash=crypto.createHash('sha256').update(getRawHeader(archive).headerString).digest('hex');
if(!fs.readFileSync(path.join(dir,'Adaptive UAV Studio.exe')).includes(Buffer.from(headerHash)))throw Error('Executable/header identity mismatch');
console.log(JSON.stringify({verifiedFiles:checked,headerHash,valid:true}));
