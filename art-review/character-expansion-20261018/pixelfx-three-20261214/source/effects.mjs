// Three native 256 x 128 battle effects. Positions measured in the Godot phone
// viewport. t=0 is the real contact event. The visuals have no damage callbacks.
// PixelFX (Patch, Hugo Duprez, MIT), including the Sprite Fusion based helpers.
// See LICENSE and NOTICE.md. No gallery character or backdrop in game layers.
import {homedir} from 'node:os'
import {join} from 'node:path'
import {pathToFileURL} from 'node:url'
export const toolkit=process.env.PIXELFX_ROOT || join(homedir(),'.codex/skills/pixelfx/toolkit')
export const lib=path=>import(pathToFileURL(join(toolkit,path)).href)
const {smooth,seg,bump,clamp,lerp,ramp,WHITE,Rng,TAU,sparkle,Bits,B,Particles,P} = await lib('src/core/index.js')
const {through,slash,swing,onSwing} = await lib('src/fx/melee/_lib.js')
const {drawLeaf,drawRock,stoneShape} = await lib('src/fx/nature/_lib.js')
const solar = await lib('src/fx/holy/sunburst.js')
const {sin,cos,PI}=Math
const colors=s=>ramp(s.split(' '))
const mint=colors('083749 0e666f 18a49a 4af2bf a5ffdb f4fff4')
const leaves=colors('173f37 538826 a8df43 f9ff9f')
const stone=colors('151623 302634 4c3541 674639 955e3c cb8a4b f6c574 fff2bf')
const slate=colors('121524 252439 2c2c41 46435a 66627a 958992 dcc5a7 fff4ce')
const gold=colors('502442 873751 b75538 ed8626 ffc546 ffe583 fffac5 fffffa')

// Tapered, two-tone curves; the split outline stays legible on bright ground.
function ribbon(p,xy,width,base,top,k=1,n=52) {
  if(k<.04)return
  let [x,y]=xy(0)
  for(let i=1;i<=n;i++){
    const u=i/n,[a,b]=xy(u),m=sin(PI*u)
    const w=width*m**.76
    if(w>1.1)p.beam(x,y,a,b,w,base,k)
    p.line(x,y,a,b,m>.37?top:base,k*clamp(m*5))
    x=a;y=b
  }
}
function lance(p,x,y,a,len,w,col,hot,k=1) {
  const c=cos(a),s=sin(a)
  p.tri(x-s*w,y+c*w,x+s*w,y-c*w,x+c*len,y+s*len,col,k)
  p.line(x,y,x+c*len*.78,y+s*len*.78,hot,k)
}
function glint(p,x,y,r,c,k=1){
  if(k<.06)return
  p.fade=k
  sparkle(p,x,y,r,WHITE,c,.38)
  p.fade=1
}

