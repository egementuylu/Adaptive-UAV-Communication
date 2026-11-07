import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
const root=path.resolve('..'), out=path.resolve('desktop-resources');
fs.mkdirSync(out,{recursive:true});
for(const name of ['src','experiments','tests','config','scripts','evidence','docs','legacy','simulink','startupProject.m','PARAMETER_REGISTRY.csv','SOURCE_REGISTRY.csv']) fs.cpSync(path.join(root,name),path.join(out,name),{recursive:true});
for(const name of ['matlab','public','validation','dist']) fs.cpSync(name,path.join(out,'studio',name),{recursive:true});
fs.writeFileSync(path.join(out,'BUILD_SHA'),execFileSync('git',['-c','safe.directory='+root,'rev-parse','HEAD'],{encoding:'utf8'}));
