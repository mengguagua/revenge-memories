// Night crossing. Independent of the effect; the tide reacts to the live colour and light buffers.
import {hex, mix, createFrame, painterFor, composite, rand, TAU, clamp, smooth, rgb, red, blue, green} from './core/index.js';
const {floor,round,max,min,abs,sin,cos,pow,sqrt,PI}=Math,W=256,H=128;
const ramp=(...c)=>c.map(v=>hex('#'+v));
const sea=ramp('0a1127','111c38','16264a','26345b','344471','475481','5b6291','966998','d98987','ffc898');
const land=ramp('070e20','0e1730','172142','202d55','313666','384674','534f79','60507a');
const warm=ramp('553754','93566c','d18378','ffbd82','fff3d2');
const pixel=(p,x,y,c)=>p.px(x,y,c);
let base;
function cove(){
  const f=createFrame(W,H),p=painterFor(f);
  // Hand-layered sky bands with sparse one-pixel cloud breaks.
  const sky=ramp('070e25','101a36','1b2b4d','344168','635580','916889','bd777f','e6927a');
  const stops=[0,28,48,59,66,71,75,80];
  for(let y=0;y<=80;y++){
    let k=0;while(k<6&&y>=stops[k+1])k++;
    const color=mix(sky[k],sky[k+1],round((y-stops[k])*5/(stops[k+1]-stops[k]))/5);
    p.rect(0,y,W,1,color);
  }
  for(let j=0;j<26;j++){
    const x=rand(j,3)*306-19,y=36+rand(9,j)*40,w=5+rand(4,j)**2*33,r=sin(j*41);
    const col=mix(land[4],sea[7],clamp((y-42)/40)),a=.10+.25*(j%3)/2;
    for(let k=0;k<w;k++){
      const h=max(1,round((sin(k/w*PI)*3+sin(k/7+r*2)*1.7+sin(k/3+r*5)*.6)*w/29));
      for(let l=0;l<h;l++)p.blend(x+k,y-l+round(k*.046),col,a);
      if(y>58&&k>w*.38&&k<w*.91)p.blend(x+k,y+1+round(k*.046),warm[3],a*.44);
    }
  }
  // Cliff profiles and a loop of light at the far point.
  const ridge=(nodes,c,k)=>{
    for(let i=1;i<nodes.length;i++){
      const a=nodes[i-1],b=nodes[i];
      for(let x=a[0];x<b[0];x++){
        let y=round(a[1]+(b[1]-a[1])*(x-a[0])/(b[0]-a[0])+(rand(k,floor(x/2))-.5)*2.3+(rand(k,x+157)-.5)*1.3);
        p.rect(x,y,1,86-y,c);
        if(k===3&&rand(x,12)>.4)p.px(x,y,land[5])
      }
    }
  };
  ridge([[0,73],[28,70],[39,72],[48,68],[58,73],[79,77],[90,75],[99,71],[105,72],[114,69],[122,74],[136,75],[145,79],[154,76],[169,72],[181,74],[190,71],[202,74],[219,65],[238,69],[256,66]],land[7],5);
  ridge([[0,63],[16,67],[33,70],[42,68],[56,74],[65,76],[81,77],[90,80],[109,78],[119,79],[130,82],[143,84],[160,80],[171,77],[179,77],[194,72],[206,71],[219,67],[236,65],[256,61]],land[5],6);
  ridge([[0,55],[16,57],[24,63],[35,71],[44,72],[55,78],[81,84],[124,84],[159,84],[193,79],[204,75],[215,74],[220,66],[227,66],[237,58],[245,60],[256,56]],land[3],3);
  // A sail and one inhabited lighthouse give the animal scale.
  p.poly([[225,67],[228,43],[231,43],[234,66]],land[1]);p.poly([[226,65],[228,45],[229,45],[229,64]],land[6]);
  p.rect(226,43,7,2,land[0]);p.rect(227,39,5,4,land[1]);p.rect(228,40,3,3,warm[3]);
  p.line(226,39,232,39,land[0]);p.poly([[226,39],[229,35],[233,39]],land[1]);p.line(229,34,229,38,land[1]);
  p.rect(230,48,1,2,warm[2]);p.rect(228,55,1,2,warm[1]);p.glow(229,41,10,warm[3],.55);
  for(let i=0;i<8;i++){
    const x=212+i*5,y=72-round(i*1.4+rand(3,i)*4);
    p.rect(x,y,5,4,land[2]);p.poly([[x-1,y],[x+2,y-3],[x+6,y]],land[1]);
    p.rect(x+1,y+1,rand(8,i)>.58?2:1,1,warm[i%3+1])
  }
  for(let i=0;i<12;i++){
    const x=7+floor(rand(i,7)*49),y=61+floor(x*.31)+floor(rand(12,i)*3);p.rect(x,y,2,1,warm[i%3+1]);
  }
  p.rect(0,83,W,1,sea[4]);
  // Far water catches a warm afterglow. Foreground bands are progressively wider.
  for(let y=84;y<H;y++){
    const k=(y-84)/44;
    p.rect(0,y,W,1,mix(sea[4],sea[0],min(1,pow(k,.57)*1.05)));
    for(let j=0;j<19;j++){
      let w=1+floor(rand(y,j)*10),x=floor(rand(y+7,j)*W),a=rand(y,j,36);
      const c=mix(sea[2],sea[6],rand(y,j,50));
      for(let l=0;l<w;l++)p.blend(x+l,y,c,a*(.36-.27*k));
    }
  }
  for(let y=0;y<13;y++){
    let w=round(18*(1-y/16)*rand(24,y)),x=135+rand(25,y)*11;
    for(let j=0;j<w*2;j++)p.blend(x+j-w,84+y,sea[y%2?7:8],.53*(1-y/13));
  }
  // Split planes on the rocky edges, never a repeating tile on the horizon.
  function shore(side){
    const pt=(x,y)=>[side?256-x:x,y];
    const plane=(nodes,c)=>p.poly(nodes.map(v=>pt(...v)),c);
    plane([[0,79],[6,80],[12,85],[13,92],[20,92],[23,98],[29,100],[31,106],[25,107],[28,111],[36,114],[43,127],[0,128]],land[0]);
    plane([[0,79],[6,80],[12,85],[13,92],[20,92],[22,96],[17,95],[12,94],[9,90],[3,90]],land[2]);
    plane([[9,96],[16,93],[20,94],[21,98],[27,100],[15,102],[7,101]],land[1]);
    plane([[0,107],[15,107],[21,110],[29,111],[35,117],[31,117],[24,114],[11,112]],land[2]);
    plane([[0,116],[11,114],[19,115],[23,120],[32,120],[43,128],[0,128]],land[1]);
    for(let i=0;i<14;i++){
      const x=rand(i,21)*24,y=113+x*.38,h=4+rand(33,i)*9;
      p.line(...pt(x,y),...pt(x+4*rand(i,8)-3,y-h),land[0]);
      p.line(...pt(x,y-3),...pt(x+3,y-h*.83),land[0])
    }
  }
  shore(false);shore(true);
  for(let i=0;i<6;i++){
    const x=46+i*34+rand(i,3)*9,y=91+rand(i,34)*32,w=1+round(rand(i,67)*7);
    p.poly([[x-w,y],[x-w*.5,y-2],[x+1,y-3],[x+w,y]],land[1]);p.line(x-w*.5,y-2,x+1,y-3,land[3])
  }
  let data=composite(f,new Uint8ClampedArray(W*H*4),sea[0]);return new Uint32Array(data.buffer)
}
export function seascape(t){
  if(!base)base=cove();
  const f=createFrame(W,H),p=painterFor(f);f.color.set(base);
  for(let j=0;j<96;j++){
    const x=floor(rand(j,85)*256),y=floor(rand(j,13)*64);
    const a=(.56+.36*cos(2*PI*t/3.2*(1+j%2)+j))*rand(j,37);
    p.blend(x,y,sea[6],a);if(j%13===0){p.glow(x+.5,y+.5,3,sea[6],a*.85);p.blend(x,y,warm[4],a*.75)}
  }
  for(let i=0;i<190;i++){
    let k=rand(i,551),v=rand(i,70),time=t/3.2*TAU+i*42;
    let x=rand(i,1)*256+sin(time)*(1+3*k),y=84+floor(k*k*43),len=1+floor(rand(i,3)*6);
    if((x<31||x>225)&&y>95)continue;
    const c=abs(x-227)<8?warm[3]:sea[v>.68?6:4];
    for(let j=0;j<len;j++)p.blend(x+j,y,c,(.19+.15*cos(time))*(1-.5*k));
  }
  p.glow(229,41,8, warm[2],.24+.18*sin(t*TAU/3.2));
  return new Uint32Array(composite(f,new Uint8ClampedArray(W*H*4),base).buffer);
}
export function reflect(f,time){
  // Reflected only on ripples, and only below the horizon.
  for(let y=107;y<127;y++){
    let depth=y-106;
    for(let x=13;x<244;x++){
      let dx=floor(2*sin(y*5+time*6)+3*sin(y*2+x*.125-time*8));
      const i=(105-depth*3)*W+x+dx,ii=y*W+x;
      const v=f.light[i],s=f.color[i];
      if(!(v&0xffffff)&&!s)continue;
      let a=(1-depth/21)*(.36+.16*sin(4*y+x*.09+time*12));
      if(s&&(f.color[ii]>>>24)<100)f.color[ii]=((a*190)<<24)|(s&0xffffff);
      const r=f.light[ii];f.light[ii]=rgb(min(255,red(r)+red(v)*a),min(255,green(r)+green(v)*a),min(255,blue(r)+blue(v)*a));
    }
  }
}