function wind(p,t,back){
  const fly=seg(t,-14/60,0), hit=seg(t,0,.28)
  // A small vortex climbs to the raised hand, then rolls into the cutting edge.
  if(t<-.135){
    const u=seg(t,-.9,-14/60),k=smooth(0,.23,u)*(1-smooth(-.26,-.135,t))
    const x=164-4*u,y=83+19*smooth(.64,1,u)
    const r=(6+13*sin(PI*u*.83))*k
    if(back)p.glow(x,y,27*k,mint[2],.42*k)
    for(let i=0;i<3;i++){
      if(back!==(i===1))continue
      const theta=TAU*i/3+u*8.9
      const curve=v=>{
        const a=theta+v*2.73, rad=r*(1.15-v*.52)
        return [x+rad*cos(a),y+.68*rad*sin(a)-.24*rad*cos(a)]
      }
      ribbon(p,curve,2.5*k,mint[1+i%2],mint[3+i%2],k)
      drawLeaf(p,...curve(.08),5.2,1.5,theta+1.3,theta,leaves,k)
    }
    if(!back&&k>0){
      p.glow(x,y,11*k,mint[3],.56*k)
      glint(p,x,y,2+3*u,mint[4],k)
    }
  }
  if(t>=-14/60 && t<.14){
    const x=lerp(154,72,fly)-10*hit,y=101+7*fly-4*sin(PI*fly)
    const k=1-smooth(0,.14,t),r=12+9*smooth(0,.38,fly)
    if(back){
      // Wake follows the blade's concavity and breaks apart towards the hand.
      for(let i=0;i<3;i++){
        const a=fly*6+i*2.09, len=[57,39,47][i]*smooth(0,.46,fly)*(1-.67*hit)
        const curve=u=>[x+6+u*len, y+(14-9*u)*sin(a-u*4)-u*4]
        ribbon(p,curve,i===1?3.8:2.2,mint[1],mint[i===1?4:3],k*clamp(fly*3))
        if(fly>.18)drawLeaf(p,...curve(.49+.21*i),5,1.4,a,fly*8+i,leaves,k)
      }
      for(let i=0;i<11;i++){
        const d=(i*.74+fly*1.66)%1,X=x+14+d*41,Y=y+sin(2.4*i+fly*3)*14
        p.line(X,Y,X+2+i%5,Y-1,mint[2+i%3],k*clamp(fly*4)*(1-d))
      }
    }else{
      const arc=swing({cx:x+r,cy:y-1,R:r,sy:.94,a0:1.53,dir:1,span:3.05,W:8,t0:0,sweep:.06,hold:.23,trail:.18,ramp:mint,lens:true})
      p.fade=k
      p.glow(x+6,y,22,mint[2],.42*k)
      slash(p,arc,.09+fly*.09+hit*.33)
      ribbon(p,u=>[x+9+r*(1+cos(1.8+u*2.69)),y+.76*r*sin(1.8+u*2.69)],2.2,mint[2],mint[4],k)
      p.fade=1
    }
  }
  if(t<0)return
  const x=72,y=107
  if(back){
    const k=1-smooth(.14,.49,t)
    p.glow(x,y,32,mint[2],.48*k)
    for(let j=0;j<2;j++){
      const a=t*7+j*PI,r=13+22*hit
      ribbon(p,u=>[x+r*cos(a+u*2.58),y+11*sin(a+u*2.58)+.32*r*cos(a+u*2.58)],2.3,mint[1],mint[3],k)
    }
  }else{
    const cut=through(x+2,y,3.91,1,39,1.75,.43,{t0:-.01,sweep:.115,hold:.056,trail:.265,W:7.5,hot:.18,ramp:mint})
    p.fade=1-smooth(.22,.45,t)
    slash(p,cut,t)
    p.fade=1
    // The edge peels from heel to tip as it loses pressure. Fragments stay
    // tangent to the cut, curl once and die, without a second flash.
    for(let i=0;i<24;i++){
      const a=i/24,u=seg(t,.14+.23*a,.36+.29*a)
      if(u<=0||u>=1)continue
      const [X,Y]=onSwing(cut,cut.R-1.8*(i%3),a*cut.span)
      const d=u*(7+2*(i%5)),at=v=>[X-d*(1+v*.48),Y-d*(.93+sin(u*5+i+v)*.67)]
      const k=1-smooth(.1,1,u)
      ribbon(p,at,2.4*k,mint[1],mint[3+i%2],k,10)
      p.glow(...at(.6),4,mint[2],.43*k)
    }
    if(t<.115)glint(p,x,y,8*(1-t/.12),mint[3])
    for(let j=0;j<8;j++){
      const u=seg(t,.009*j,.49+.045*j)
      if(u<=0||u>=1)continue
      const a=3.34+sin(j*6.79)*1.65+u*1.15
      const d=6+(22+(j%3)*9)*(1-(1-u)**3)
      const X=x+d*cos(a),Y=y+.72*d*sin(a)+12*u*u
      if(j%3===1)glint(p,X,Y,1.7,mint[3],1-u)
      else drawLeaf(p,X,Y,4+j%3,1.45,a+7*u,10*u+j,j%2?leaves:mint.slice(1,5),1-smooth(.58,1,u))
    }
  }
}

