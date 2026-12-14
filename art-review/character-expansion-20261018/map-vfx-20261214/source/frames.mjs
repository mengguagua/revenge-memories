import fs from 'node:fs';
import {execFileSync} from 'node:child_process';
import {encodePNG} from '../../starwhale-20261214/source/png.mjs';
export const tmp='/private/tmp/revenge-mapfx-dec14/';
export const jobs=JSON.parse(fs.readFileSync('qa/records.json')).jobs;
export const readImage=(file)=>execFileSync('/opt/homebrew/bin/magick',[file,'-alpha','on','-depth','8','rgba:-'],{maxBuffer:16000000});
const fds=new Map();
export function frame(j,kind,i){
 const name=tmp+j.key+'-'+kind+'.rgba';
 let fd=fds.get(name);if(!fd){fd=fs.openSync(name,'r');fds.set(name,fd)}
 const buf=Buffer.alloc(j.width*j.height*64);if(fs.readSync(fd,buf,0,buf.length,i*buf.length)!==buf.length)throw Error(name+' '+i);
 return buf;
}
export function store(name,w,h,b){fs.writeFileSync(name,encodePNG(w,h,b))}
