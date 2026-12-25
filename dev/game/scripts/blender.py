import bpy as b,os,re
from pathlib import Path
root=Path.cwd()/'assets'
(root/"blender").mkdir(exist_ok=True)
for key in ['map','jami']:
 b.ops.wm.read_factory_settings(use_empty=True)
 b.ops.import_scene.gltf(filepath=str(root/'runtime'/(key+'.glb')))
 b.ops.object.select_all(action='DESELECT')
 b.ops.wm.save_as_mainfile(filepath=str(root/'blender'/(key+'.blend')),compress=True)
 seen=set()
 for o in list(b.context.scene.objects):
  n=re.sub('[^a-z]+','-',o.name.lower()).strip('-')
  if n in seen:continue
  seen.add(n)
  folder='interior/jami/komponen' if key=='jami' else 'eksterior/'+next((f for f,words in [('keraton','istana sayap gerbang'),('masjid','masjid menara'),('vegetasi','palem pohon taman'),('sungai','sampan dermaga titian riak'),('kampung','rumah warung balai')] if any(w in n for w in words.split())),'lingkungan')
  path=root/folder/(n+'.glb')
  path.parent.mkdir(exist_ok=True,parents=True)
  from mathutils import Vector
  pts=[o.matrix_world@Vector(p) for p in o.bound_box]
  o.location-=Vector((sum(p.x for p in pts)/8,sum(p.y for p in pts)/8,min(p.z for p in pts)))
  o.select_set(True)
  b.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_format='GLB')
  o.select_set(False)