function rocks(){
  const rand=new Rng(781), ground=()=>123, parts=new Bits({ground})
  const ps=new Particles({seed:781,ground,sparks:['fffbd5','ffcd63','f09530','a44b21']})
  const core=stoneShape(rand,8)
  const chips=Array.from({length:9},()=>stoneShape(rand))
  let clock=-.6
  function breakApart(){
    for(let i=0;i<16;i++){
      const vel=(i%2?1:-1)*rand.range(32,100)
      parts.add({kind:B.CHUNK,x:212+rand.range(-3,4),y:107+rand.range(-5,5),vx:vel,vy:i<6?-240+21*i:rand.range(-175,38),
        s:i<6?rand.range(3.2,5.2):rand.range(1.25,2.9),va:rand.range(-16,16),g:.96,drag:1.1,
        life:rand.range(.76,.98),bounce:.43,shape:chips[i%9],ink:i%3?slate:stone})
    }
    for(let i=0;i<33;i++)ps.spawn(i%3===0?P.SPARK:P.GRIT,212,109,rand.range(-170,175),rand.range(-225,20),rand.range(.25,.59),i%2?stone[6]:slate[5],1)
    for(const s of [-1,1])for(let j=0;j<7;j++)
      ps.spawn(P.DUST,211+s*j*2,121-j%3,s*rand.range(23,64),-rand.range(7,21),rand.range(.32,.63),stone[3+j%3],rand.range(3,6),.045+j*.01)
  }
  function paint(p,t,back){
    const u=seg(t,-.30,0)
    if(t<0){
      const k=smooth(-.52,-.3,t),x=104+105*u,y=84+23*u-12.5*sin(u*PI)
      if(back){
        p.ellipse(x,124,4+8*u,1.3,slate[0],.7*k)
        p.glow(x,y,14,stone[5],.26*k)
        for(let i=0;i<13;i++){
          const v=u-i*.036
          if(v<0)continue
          const X=104+105*v-1,Y=84+23*v-12.5*sin(v*PI)
          p.disc(X+2*cos(i*8),Y+sin(i*4)*4,2+(i%4)*.75,slate[4+i%2],.47*(1-i/13))
        }
        for(let i=0;i<9;i++){
          const d=(1-k)*13+smooth(0,.65,u)*(6+(i%4)*9),a=i*2.4+t*7
          const X=x+cos(a)*((1-u)*8+d*.18)-d, Y=y+sin(a)*(10+d*.13)-d*(.21-.31*cos(u*PI))
          if(u>.07)p.line(X,Y,X-13*u,Y-(2-4*cos(PI*u))*u,slate[i%2?5:4],w=>(1-w)*.98)
          drawRock(p,X,Y,1.3+(i%3)*.82,a,chips[i],i%3?slate:stone,smooth(-.57,-.4,t))
        }
      }else if(k>0){
        // Rotating facets and the same zig-zag ore vein follow the rock's spin.
        const r=(8.9+2.4*sin(PI*u))*k,a=t*11
        drawRock(p,x,y,r,a,core,slate)
        const pt=(v,w)=>[x+r*(v*cos(a)-w*sin(a)),y+r*(v*sin(a)+w*cos(a))]
        const vein=[pt(-.55,-.52),pt(-.08,-.25),pt(-.24,.04),pt(.29,.13),pt(.44,.61)]
        p.polyline(vein,stone[2],k)
        p.polyline(vein.map(([X,Y])=>[X,Y-1]),stone[6],k)
        p.glow(x,y,7,stone[6],.14)
        if(u>.03)for(const j of [-1,1]){
          const lag=11+u*12
          p.line(x-3,y+j*8,x-lag,y+j*8-lag*(.21-.33*cos(u*PI)),slate[6],z=>1-z)
        }
      }
      return
    }
    ps.draw(p,back?'back':'front')
    const roll=seg(t,.04,.51),radius=7+33*(1-(1-roll)**3)
    if(roll>0&&roll<1){
      // Front rim continues under the boots, rear rim is occluded by the body.
      ribbon(p,v=>[211+radius*cos(v*PI),122+(back?-1:1)*4*sin(PI*v)],2.6*(1-roll),
        stone[4],roll<.45?stone[7]:stone[6],1-smooth(.22,1,roll),98)
    }
    const k=1-smooth(.065,.205,t)
    if(back&&k>0){
      p.glow(212,108,34,stone[5],.77*k)
      for(let i=0;i<11;i++)lance(p,212,108,i*TAU/11+.05,(i%3?20:30)*(.55+.56*seg(t,0,.095)),2.8*k,stone[5],stone[7],k)
    }
    if(!back){
      if(t<.09){p.circle(212,108,8*k,stone[7],k);glint(p,212,108,10*k,stone[5],k)}
      for(const b of parts.list) drawRock(p,b.x,b.y,b.s,b.a,b.shape,b.ink,clamp(b.life/.19))
      // A single ground shock, followed by settling debris.
      const j=seg(t,.045,.36)
      if(j>0&&j<1)for(const s of [-1,1]){
        ribbon(p,v=>[212+s*(6+35*j)*v,122-sin(v*PI)*8*(1-j)],2.8,stone[4],stone[6],1-j)
      }
    }
  }
  return {paint,update(dt){
    clock+=dt
    if(clock>=-1e-7&&clock-dt< -1e-7)breakApart()
    if(clock>1e-7){
      for(const b of parts.list){
        if(b.s>3 && !b.landed && b.vy>0 && b.y+b.vy*dt>=123){
          b.landed=true
          for(const s of [-1,1])ps.spawn(P.DUST,b.x,123,s*25,-15,.21,slate[5],3.2)
        }
      }
      parts.update(dt);ps.update(dt)
    }
  }}
}

