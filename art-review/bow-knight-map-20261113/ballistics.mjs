// One continuous arrow group. Screen y is downward; g is a constant shared by all arrows.
export const TIMING={duration:2.60,release:.48,impact:1.78,status:1.90,recovered:2.42,fxEnd:2.48};
export const START={x:58,y:93},GRAVITY=280;
export const ENDS=[[166,100],[166,84],[182,100],[166,116],[150,100]];
export const FLIGHT=TIMING.impact-TIMING.release;
export function trajectory(index,time){
 const [ex,ey]=ENDS[index],t=Math.max(0,Math.min(FLIGHT,time-TIMING.release));
 const vx=(ex-START.x)/FLIGHT,vy0=(ey-START.y-.5*GRAVITY*FLIGHT*FLIGHT)/FLIGHT,vy=vy0+GRAVITY*t;
 const x=START.x+vx*t,y=START.y+vy0*t+.5*GRAVITY*t*t;
 return {x,y,vx,vy,angle:Math.atan2(vy,vx),apexTime:TIMING.release-vy0/GRAVITY,visible:time>=TIMING.release&&time<TIMING.impact};
}
export function trajectorySet(time){return ENDS.map((_,i)=>trajectory(i,time));}

export function fxFrame(time){const elapsed=time-TIMING.release;return elapsed<0||time>=TIMING.fxEnd?null:Math.min(120,Math.floor((elapsed+1e-9)*60));}
