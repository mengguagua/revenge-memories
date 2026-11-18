// Native 16px-map chest, authored for Revenge Memories using PixelFX.
import { hex } from '../../core/index.js';
export const meta={name:'Map chest states',desc:'Closed and raised-lid native map chest.',size:[16,24],origin:[8,24],duration:1,loop:false,fps:2,bg:'ground',options:{}};
const c=['#1e1919','#473225','#6c4630','#96633b','#bd8a4b','#dfb66c','#f1dca4','#312426'].map(hex);
export function draw(p,t){
 const open=t>=.5;
 p.line(-6,-1,5,-1,c[0],1);p.line(-5,0,4,0,c[0],1);
 // Shared front box and corner bands. Ground anchor never changes.
 p.rect(-7,-9,14,8,c[0]);p.rect(-6,-8,12,6,c[2]);
 p.line(-5,-7,4,-7,c[3]);p.line(-5,-5,4,-5,c[1]);p.line(-5,-3,4,-3,c[3]);
 p.rect(-6,-8,2,6,c[4]);p.rect(4,-8,2,6,c[3]);
 p.line(-6,-2,5,-2,c[5]);p.line(-7,-9,6,-9,c[5]);
 p.rect(-1,-7,2,3,c[0]);p.rect(-1,-7,2,2,c[5]);p.dot(0,-6,c[1]);
 if(!open){
  p.rect(-6,-14,12,5,c[0]);p.rect(-5,-15,10,1,c[0]);
  p.rect(-5,-14,10,5,c[3]);p.line(-4,-14,3,-14,c[5]);
  p.line(-5,-12,4,-12,c[4]);p.line(-5,-10,4,-10,c[2]);
  p.rect(-5,-14,2,5,c[5]);p.rect(3,-14,2,5,c[4]);
  p.line(-7,-9,6,-9,c[6]);
 }else{
  // Hinged lid is behind the black opening. Large dark interior reads empty.
  p.rect(-6,-21,12,10,c[0]);p.rect(-5,-20,10,8,c[4]);
  p.rect(-4,-19,8,6,c[1]);p.rect(-3,-18,6,4,c[2]);
  p.line(-5,-20,4,-20,c[6]);p.line(-5,-12,4,-12,c[3]);
  p.rect(-7,-11,14,3,c[0]);p.line(-6,-11,5,-11,c[4]);
  p.line(-5,-10,4,-10,c[7]);p.line(-6,-8,5,-8,c[5]);
 }
}