function corona(p,t,back,tx=215){
  const x=108,y=66,ty=106
  const k=smooth(-.61,-.4,t)*(1-smooth(.005,.21,t)),u=seg(t,-.28333,0)
  if(back && t>=0 && t<.35){
    // Use PixelFX's actual Sunburst behind the target; the silhouette stays clear.
    p.place(tx,ty)
    p.fade=1-smooth(.06,.35,t)
    p.lightK=.68
    solar.draw(p,t*2.2,{...solar.meta.options,palette:gold,rays:6})
    p.place(0,0)
    p.fade=1;p.lightK=1
  }
  if(k>0){
    const converge=smooth(-.45,-.25,t),r=(16-6*converge+3*sin(PI*u))*k
    if(back){
      p.glow(x,y,38,gold[4],.43*k)
      for(let i=0;i<15;i++){
        const a=i*2.4+t*1.6,d=(i%4*4+26)*(1-converge)+5
        p.line(x+cos(a)*d,y+sin(a)*d,x+cos(a)*(d+5),y+sin(a)*(d+5),gold[5],k*(1-converge))
      }
    }else{
      for(let i=0;i<12;i++){
        const a=TAU*i/12+t*1.17,c=cos(a),s=sin(a)
        lance(p,x+c*(r+2),y+s*(r+2),a,(i%3?4:10)*k,i%3?.9:1.8,gold[3],gold[6],k)
      }
      p.ring(x,y,r+1,1.6,gold[4],k)
      p.ring(x,y,r-2,1,gold[6],k)
      p.glowRing(x,y,r,4,gold[3],.35*k)
      p.circle(x,y,1+5*k,gold[4],k)
      p.circle(x,y,1+3.6*k,gold[7],k)
      p.glow(x,y,14,gold[5],.53*k)
      glint(p,x,y,6+3*converge,gold[6],k)
    }
  }
  if(t>=-17/60&&t<.205){
    const power=1-smooth(.012,.205,t),angle=Math.atan2(ty-y,tx-x)
    const length=Math.hypot(tx-x,ty-y),head=length*u,tail=length*smooth(.003,.172,t)
    if(head>tail){
      p.place(x,y,false,angle)
      if(back){
        p.glowLine(tail,0,head,0,13,gold[3],.55*power)
        for(let i=0;i<12;i++){
          const v=(i*.27+u*1.5)%1,h=lerp(tail,head,v)
          const d=(i%2?-1:1)*(3+(i%5)*1.6)
          p.line(h,d,h+Math.min(6,head-h),d,gold[i%3+3],power*.92)
        }
      }else{
        const width=7.4*power*(.67+.33*u)
        for(const s of [-1,1]){
          ribbon(p,v=>[lerp(tail,head,v),s*(1-v)*(9+3*sin(v*9-u*8))],1.7,gold[3],gold[5],power)
        }
        p.beam(tail,0,head,0,width,(v,d)=>{
          const pulse=.5+.5*cos(v*20-u*17)
          return d<.33+pulse*.19?WHITE:d<.65+pulse*.13?gold[5]:pulse>.8?gold[4]:gold[2]
        },power)
        for(const s of [-1,1]){
          ribbon(p,v=>[lerp(tail,head,v),s*5.6*sin(v*10-u*8)],1.5,gold[4],gold[6],power)
        }
        if(u<1){
          lance(p,head,0,PI,Math.min(head,24),5,gold[4],WHITE)
          p.beam(Math.max(tail,head-12),0,head,0,3,WHITE)
          glint(p,head,0,5,gold[4])
        }
      }
      p.place(0,0)
    }
  }
  if(!back&&t>=0){
    const h=seg(t,0,.46),r=5+17*(1-(1-h)**3),fade=1-smooth(.09,.46,t)
    if(h<1){
      p.ring(tx,ty,r,1.45,gold[5],(v,a)=>fade*(cos(a*6+t*6)>.05?1:.3))
      p.glowRing(tx,ty,r,4,gold[4],.36*fade)
      if(t<.105)glint(p,tx,ty,11,gold[4],1-smooth(.02,.105,t))
    }
    for(let i=0;i<13;i++){
      const f=seg(t,i%4*.04,.49+i%6*.07),a=i*2.4,d=(12+i%4*6)*(1-(1-f)**3)
      if(f>0&&f<1)glint(p,tx+d*cos(a),ty+d*sin(a)*.65-30*f,1.2+i%3*.68,gold[4],bump(f,0,.98))
    }
  }
}

export const trials=[
  {key:'wind',id:'4e7caa4960c9',from:-54,to:49,make:()=>({paint:wind}),ref:'nature/leaf-storm'},
  {key:'stone',id:'aac78e3c35ec',from:-36,to:61,make:rocks,ref:'nature/boulder'},
  {key:'sun',id:'8dfde75f5769',from:-38,to:52,make:()=>({paint:corona}),ref:'arcane/arcane-beam'}
]
// At close range the target stands at 176 or 184. Both the corona at
// the beak and the star at contact must stay circular and independently fixed.
export const shortBeams=[104,112].map(span=>({
  ...trials[2],id:'sun-'+span,key:'sun-'+span,
  make:()=>({paint:(p,t,back)=>corona(p,t,back,72+span+7)})
}))
export function moduleFor(spec){
  return {meta:{duration:(spec.to-spec.from)/60,loop:false},create(){
    const model=spec.make()
    const time=t=>(Math.round(t*60)+spec.from)/60
    return {update:model.update,drawBack:(p,t)=>model.paint(p,time(t),true),draw:(p,t)=>model.paint(p,time(t),false)}
  }}
}
