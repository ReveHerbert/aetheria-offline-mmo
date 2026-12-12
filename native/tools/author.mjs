// Bake original modeled figures and architecture into engine-neutral geometry.
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import {createRequire} from 'node:module';
import {fileURLToPath} from 'node:url';
const root=fileURLToPath(new URL('../../',import.meta.url));
const require=createRequire(import.meta.url);
const T=require(path.join(root,'source/vendor/three.min.js'));
const source=name=>fs.readFileSync(path.join(root,name==='instances'?'source':'native/tools/models',name+'.js'),'utf8');
const out=path.join(root,'work/native-bake');fs.mkdirSync(out,{recursive:true});
const context=vm.createContext({THREE:T,TAU:Math.PI*2,W:1586,H:992,images:{dragonseal:{}},run:{site:-1},clamp:(v,a,b)=>Math.max(a,Math.min(v,b))});
vm.runInContext(['sanctuary3d','belfry3d','court3d','dragon3d','belldiver3d','reefwarden3d','velis3d','wizardheads3d','wizardregalia3d','figures3d','instances'].map(source).join('\n'),context);
const only = new Set((process.argv.find(arg=>arg.startsWith('--only='))?.slice(7)??'').split(',').filter(Boolean));
if(!only.size)fs.writeFileSync(path.join(root,'native/assets/expeditions.json'),JSON.stringify(vm.runInContext('voyages',context)));
const encode=array=>Buffer.from(array.buffer,array.byteOffset,array.byteLength).toString('base64');
const round=v=>Math.round(v*100000)/100000;
const vec=v=>v.toArray().map(round);
function groundFallenFigure(figure){
 const pivot=figure.userData.fallPivot;
 pivot.quaternion.setFromEuler(new T.Euler(-1.53,-.32,-.12,'XYZ'));
 const hip=new T.Vector3(0,.9,0).applyQuaternion(pivot.quaternion);
 pivot.position.set(-hip.x,0,-hip.z);
 figure.updateMatrixWorld(true);
 // Seat the actual contact vertices in the paving. Rotated bounding boxes
 // enclose empty space around the loose staff and the shoulder armor.
 const point=new T.Vector3();
 const staff=figure.userData.fallStaff,staffParts=new Set();
 staff.traverse(node=>staffParts.add(node));
 let lowest=Infinity,staffLow=Infinity;
 figure.traverse(node=>{
  if(!node.isMesh)return;
  const vertices=node.geometry.attributes.position;
  for(let i=0;i<vertices.count;i++){
   point.fromBufferAttribute(vertices,i).applyMatrix4(node.matrixWorld);
   if(staffParts.has(node))staffLow=Math.min(staffLow,point.y);
   else lowest=Math.min(lowest,point.y)
  }
 });
 const resting=staff.getWorldPosition(new T.Vector3());
 resting.y+=lowest-staffLow;
 staff.position.copy(staff.parent.worldToLocal(resting));
 pivot.position.y=(.012-lowest)/figure.scale.y
}
function serialize(name,rootNode,actor=null){
 const nodes=[],meshes=[],meshIds=new Map(),refs=[],clips={};
 function mesh(o){
  const g=o.geometry,mat=o.material,key=g.uuid+mat.uuid;
  if(meshIds.has(key))return meshIds.get(key);
  const a=g.attributes;const role=mat.userData.castBronze?'cast_bronze':mat.map?.image===context.images.dragonseal?'seal':
   mat.stencilWrite?'floor':mat.isMeshBasicMaterial?'light':actor?(actor.species||actor.mount>=0?'scales':'wool'):mat.metalness>.48?'metal':'stone';
  const rgb=mat.color?vec(mat.color):[1,1,1];
  const m={role:mat.userData.wizardSurface||mat.userData.velisSurface||role,rgb,metal:mat.metalness??0,rough:mat.roughness??.7,pos:encode(a.position.array),normal:encode(a.normal.array)};
  if(name.startsWith('wizard') && role==='wool' && a.uv1){
   m.role='wizard_regalia';
   m.vestment=actor.look;
  }
  if(name==='bellcrypt' && role==='floor')m.role='crypt_paving';
  if(a.color)m.color=encode(a.color.array);
  if(a.uv)m.uv=encode(a.uv.array);
  if(a.uv1)m.regions=encode(a.uv1.array);
  if(g.index)m.index=encode(Int32Array.from(g.index.array));
  let id=meshes.length;meshes.push(m);meshIds.set(key,id);return id
 }
 function visit(o,parent=-1){
  if(o.material?.isShaderMaterial)return; // Water is a native spatial shader.
  const id=nodes.length,n={parent,pos:vec(o.position),rot:vec(o.quaternion),size:vec(o.scale)};
  if(o.isMesh)n.mesh=mesh(o);
  if(o.isInstancedMesh){
   n.transforms=encode(o.instanceMatrix.array);
   if(o.instanceColor)n.colors=encode(o.instanceColor.array)
  }
  if(o.isPointLight)n.lamp={rgb:vec(o.color),energy:o.intensity,range:o.distance};
  if(actor&&rootNode.userData.breathHead?.socket===o)n.socket=true;
  nodes.push(n);refs.push(o);for(const child of o.children)visit(child,id)
 }
 visit(rootNode);
 if(actor){
  const animations=[['idle',2.4],['walk',.84],['cast',.54],['breath',1.72]];
  if(rootNode.userData.poseClip)animations.push(['gaze',2.4]);
  if(rootNode.userData.fallPose)animations.push(['fallen',.3]);
  for(const [clip,seconds] of animations){
   const tracks=refs.map(()=>[]),count=clip==='fallen'?1:clip==='gaze'?32:18;
   for(let i=0;i<=count;i++){
    const u=i/count;actor.walk=clip==='walk'?u*2:0;actor.cast=clip==='cast'?Math.sin(Math.PI*u)*.26:0;
    rootNode.userData.animate(actor,seconds*u,true);
    rootNode.userData.poseClip?.(clip,u);
    if(clip==='fallen'){
     rootNode.userData.fallPose();
     groundFallenFigure(rootNode)
    }
    rootNode.userData.breathHead?.pose(seconds*u,true,clip==='breath'?Math.sin(Math.PI*Math.min(1,u/.67)):0,clip==='breath'&&u>.67?Math.sin((u-.67)/.33*Math.PI):0);
    for(let j=0;j<refs.length;j++){const o=refs[j];tracks[j].push([...vec(o.position),...vec(o.quaternion),...vec(o.scale)])}
   }
   clips[clip]={seconds,tracks:tracks.map((keys,id)=>({id,keys})).filter(t=>refs[t.id].userData.restoreFromFall||t.keys.some(k=>k.some((v,c)=>Math.abs(v-t.keys[0][c])>.0001))||
     t.keys[0].some((v,c)=>Math.abs(v-[...nodes[t.id].pos,...nodes[t.id].rot,...nodes[t.id].size][c])>.0001))}
  }
 }
 fs.writeFileSync(path.join(out,name+'.json'),JSON.stringify({name,nodes,meshes,clips}));
}
if(!only.size||only.has('velis'))serialize('velis',context.sculptVelis(T),{species:'J'});
for(const [name,props] of [...Array.from({length:6},(_,i)=>['wizard'+i,{look:i}]),
 ...['C','J','S','D','W'].map(species=>['beast'+species,{species}]),['vaelora',{species:'D',boss:true}],
 ['belldiver',{species:'C',boss:true,bellDiver:true}],
 ...[0,1,2].map(mount=>['mount'+mount,{mount,noRider:true}])]){
 if(only.size&&!only.has(name))continue;
 context.run.site=name==='vaelora'?17:0;
 const a={look:0,mount:-1,aura:0,walk:0,seed:.5,face:1,...props};
 serialize(name,context.realmFigure(T,a,true,false,null),a)
}
for(const [name,k,final,bellcrypt=false] of [['lysmer',3,false],['belfry',0,false],['frost',1,false],['stars',2,false],['reef',4,false],['eclipse',5,false],['sanctum',5,true],['bellcrypt',4,false,true]]){
 if(only.size&&!only.has(name))continue;
 const scene=new T.Scene();scene.fog=new T.FogExp2();
 const stage=context.realmCourt(T,scene,x=>(x-793)*.024,z=>(z-496)*.024,.024);
 stage.setMap(k,{rim:150,north:x=>234+Math.abs(x-790)*.12,south:x=>811-Math.abs(x-790)*.045},final,bellcrypt);
 serialize(name,scene);
 if(name==='lysmer')fs.writeFileSync(path.join(out,'slate.rgba'),Buffer.from(stage.slate.image.data))
}
console.log('Native sources generated.');
