// Grade only animated light and paint, never the photographed map or combat UI.
// [chroma, emissive energy, terrain shade, local white balance RGB]
const grades={
 hunapu_base:[.72,.79,.32, .95,1,1],
 hunapu_advanced:[.74,.68,.34, .98,.99,1],
 hunapu_bow:[.78,.83,.32, .97,1,1],
 eileen_base:[.54,.55,.29, 1,.98,.98],
 eileen_advanced:[.55,.53,.31, 1,.985,.97],
 healer:[.66,.70,.32, .96,1,1],
 saint:[.64,.65,.30, 1,.99,.97],
 bastion:[.62,.69,.30, .97,.98,1],
 cross_rain:[.71,.76,.33, .96,1,1]
};
export const shadeOf=j=>grades[j.key][2];
const tables=new Map();
export function grade(j,f){
 const [s,glow,,r,g,b]=grades[j.key];
 let table=tables.get(j.key);
 if(!table){table=new Map();tables.set(j.key,table)}
 const cv=(v,k)=>{
  let R=v&255,G=v>>8&255,B=v>>16&255;
  const lum=(R*.24+G*.64+B*.12)*(1-s);
  return ((v&0xff000000)|Math.round((lum+R*s)*k*r)|(Math.round((lum+G*s)*k*g)<<8)|(Math.round((lum+B*s)*k*b)<<16))>>>0
 };
 for(let i=0;i<f.color.length;i++){
  const color=f.color[i];
  if(color){
   let value=table.get(color);
   if(value===undefined){value=cv(color,.935);table.set(color,value)}
   f.color[i]=value
  }
  if(f.light[i])f.light[i]=cv(f.light[i],glow)
 }
}
