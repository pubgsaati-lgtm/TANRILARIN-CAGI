"""Resize embedded textures and set cutout foliage without changing geometry."""
from pathlib import Path
import json,struct,io
from PIL import Image
root=Path(__file__).resolve().parents[3]
p=root/'experiments/street3d/assets/trees/jacaranda_village.glb'
b=p.read_bytes();n=struct.unpack_from('<I',b,12)[0];d=json.loads(b[20:20+n]);binary=b[28+n:]
# Sparse cards retain shape; slightly broaden each complete card at village scale.
if not d.get('extras',{}).get('village_leaf_coverage'):
 import numpy as np
 binary=bytearray(binary)
 for mesh in d['meshes']:
  for prim in mesh['primitives']:
   if 'leaves' not in d['materials'][prim['material']]['name']:continue
   a=d['accessors'][prim['attributes']['POSITION']];v=d['bufferViews'][a['bufferView']]
   positions=np.ndarray((a['count'],3),dtype='<f4',buffer=binary,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',12),4))
   ia=d['accessors'][prim['indices']];iv=d['bufferViews'][ia['bufferView']]
   indices=np.frombuffer(binary,dtype={5123:'<u2',5125:'<u4'}[ia['componentType']],count=ia['count'],offset=iv.get('byteOffset',0)+ia.get('byteOffset',0)).reshape(-1,3)
   parents=list(range(len(positions)))
   def find(x):
    while parents[x]!=x:parents[x]=parents[parents[x]];x=parents[x]
    return x
   for face in indices:
    first=find(int(face[0]))
    for index in face[1:]:parents[find(int(index))]=first
   groups={}
   for i in range(len(positions)):groups.setdefault(find(i),[]).append(i)
   for group in groups.values():
    center=positions[group].mean(axis=0);positions[group]=center+(positions[group]-center)*1.8
   a['min']=positions.min(axis=0).tolist();a['max']=positions.max(axis=0).tolist()
 d.setdefault('extras',{})['village_leaf_coverage']=1.8
images={i['bufferView']:i for i in d['images']};result=bytearray()
for idx,v in enumerate(d['bufferViews']):
 data=binary[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
 if idx in images:
  im=Image.open(io.BytesIO(data));limit=1024 if 'diff' in images[idx].get('name','') else 512
  im.thumbnail((limit,limit),Image.Resampling.LANCZOS)
  buf=io.BytesIO();im.save(buf,format='PNG',optimize=True);data=buf.getvalue()
 while len(result)%4:result.append(0)
 v['byteOffset']=len(result);v['byteLength']=len(data);result.extend(data)
for m in d['materials']:
 if 'leaves' in m['name']:
  m['alphaMode']='MASK';m['alphaCutoff']=.4;m['doubleSided']=True
while len(result)%4:result.append(0)
d['buffers'][0]['byteLength']=len(result)
j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
p.write_bytes(struct.pack('<III',0x46546c67,2,28+len(j)+len(result))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(result),0x004e4942)+result)
print('Tree:',p.stat().st_size,'bytes;',sum(d['accessors'][p['indices']]['count']//3 for m in d['meshes'] for p in m['primitives']),'triangles')
