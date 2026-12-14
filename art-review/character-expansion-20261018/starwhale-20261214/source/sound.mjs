// Original, seed-locked score and water foley. Pitched partials, a glissando,
// four bands of turbulent noise, and droplets with rising resonances.
export function soundtrack(sr=48000){
 const length=Math.round(sr*3.20),buf=[new Float32Array(length),new Float32Array(length)];
 const TAU=2*Math.PI,{sin,cos,pow,exp,min,max,sqrt}=Math;
 let seed=6241;function rand(){seed=(Math.imul(1664525,seed)+1013904223)>>>0;return seed/4294967296}
 function voice(start,dur,pan,sample){
   const l=sqrt(.5-.5*pan),r=sqrt(.5+.5*pan),off=Math.round(start*sr);
   for(let i=0;i<dur*sr&&i+off<length;i++){
     const t=i/sr,u=i/(sr*dur),a=sample(t,u)*min(1,i/(.002*sr),(1-u)*12);
     buf[0][i+off]+=a*l;buf[1][i+off]+=a*r
   }
 }
 function bell(at,hz,amp,d,pan){
   for(const [f,k,h] of [[1,1,4.4],[2.002,.31,6.2],[2.97,.13,8.2],[4.18,.13,13.5],[5.51,.07,18]]){
    const phase=TAU*rand();
    voice(at,d,pan,(t,u)=>amp*k*exp(-h*u)*min(1,t*119)*sin(TAU*hz*f*t+phase));
   }
 }
 function surf(at,d,amp,lo,hi,pan,attack,shape,fall=0){
   let under=0,over=0;
   const a=1-exp(-TAU*lo/sr),b=1-exp(-TAU*hi/sr);
   voice(at,d,pan,(t,u)=>{
     const noise=2*rand()-1;
     under+=(noise-under)*a;over+=(noise-over)*b*(1-u*fall);
     return (over-under)*amp*min(1,pow(t/attack,1.45))*exp(-shape*max(0,u-attack/d))*(.9+.1*sin(26*t));
   })
 }
 function droplet(at,hz,amp,pan,d){
   voice(at,d,pan,(t,u)=>amp*exp(-u*7)*sin(TAU*hz*t*(1+u*.32)));
 }
 function thump(at,hz,amp,d,pan){
   voice(at,d,pan,(t,u)=>amp*min(1,t*173)*exp(-6*u)*sin(TAU*(hz*t+2.8*(1-exp(-45*t)))));
 }
 // A glass-like note falls into the pool. Three resonances share an open fifth.
 bell(.025,659.25,.087,.71,-.54);bell(.106,987.77,.048,.79,-.21);bell(.195,1318.5,.032,.63,-.49);
 surf(.04,.52,.19,90,700,-.39,.29,6);
 thump(.396,73,.35,.56,-.36);
 for(let b=0;b<2;b++){
   const pan=b?.02:-.7;
   surf(.383+b*.012,.89,.4,55,890,pan,.028,4,.74);
   surf(.41+b*.021,.65,.184,800,5400,pan,.111,5,.78)
 }
 // Voiced low moan, a slight rise through the apex, dropping as the back turns.
 for(let j=0;j<5;j++){
   let phase=0;const amp=[.143,.049,.033,.018,.009][j];
   voice(.325,1.47,-.38+.19*j,(t,u)=>{
     const pitch=141+98*sin(u*Math.PI*.91)-64*u*u+2.7*sin(t*8.1)+1.6*sin(21*t);
     phase+=TAU*pitch*(j+1+.002*j)/sr;
     return amp*pow(sin(u*Math.PI),1.4)*(.80+.20*cos(t*5))*sin(phase+sin(phase*.5)*.2)
   })
 }
 for(const [j,h] of [329.63,493.88,659.25,987.77,1479.98].entries())bell(.67+.093*j,h,.036-j*.004,.94,-.18+j*.13);
 surf(1.04,.72,.29,90,1230,.26,.594,14);surf(1.26,.52,.097,1000,6200,.5,.38,13);
 // The only hard accent sits exactly on the frame where the nose touches the tide.
 thump(1.7,49,.82,.82,.13);thump(1.705,103,.29,.31,.24);
 for(let b=0;b<2;b++){
   let pan=b?.76:-.24;
   surf(1.70,.87,.91,48,780,pan,.008,5.8,.68);
   surf(1.70,.78,.48,720,7080,pan,.012,7.7,.82);
   surf(1.77,1.27,.41,260,2650,pan,.116,4.9,.61);
   surf(1.92,1.16,.13,2100,7300,pan,.16,4.3,.72)
 }
 for(let i=0;i<103;i++){
   const first=i<28;
   droplet((first?.49:1.795)+rand()*(first?.67:1.19),400+rand()**1.5*1580,.008+.028*rand(),(first?-.38:.28)+rand()*.96-.48,.03+rand()*.096)
 }
 bell(1.71,493.88,.085,1.3,.45);bell(1.794,739.99,.061,1.28,.25);bell(2.043,987.77,.038,1.02,.11);bell(2.41,1479.98,.027,.73,.43);
 for(let j=0;j<2;j++)for(let i=0;i<length;i++){
   const ch=buf[j],get=d=>i>=d?ch[i-d]:0;
   const x=ch[i]+.19*get(3512+j*982)+.123*get(6187-j*790)+.063*get(10128+j*792);
   ch[i]=Math.tanh(1.36*x)*.85*min(1,(length-i)/(.14*sr));
 }
 return buf;
}
