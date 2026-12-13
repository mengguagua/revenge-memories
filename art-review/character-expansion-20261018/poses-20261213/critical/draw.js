'use strict';
function drawBowReview(canvas,after,v,frame,icons){
 const g=canvas.getContext('2d');g.imageSmoothingEnabled=false;
 const t=frame/v.fps,pan=t>3.8&&t<v.hit?-(t-3.8)*12:0;
 g.drawImage(icons.field,(640-640/1.05)/2+pan,(360-360/1.05)/2,640/1.05,360/1.05,0,0,640,360);
 g.save();g.translate(640,0);g.scale(-1,1);
 for(const [i,op] of v.frames[frame-v.from].entries()){
   if(op[0]===0){
     const [,x,y,w,h,c]=op;
     if(i>0&&(!after||t>=v.hit)&&((y>=39&&y<316)||(w>=628&&h>=345)))continue;
     g.fillStyle='#'+(c>>>0).toString(16).padStart(8,'0');g.fillRect(x,y,w,h);
   }else if(op[0]===1){
     const [,id,x,y,w,h,u,z,a,b,flip,alpha,label]=op;
     g.save();g.globalAlpha=alpha;if(label)g.setTransform(1,0,0,1,0,0);
     if(flip){g.translate(2*x+w,0);g.scale(-1,1)}
     g.drawImage(icons[id],u,z,a,b,x,y,w,h);g.restore();
   }else if(op[0]===2){
     const [,x,y,alpha]=op,[u,z,w,h]=cinema.target,s=Math.min(139/h,166/w);
     g.save();g.globalAlpha=alpha;g.drawImage(icons.target,u,z,w,h,x-w*s/2,y-h*s,w*s,h*s);g.restore();
   }
 }
 const cue=v.cue,bank=v.bank,age=t-v.hit-cue.start,idx=Math.floor(age*bank.fps+.00001);
 if(idx>=0&&idx<bank.frames){
   const [w,h]=bank.size,[px,py]=bank.pivot,[x,y]=cue.at,scale=v.scale;
   g.beginPath();g.rect(0,40,640,280);g.clip();
   g.drawImage(icons[v.ref],idx%bank.columns*w,Math.floor(idx/bank.columns)*h,w,h,Math.round(x)-px*scale,Math.round(y)-py*scale,w*scale,h*scale)
 }
 g.restore();
}
