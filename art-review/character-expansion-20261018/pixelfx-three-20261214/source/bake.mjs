// node source/bake.mjs [--refs]. No rendering in the game directory.
import {copyFileSync,writeFileSync,mkdirSync} from 'node:fs'
import {join} from 'node:path'
import {fileURLToPath} from 'node:url'
import {lib,toolkit,trials,shortBeams,moduleFor} from './effects.mjs'
const {createFrame,clearFrame,createFx,composite} = await lib('src/core/index.js')
const {encodePNG} = await lib('tools/lib/png.mjs')
const short=process.argv.includes('--short-beams')
const root=short?process.argv[process.argv.indexOf('--short-beams')+1]:fileURLToPath(new URL('..',import.meta.url))
if(!short)for(const f of ['LICENSE','NOTICE.md'])copyFileSync(join(toolkit,f),join(root,'source',f))
for(const f of ['effects','media','qa'])mkdirSync(join(root,f),{recursive:true})
const manifest={plans:{},effects:{}}
const sizes=[]
const W=256,H=128
const frame=createFrame(W,H)
for(const trial of short?shortBeams:trials){
  const fx=createFx(moduleFor(trial)), layers=manifest.plans[trial.id]=[]
  const planes={back:[],front:[]}
  for(let i=trial.from;i<trial.to;i++){
    for(const layer in planes){
      fx.draw(clearFrame(frame),layer)
      const rgba=Buffer.alloc(W*H*4)
      composite(frame,rgba)
      planes[layer].push(rgba)
    }
    // Keep an unscaled, 40px native detail of each actual effect for the tab.
    const [when,x,y]={wind:[-6,96,78],stone:[-9,132,64],sun:[-17,88,46]}[trial.key]??[]
    if(i===when){
      const data=Buffer.alloc(W*H*4),icon=Buffer.alloc(40*40*4)
      fx.draw(clearFrame(frame))
      composite(frame,data)
      for(let v=0;v<40;v++)data.copy(icon,v*160,((v+y)*W+x)*4,((v+y)*W+x+40)*4)
      const bytes=encodePNG(40,40,icon),name=trial.key+'.png'
      writeFileSync(join(root,'media',name),bytes)
      sizes.push(['../media/'+name,40,40,bytes.length])
    }
    fx.update(1/60)
  }
  for(const [layer,frames] of Object.entries(planes)){
    // Tight bounds per layer keep empty pixels out of the runtime texture cache.
    let x=W,y=H,x1=0,y1=0,first=frames.length,last=0
    for(const [i,data] of frames.entries()){
      for(let j=3;j<data.length;j+=4){
        if(!data[j])continue
        const a=(j>>2)%W,b=Math.floor(j/4/W)
        x=Math.min(x,a);y=Math.min(y,b);x1=Math.max(a+1,x1);y1=Math.max(b+1,y1)
        first=Math.min(i,first);last=Math.max(i,last)
      }
    }
    if(last<first)continue
    const w=x1-x,h=y1-y,key='triad-'+trial.key+'-'+layer,columns=5,cells=25,paths=[]
    const n=last-first+1
    const graphic={size:[w,h],pivot:[0,0],fps:60,frames:n,columns,cells,paths,loop:false}
    for(let start=first;start<=last;start+=cells){
      const count=Math.min(cells,last-start+1),sw=w*columns,sh=h*Math.ceil(count/columns)
      const sheet=Buffer.alloc(sw*sh*4)
      for(let i=0;i<count;i++){
        const f=frames[start+i],base=Math.floor(i/columns)*h*sw+(i%columns)*w
        for(let v=0;v<h;v++){
          const from=((v+y)*W+x)*4
          f.copy(sheet,4*(base+v*sw),from,from+4*w)
        }
      }
      const name=key+'-'+paths.length+'.png',bytes=encodePNG(sw,sh,sheet)
      writeFileSync(join(root,'effects',name),bytes)
      paths.push(name)
      sizes.push([name,sw,sh,bytes.length])
    }
    manifest.effects[key]=graphic
    layers.push({effect:key,layer,start:(trial.from+first)/60,end:(trial.from+last+1)/60,at:[x,y]})
    console.log(key,n,w,h,paths.length)
  }
}
writeFileSync(join(root,'effects/manifest.json'),JSON.stringify(manifest,null,2))
writeFileSync(join(root,'qa/atlas.tsv'),['atlas\twidth\theight\tbytes',...sizes.map(r=>r.join('\t'))].join('\n')+'\n')
if(process.argv.includes('--refs')){
  const {renderFrames,renderAct,loadEffect} = await lib('tools/lib/fxlib.mjs')
  const dir=process.argv[process.argv.indexOf('--refs')+1]
  // Author's modules with their own options, actor, ground, seed and frame rate.
  const refs={}
  for(const {key,ref} of [...trials,{key:'reap',ref:'melee/scythe-reap'},{key:'corona',ref:'holy/sunburst'}]){
    const mod=await loadEffect(ref),r=mod.mod.act ? renderAct(mod) : renderFrames(mod)
    refs[key]={ref,name:mod.meta.name,w:r.w,h:r.h,n:r.n,fps:r.fps,loop:mod.meta.loop,
      hit:r.frames.findIndex(f=>f.frozen)}
    writeFileSync(join(dir,key+'.rgba'),Buffer.concat(r.frames.map(f=>Buffer.from(f.color))))
  }
  writeFileSync(join(dir,'refs.json'),JSON.stringify(refs))
}
