import {jobs,tmp,store,frame} from './frames.mjs';
import {compose} from './composite.mjs';
import {execFileSync} from 'node:child_process';
const [idx,...times]=process.argv.slice(2).map(Number),j=jobs[idx],files=[];
for(let n of times){
 const image=compose(j,n),name=tmp+'cool/c'+idx+'-'+n+'.png';
 store(name,j.width*4,j.height*4,image);files.push(name)
}
if(files.length>1)execFileSync('magick',['montage','-font','/System/Library/Fonts/Helvetica.ttc',...files,'-geometry',j.width*2+'x'+j.height*2+'+2+2','-tile','3x','-background','#0a1024',tmp+'cool/m'+idx+'.png'])
