"""从当前版蕾娜源文件重新导出网页实时网格。

在预览目录中用 Blender 5.3 的后台模式运行
blender -b lena-scarf.blend --python-exit-code 1 -P export_preview.py

本脚本仅支持配套原文件的材质、对象命名、坐标范围和分组约定。
它会更新脚本旁的 lena-mesh.js，保留 .blend、原画、分件缩略图和后备环视图。
修改后的场景只留在后台进程内，请勿在正在编辑的场景中直接执行。
"""
from pathlib import Path
from collections import defaultdict
import bpy, json, gzip, base64, hashlib, numpy as np
base=Path(__file__).parent
if not bpy.app.background or not bpy.data.filepath:
 raise RuntimeError("请在 Blender 后台加载模型后运行")
out=base
s=bpy.context.scene
stream=defaultdict(list)
data={'model':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'materials':[], 'maps':{},'groups':[]}
lookup={}
def image(ix,img):
 if ix not in data['maps']:
  b=bytes(img.packed_file.data)
  data['maps'][ix]="data:image/png;base64,"+base64.b64encode(b).decode()
def material(m):
 if m.name in lookup:return lookup[m.name]
 t=m.node_tree
 emission=next((n for n in t.nodes if n.type=='EMISSION'),None)
 color=list(emission.inputs[0].default_value)[:3] if emission else list(m.diffuse_color)[:3]
 ramp=t.nodes.get('Color Ramp')
 pal=[[float(k) for k in n.color[:3]]+[float(n.position)] for n in ramp.color_ramp.elements] if ramp else [color+[0.]]
 tex=next((n.image for n in t.nodes if n.type=='TEX_IMAGE'),None)
 idx=0
 if tex is not None and tex.name!='tex0.png':
  idx=int(tex.name[3:tex.name.index('.')]);image(idx,tex)
 gloss=rim=0.
 for n in t.nodes:
  if n.type!='VALTORGB' or n==ramp:continue
  els=n.color_ramp.elements
  if abs(els[-1].position-.42)<.003:rim=els[0].color[0]
  if abs(els[0].position-.78)<.01 or abs(els[0].position-.76)<.01:gloss=els[-1].color[0]
 i=len(data['materials']);lookup[m.name]=i
 data['materials'].append({'name':m.name,'tex':idx,'s':gloss,'r':rim,'pal':pal})
 return i
# Pack independent draw batches per outfit/surface. Shared scene units are metres.
dt=np.dtype([('position','<i2',(3,)),('normal','i1',(3,)),('line','u1'),('colors','u1',(4,)),('uv','<u2',(2,))])
assert dt.itemsize==18
def getarr(info,k,dtype,size):
 r=np.empty(size*len(info),dtype=dtype)
 info.foreach_get(k,r)
 return r.reshape(-1,size)
def attrib(m,name,n):
 a=m.color_attributes.get(name)
 if a and a.domain=='POINT':
  return getarr(a.data,'color',np.float32,4)
 return None
