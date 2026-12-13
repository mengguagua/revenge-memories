// Replay only the release and impact excerpt. All runs are read from the existing
// critical cinema programs, with the same actor/target and common reviewed hit FX.
const fs=require('node:fs'),path=require('node:path'),z=require('node:zlib');
const root=path.resolve(__dirname,'../../../../actual');
const load=p=>fs.readFileSync(path.join(root,p.replace('res://','')));
const d=require(path.join(root,'data/critical_cinema.json')),fx=require(path.join(root,'data/battle_fx.json'));
const art=require(path.join(root,'data/animation_runtime/reviewed.json')).metadata.battle['6_enemy'];
const rel=p=>path.relative(__dirname,path.join(root,p.slice(6)));
const body=load(art.path),img=require('pngjs').PNG.sync.read(body);
const [w,h]=art.frame_size,n=art.sequences.idle[0],x0=n%art.columns*w,y0=Math.floor(n/art.columns)*h;
let left=w,top=h,right=0,bottom=0;
for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(img.data[4*((y+y0)*img.width+x0+x)+3]){
  left=Math.min(left,x);right=Math.max(right,x+1);top=Math.min(top,y);bottom=Math.max(bottom,y+1);
}
const target=[x0+left,y0+top,right-left,bottom-top];
const images={field:rel(d.backgrounds.plains),target:rel(art.path)};
const versions=[];
for(const key of ['hunapu-bow','hunapu-bow-advanced']){
  const v=d.cases[key],movie=JSON.parse(z.gunzipSync(load(v.program)));
  const cue=fx.cinema[key].layers[0],bank=fx.effects[cue.effect],ref='hit-'+key;
  images[ref]=rel(bank.paths[0]);
  const frames=[],from=Math.ceil((v.hit-1.14)*movie.fps),to=Math.ceil((v.hit+.53)*movie.fps);
  for(let t=from;t<=to;t++){
    const out=[];
    for(const a of movie.frames[t]){
      if(a[0]===1){
        const src=d.images[a[1]].source;
        if(src.includes('impact-'))continue;
        images[a[1]]=rel(d.images[a[1]].path);
        out.push([...a,+src.startsWith('Cinematic label:')]);
      }else out.push(a);
    }
    frames.push(out);
  }
  versions.push({key,from,to,frames,fps:movie.fps,hit:v.hit,release:Math.ceil((v.hit-.65)*movie.fps),cue,ref,bank,scale:1/fx.cinema[key].density});
}
fs.writeFileSync(path.join(__dirname,'frames.js'),'const cinema='+JSON.stringify({target,images,versions})+';\n');
