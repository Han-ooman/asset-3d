import * as THREE from 'three'
export class Visibility {
  entries=[]
  ray=new THREE.Raycaster()
  add(root,room=0){
    root.updateWorldMatrix(true,true)
    const bounds=new THREE.Box3().setFromObject(root),pad=bounds.clone().expandByScalar(1.6)
    const meshes=[]
    root.traverse(o=>{
      if(!o.isMesh)return
      const m=o.material
      o.material=room?m.clone():new THREE.MeshLambertMaterial({color:m.color,side:THREE.DoubleSide})
      o.material.name=m.name||(/Sulur|Matahari|Tangkai|Puncak|Medali/.test(o.name)?"gold":"")
      o.material.forceSinglePass=true
      meshes.push(o)
    })
    const entry={root,meshes,bounds,pad,alpha:1,room}
    this.entries.push(entry)
    return entry
  }
  restoreExterior(){
    for(const e of this.entries){
      if(e.room!==0)continue
      e.alpha=1
      for(const m of e.meshes){
        const mat=m.material
        if(mat.transparent||!mat.depthWrite)mat.needsUpdate=true
        mat.transparent=false;mat.depthWrite=true;mat.opacity=1
      }
    }
  }
  update(camera,point,room,dt){
    const dir=camera.position.clone().sub(point).normalize()
    camera.getWorldDirection(dir).negate()
    this.ray.far=90
    const right=new THREE.Vector3(dir.z,0,-dir.x).normalize()
    const sample=point.clone(),hits=[]
    for(const e of this.entries){
      if(e.room!==room)continue
      let blocked=false
      if(e.root.visible&&e.bounds.distanceToPoint(point)<55){
        for(const [h,side] of [[1.53,0],[.85,0],[.37,0],[1,.23],[1,-.23]]){
          sample.copy(point).addScaledVector(right,side);sample.y+=h
          this.ray.set(sample,dir)
          if(!this.ray.ray.intersectsBox(e.bounds)){if(h===1.53&&e.bounds.distanceToPoint(point)>4){if(!this.ray.ray.intersectsBox(e.pad))break}continue}
          hits.length=0
          this.ray.intersectObjects(e.meshes,false,hits)
          if(hits.length){blocked=true;break}
        }
      }
      const target=blocked?.17:1
      if(e.alpha===target)continue
      e.alpha=THREE.MathUtils.damp(e.alpha,target,blocked?22:12,dt||.016)
      if(Math.abs(e.alpha-target)<.005)e.alpha=target
      for(const m of e.meshes){
        const mat=m.material,fade=e.alpha<1
        if(mat.transparent!==fade){
          mat.transparent=fade;mat.depthWrite=!fade;mat.needsUpdate=true
        }
        mat.opacity=e.alpha
      }
    }
  }
}
export const obstacle=/^(Balai|Rumah|Gerbang|Istana|Sayap|Masjid|Menara|Serambi|Tenda|Pohon|Palem|Tiang|Warung)/