def fetch(obj,col,grp,dg):
 ob=obj.evaluated_get(dg)
 if not len(ob.material_slots):return
 m=ob.to_mesh()
 try:
  if not len(m.loop_triangles):return
  verts=getarr(m.vertices,'co',np.float32,3)
  tri=getarr(m.loop_triangles,'vertices',np.int32,3)
  count=len(verts)
  tr=np.asarray(ob.matrix_world)
  p=verts@tr[:3,:3].T+tr[:3,3]
  norm=getarr(m.vertices,'normal',np.float32,3).astype(np.float64)@np.linalg.inv(tr[:3,:3])
  norm/=np.maximum(np.linalg.norm(norm,axis=1)[:,None],1e-7)
  parts=np.empty(len(tri),'i')
  m.loop_triangles.foreach_get('material_index',parts)
  uv=np.zeros((count,2),'f')
  if m.uv_layers.active and col==2:
   layer=m.uv_layers.active
   uv[getarr(m.loops,'vertex_index',np.int32,1).ravel()]=getarr(layer.data,'uv',np.float32,2)
  colors=np.ones((count,4),'f');colors[:,3]=0
  for name in ['Tint','Lid shade']:
   c=attrib(m,name,count)
   if c is not None:colors[:,:3]*=c[:,:3]
  tag=attrib(m,'Bridge',count)
  if tag is not None:colors[:,3]=tag[:,0]
  width=np.zeros(count,dtype='f')
  inkgroup=0
  ink=s.objects.get('勾线 · '+obj.name)
  if ink:
   width[:]=ink.modifiers[-1].strength*1000
   if obj.name=='面部与下颌':
    weight=np.asarray([i.groups[0].weight if len(i.groups) else 1. for i in m.vertices],'f')
    width*=weight*np.clip(1-colors[:,3]*3,0,1)
   if obj.name=='蕾娜 ｜ 站姿与手部':
    width*=1-.46*np.clip((p[:,2]-1.38)/.060,0.,1.)
   inkgroup={'描边 ｜ 暖褐':1,'描边 ｜ 深绛':2}.get(ink.material_slots[0].material.name,3)
  # Faceted metal stars have deliberately split face normals.
  if len(m.materials)>1 and not m.polygons[0].use_smooth:
   ids=tri.ravel()
   p=p[ids];width=width[ids];colors=colors[ids];uv=uv[ids]
   v=np.cross(p[1::3]-p[::3],p[2::3]-p[::3])
   norm=np.repeat(v/np.maximum(np.linalg.norm(v,axis=1)[:,None],1e-7),3,axis=0)
   count=len(ids)
   tri=np.arange(count,dtype=np.int32).reshape(-1,3)
  assert np.isfinite(p).all() and np.abs(p-[0,0,.85]).max()<.999
  packed=np.empty(count,dtype=dt)
  packed['position']=np.rint((p-[0,0,.85])*32767).astype('<i2')
  packed['normal']=np.rint(norm*127).astype('i1')
  packed['line']=np.clip(np.rint(width*100),0,255).astype('u1')
  packed['colors']=np.clip(np.rint(colors*[64,64,64,255]),0,255).astype('u1')
  packed['uv']=np.rint(np.clip(uv,0,1)*65535).astype('<u2')
  for idx in np.unique(parts):
   mm=ob.material_slots[idx].material
   matid=material(mm)
   if len(m.materials)==1:ids=np.arange(count);loc=tri.ravel()
   else:ids,loc=np.unique(tri[parts==idx].ravel(),return_inverse=True)
   stream[(grp,matid,inkgroup)].append((packed[ids],loc.ravel()))
 finally:ob.to_mesh_clear()
# Do not duplicate decorative ink meshes. The browser generates their outline in a back-face pass.
objs=[]
for group in bpy.data.collections:
 if not group.name[:2].isdigit():continue
 col=int(group.name[:2])
 if col>10 and col!=13:continue
 for obj in group.objects:
  if obj.type not in ('MESH','CURVE') or obj.name.startswith('勾线 · '):continue
  if obj.type=='CURVE' and col==3:
   obj.data.resolution_u=3;obj.data.bevel_resolution=1
  if obj.name.endswith('短裤裁片') or obj.name.startswith('夜蓝 ｜ 星纹'):
   for mod in obj.modifiers:
    if mod.type=='SOLIDIFY':mod.show_viewport=False
  objs.append((obj,col,col if col>4 else 0))
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
for obj,col,layer in objs:fetch(obj,col,layer,dg)
vs=[];indices=[];off=0;first=0
for (layer,m,ink),chunks in stream.items():
 n=0;bounds=[]
 for v,tri in chunks:
  indices.append(np.asarray(tri+off,dtype='<u4'));vs.append(v)
  off+=len(v);n+=len(tri);bounds.extend([int(v['position'][:,2].min()),int(v['position'][:,2].max())])
 data['groups'].append([layer,m,ink,first,n,min(bounds)/32767+.85,max(bounds)/32767+.85])
 first+=n
v=np.concatenate(vs);ix=np.concatenate(indices)
assert max(ix)<len(v) and len(ix)%3==0
data['vertexCount']=len(v);data['indexCount']=len(ix)
# Differential coding for triangle lists, then byte shuffle, then gzip.
encoded=np.diff(ix,prepend=np.uint32(0)).astype('<u4')
raw=np.frombuffer(v.tobytes(),np.uint8).reshape(-1,18).T.tobytes()+encoded.view('u1').reshape(-1,4).T.tobytes()
packed=gzip.compress(raw,compresslevel=6,mtime=0)
print('mesh',len(v),len(ix)//3,len(stream),'raw',len(raw),'compressed',len(packed),'images',list(data['maps']),flush=True)
meta=json.dumps(data,ensure_ascii=False,separators=(',',':'))
dst=out/'lena-mesh.js'
temp=dst.with_suffix('.tmp')
temp.write_text('window.lenaGeometry='+meta+';\nwindow.lenaGeometry.stream="'+base64.b64encode(packed).decode('ascii')+'";\n')
temp.replace(dst)
print('bundle',dst.stat().st_size)
