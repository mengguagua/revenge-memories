// Extracted DOM-independent generator from XSXB-Slash index.html.
// MIT Copyright (c) 2026 sparklecatta-lang. Original index blob SHA: 50883b7d317c08bb6e63ca4b3a34b2a1f24dcf3c.
// Generator algorithm unchanged. Pixel-space presets and export wrapper below are project-specific.
import { writeFileSync } from 'node:fs';
import { dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
let S;
function rng(seed){let a=seed>>>0||1;return()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};}
function gauss(R){let u=0,v=0;while(!u)u=R();v=R();return Math.sqrt(-2*Math.log(u))*Math.cos(6.2831853*v);}
const sm=t=>{t=Math.min(1,Math.max(0,t));return t*t*(3-2*t)};
let TEX=null,TW=1024,TH=256;
function generate(){
  const W=S.size,H=W/4;TW=W;TH=H;
  const R=rng(S.seed*2654435761+7);
  const acc=new Float32Array(W*H);
  const m=S.margin;
  const lobePh=R()*6.28,headPh=R()*6.28;
  const centres=[];for(let i=0;i<S.clusters;i++)centres.push(R());
  const algo=S.algo||'';if(algo==='double'){centres.length=0;centres.push(...(S.cent||[.3,.96]));}
  const hh=(a,b)=>{let h=Math.imul((a*374761393+b*668265263+S.seed*2246822519)|0,1274126177);h^=h>>>13;h=Math.imul(h,1597334677);h^=h>>>16;return (h>>>0)/4294967296;};
  let seg=null;
  const sw=Math.max(.5,S.width*H);                      // strand half-width (px across)
  const strand=(t,len,wpx,inten,start,slope,wob,wobF,wobP,isRim)=>{
    // t: 0 inner .. 1 outer ; drawn as a horizontal band with a pointed, fading tip
    const v0=m+(S.outerBottom?t:1-t)*(1-2*m);
    const u0=Math.floor(start*W),u1=Math.min(W-1,Math.ceil(len*W));
    for(let x=u0;x<=u1;x++){
      const u=x/W,f=(u-start)/Math.max(1e-3,len-start);
      if(f<0||f>1)continue;
      const head=sm((u-start)/S.headSoft);
      const along=Math.pow(1-f,isRim?.6:.35)*Math.pow(Math.max(0,1-u),S.tailFade*.5);
      const w=wpx*(1-S.taper*Math.pow(f,S.tipPow))+.35;
      const vc=(v0+(slope*(u-start)+wob*Math.sin(6.2831853*wobF*u+wobP))*(S.outerBottom?1:-1))*(H-1);
      let a=inten*head*along;if(seg)a*=sm((Math.sin(6.2831853*seg.f*u+seg.p)-seg.thr)/.3);if(a<=1e-4)continue;
      const y0=Math.max(0,Math.floor(vc-3*w)),y1=Math.min(H-1,Math.ceil(vc+3*w));
      for(let y=y0;y<=y1;y++){const d=(y-vc)/w;acc[y*W+x]+=a*Math.exp(-.5*d*d);}
    }
  };
  if(algo==='crescent'){   // solid band: the edge length follows the same lenIn..lenOut curve as the strands
    for(let y=0;y<H;y++){const vv=y/(H-1),t=Math.min(1,Math.max(0,((S.outerBottom?vv:1-vv)-m)/(1-2*m)));
      let len=S.lenIn+(S.lenOut-S.lenIn)*Math.pow(t,S.power);if(S.lobes>0)len+=S.lobeAmp*Math.abs(Math.sin(Math.PI*S.lobes*t+lobePh))*(1-t);
      for(let x=0;x<W;x++){const u=x/W;const a=(.5+.5*t)*sm((len-u)/.05)*sm((u-S.headStart)/S.headSoft)*Math.pow(Math.max(0,1-u),S.tailFade*.5);acc[y*W+x]+=a*1.6;}}
  }else for(let i=0;i<S.strands;i++){
    let t;
    if(R()<S.clump){t=centres[Math.floor(R()*centres.length)]+gauss(R)*.035;}else{t=R();}
    if(R()<S.outerDensity)t=1-Math.pow(1-t,2);           // push toward the outer side
    t=Math.min(1,Math.max(0,t));
    let len=S.lenIn+(S.lenOut-S.lenIn)*Math.pow(t,S.power);
    if(S.lobes>0)len+=S.lobeAmp*Math.abs(Math.sin(Math.PI*S.lobes*t+lobePh))*(1-t);
    len+=gauss(R)*S.jitter*(.4+.6*(1-t));
    len=Math.min(.97-m,Math.max(.06,len));
    const start=S.headStart+S.headWave*Math.sin(t*6.2831853*2.3+headPh)+gauss(R)*S.headWave*.35;
    const wpx=sw*Math.exp(gauss(R)*S.widthVar*.6);
    const inten=1-S.intVar*R();
    if(algo==='feather')seg={f:5+9*hh(i,1),p:6.2831853*hh(i,2),thr:S.gap??-.15};
    strand(t,len,wpx,inten,Math.max(S.headMargin,start),gauss(R)*S.drift*.15,S.wobble*(.5+R()),1+R()*2.5,R()*6.28,false);
  }
  seg=null;
  if(algo==='brush'){   // bristle rows (2-4 px) with their own brightness and dry-brush gaps along U
    let row=0,y=0;while(y<H){const bw=2+Math.floor(hh(row,3)*3),b=.3+.7*hh(row,4),f1=3+6*hh(row,5),f2=11+9*hh(row,6),p1=6.28*hh(row,7),p2=6.28*hh(row,8);
      for(let yy=y;yy<Math.min(H,y+bw);yy++)for(let x=0;x<W;x++){const u=x/W,d=.5+.3*Math.sin(6.2831853*f1*u+p1)+.2*Math.sin(6.2831853*f2*u+p2);
        acc[yy*W+x]*=b*sm((d-.25-.35*u)/.12);}
      y+=bw;row++;}
  }
  if(S.rim>0)strand(.985,S.rimLen,Math.max(.5,S.rimWidth*H*.5),S.rim,Math.max(S.headMargin,S.headStart),0,S.wobble*.3,1.3,headPh,true);
  // density -> 0..1
  for(let i=0;i<acc.length;i++)acc[i]=1-Math.exp(-S.gain*acc[i]);
  const big=blur(acc,W,H,S.bigU*W/1024,S.bigV*W/1024),small=blur(acc,W,H,S.smallU*W/1024,S.smallV*W/1024);
  const out=new Float32Array(W*H);
  for(let i=0;i<out.length;i++)out[i]=S.mix*big[i]+(1-S.mix)*small[i];
  // borders -> 0 (Clamp)
  const fm=S.margin;
  for(let y=0;y<H;y++){const fy=sm(y/H/fm)*sm((1-y/H)/fm);for(let x=0;x<W;x++){out[y*W+x]*=fy*(S.headMargin>0?sm(x/W/S.headMargin):1)*sm((1-x/W)/fm);}}
  // normalise to the 99.5th percentile
  const sample=[];for(let i=0;i<out.length;i+=7)sample.push(out[i]);sample.sort((a,b)=>a-b);
  const top=Math.max(1e-4,sample[Math.floor(sample.length*.995)]);
  for(let i=0;i<out.length;i++)out[i]=Math.min(1,out[i]/top);
  TEX=out;
}
function boxPass(src,dst,W,H,r,horiz){
  if(r<1){dst.set(src);return;}
  const n=horiz?W:H,lines=horiz?H:W,inv=1/(2*r+1);
  for(let l=0;l<lines;l++){
    const idx=i=>horiz?l*W+i:i*W+l;
    let s=0;for(let i=-r;i<=r;i++)if(i>=0&&i<n)s+=src[idx(i)];
    for(let i=0;i<n;i++){dst[idx(i)]=s*inv;const a=i-r,b=i+r+1;if(a>=0)s-=src[idx(a)];if(b<n)s+=src[idx(b)];}
  }
}
function blur(a,W,H,su,sv){
  let x=new Float32Array(a),y=new Float32Array(a.length);
  const rad=s=>Math.round((Math.sqrt(12*s*s/3+1)-1)/2);
  const ru=rad(su),rv=rad(sv);
  for(let k=0;k<3;k++){boxPass(x,y,W,H,ru,true);[x,y]=[y,x];}
  for(let k=0;k<3;k++){boxPass(x,y,W,H,rv,false);[x,y]=[y,x];}
  return x;
}

const base={seed:668801,outerBottom:0,size:128,margin:.015,strands:22,clump:.55,clusters:3,outerDensity:.44,width:.045,widthVar:.65,lenIn:.3,lenOut:.94,power:1.35,jitter:.08,lobes:2,lobeAmp:.05,headStart:0,headWave:.003,headSoft:.014,headMargin:0,taper:.72,tipPow:1.6,drift:.045,wobble:.01,intVar:.45,tailFade:.45,gain:1.5,rim:.9,rimLen:.96,rimWidth:.02,bigU:0,bigV:0,smallU:0,smallV:0,mix:0};
const presets={body:{},highlight:{seed:668803,strands:8,clump:.78,clusters:2,width:.022,lenIn:.18,lenOut:.89,rim:1.2,outerDensity:.8,gain:1.0},feather:{seed:668807,algo:'feather',strands:16,width:.04,gap:-.4,tailFade:.75},double:{seed:668809,algo:'double',cent:[.38,.93],strands:28,clump:.9,width:.025,gain:1.35}};
const textures={};
for(const [name,override] of Object.entries(presets)){S={...base,...override};generate();textures[name]={width:TW,height:TH,params:S,data:Array.from(TEX,v=>Math.round(v*255))};}
writeFileSync(dirname(fileURLToPath(import.meta.url))+'/xsxb-textures.json',JSON.stringify({generator:'XSXB-Slash original strand/crescent/feather/double generator',textures}));
console.log('Generated original XSXB native textures:',Object.keys(textures));

