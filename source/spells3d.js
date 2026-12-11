// Warnings use the exact local axes and widths of the damage calculation.
// The two bell beats have separate meshes because the safe region inverts.
function realmSpells(T,world,scale,X,Z,stencil){
 const active=new Map(),assets=new Set(),mats=new Map(),kept=new Set(),clipped=new Map();
 const factory=(g)=>{assets.add(g);return g};
 const bead=factory(new T.IcosahedronGeometry(1,1)),spire=factory(new T.OctahedronGeometry(1)),box=factory(new T.BoxGeometry()),plane=factory(new T.PlaneGeometry());
 const V=(...xyz)=>new T.Vector3(...xyz);
 const shadow=texture(64,64),c=shadow.getContext('2d'),g=c.createRadialGradient(32,32,1,32,32,32);
 g.addColorStop(0,'#000000d6');g.addColorStop(.64,'#00000047');g.addColorStop(1,'#00000000');
 c.fillStyle=g;c.fillRect(0,0,64,64);
 const shadowMat=new T.MeshBasicMaterial({map:new T.CanvasTexture(shadow),transparent:true,opacity:.91,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-1});
 function paint(c,alpha=1,additive=false){
  const k=[c,alpha,additive].join('|');
  if(!mats.has(k))mats.set(k,new T.MeshBasicMaterial({color:c,transparent:alpha<1||additive,opacity:alpha,depthWrite:alpha===1&&!additive,side:T.DoubleSide,blending:additive?T.AdditiveBlending:T.NormalBlending,toneMapped:false}));
  return mats.get(k)
 }
 function part(o,geo,mat,x=0,y=0,z=0,w=1,h=1,d=1){
  const m=new T.Mesh(geo,mat);m.position.set(x,y,z);m.scale.set(w,h,d);o.add(m);return m
 }
 function strip(o,x,z,w,d,mat,y=.037){
  const m=part(o,plane,mat,x,y,z,w,d,1);m.rotation.x=-Math.PI/2;return m
 }
 // The walkable stone stamps the stencil before transparent effects render.
 // Share the clipped materials across casts, leaving airborne light unaffected.
 function floorOnly(o){
  if(!stencil)return;
  for(const m of o.children){
   if(m===o.userData.comet)continue;
   if(!clipped.has(m.material)){
    const mat=m.material.clone();
    Object.assign(mat,{stencilWrite:true,stencilWriteMask:0,stencilRef:1,stencilFunc:T.EqualStencilFunc});
    clipped.set(m.material,mat)
   }
   m.material=clipped.get(m.material)
  }
 }
 function drop(key,o){
  o.traverse(child=>{if(child.geometry&&!assets.has(child.geometry))child.geometry.dispose()});
  o.removeFromParent();active.delete(key)
 }
 function entry(key,tag,build){
  kept.add(key);
  let o=active.get(key);
  if(o&&o.name!==tag){drop(key,o);o=null}
  if(!o){o=new T.Group();o.name=tag;build(o);active.set(key,o);world.add(o)}
  if(Number.isFinite(key.x))o.position.set(X(key.x),0,Z(key.y));
  return o
 }
 function ring(o,r1,r2,mat,y=.04){
  const m=part(o,new T.RingGeometry(Math.max(0,r1),r2,80),mat,0,y,0);
  m.rotation.x=-Math.PI/2;return m
 }
 function path(o,points,mat,r){
  const curve=new T.CatmullRomCurve3(points);
  return part(o,new T.TubeGeometry(curve,Math.max(points.length*2,6),r,4,false),mat)
 }
 function warning(h){
  const q=clamp(1-h.life/h.max,0,1),r=h.r*scale;
  const edge=paint(0xfd9177,.91),ink=paint(0x95302a,.243),line=paint(0xffcc98,.84,true);
  const frost=h.type==='hoarfrost',breath=h.type==='breath'||frost;
  const o=entry(h,h.type+(h.inner||0),node=>{
   if(h.type==='tide'){
    const gap=h.gap*scale;
    for(const dir of [-1,1]){
     const x=dir*(gap+16);
     strip(node,x,0,32,r*2,ink);
     strip(node,x,h.dir*r,32,.089,edge,.063);
     for(let i=0;i<48;i++){
      const n=dir*(gap+.144+i*.63);
      part(node,spire,paint(i%3?0x9dcadf:0x7695c1,.65),n,.193,.165*Math.sin(i),.205,.39+.29*Math.sin(i*15),.425)
     }
     strip(node,dir*gap,0,.058,45,line,.065)
    }
   }else if(breath){
    const from=dragonBreath.start*scale,to=h.length*scale,mid=(from+to)/2;
    node.rotation.y=-h.t;
    strip(node,mid,0,to-from,r*2,frost?paint(0x71a1ce,.27):ink);
    for(const sign of [-1,1]){
     strip(node,mid,sign*r,to-from,.062,frost?paint(0xbde9ff,.67):edge,.055);
     const band=strip(node,mid,sign*r,to-from,.036,paint(0xa6e5ff,.74,true),.06);
     band.userData.slide=sign
    }
    strip(node,from,0,.061,r*2,frost?line:edge,.061);
    if(frost){
     for(let i=0;i<151;i++){
      const u=i*.282,y=.11+.48*Math.pow(Math.sin(i*4.211),2);
      part(node,spire,paint(i%2?0xa9d2fa:0xd9eeff,.712),u,0,Math.cos(i*36.27)*r*.883,.173,y,.153).rotation.z=-.42
     }
    }
   }else if(h.type==='star'){
    node.scale.z=.79;
    ring(node,r-.042,r,paint(0xffddaa,.64));
    node.userData.comet=part(node,spire,paint(0xffedce),0,1,0,.16,.733,.191)
   }else{
    node.scale.z=.79;const inner=(h.inner||0)*scale;
    ring(node,inner,r,ink,.028);ring(node,r-.045,r,edge);
    if(inner)ring(node,inner,inner+.052,edge);
    for(let i=0;i<23;i++){
     const a=i*TAU/23,pts=[];
     for(let j=0;j<6;j++){
      const u=a+.042*Math.sin(j*13.9+i),d=r-(r-inner)*j*(.102+.06*Math.cos(i*1.76));
      pts.push(V(d*Math.cos(u),.051,d*Math.sin(u)))
     }
     path(node,pts,paint(0xd86854,.68),.017)
    }
    node.userData.front=ring(node,r-.032,r,line,.064)
   }
   floorOnly(node)
  });
  if(breath){
   for(const m of o.children)if(m.userData.slide)m.position.z=m.userData.slide*q*r;
   if(frost)o.scale.y=.035+(1-q)*(1.6+Math.sin(q*Math.PI)*.74)
  }
  if(h.type==='tide')o.position.z=Z(h.life>h.travel?(h.dir===1?184:844):h.y);
  if(o.userData.comet)o.userData.comet.position.y=(1-q)*9;
  if(o.userData.front)o.userData.front.scale.setScalar(1-(1-(h.inner||0)/h.r)*(1-q))
 }
 function effect(e){
  const q=1-e.life/e.max;
  if(e.type==='hoarfrost'){warning(e);return}
  if(e.type==='arc'){
   const o=entry(e,'arc',node=>{
    const pts=e.points.map((v,i)=>{const u=i/(e.points.length-1);return V(X(v.x),1.37+.156*Math.sin(u*17),Z(v.y+60-20*u))});
    path(node,pts,paint(e.c,.737,true),.019);path(node,pts,paint(e.c,.161,true),.058)
   });o.visible=q<.83;return
  }
  if(!['ice','starfall','shatter','vortex','seal','sunfire','nova'].includes(e.type))return;
  const ice=e.type==='ice'||e.type==='shatter',r=e.size*scale;
  const o=entry(e,e.type,node=>{
   for(let j=0;j<(ice?38:18);j++){
    const t=j*2.39996,rad=r*(.26+.73*Math.sqrt((j+.5)/(ice?38:18)));
    const size=.53+.38*Math.cos(j*2.43);
    const m=part(node,spire,paint(j%5?e.c:0xe7fbff,.71,true),Math.sin(t)*rad,.144,Math.cos(t)*rad,ice?.113:.047,size,.073);
    m.rotation.x=Math.cos(t)*.393;m.rotation.z=-Math.sin(t)*.393
   }
  });
  const w=.43+.57*Math.min(q*3.1,1);
  o.scale.set(w,Math.max(.01,Math.sin(Math.PI*q))*(ice?1.683:.911),w*.79)
 }
 const sparks=new T.BufferGeometry(),pos=new Float32Array(530*3),rgb=new Float32Array(530*3);
 sparks.setAttribute('position',new T.BufferAttribute(pos,3).setUsage(T.DynamicDrawUsage));
 sparks.setAttribute('color',new T.BufferAttribute(rgb,3).setUsage(T.DynamicDrawUsage));
 const flecks=new T.Points(sparks,new T.PointsMaterial({vertexColors:true,size:.07,transparent:true,depthWrite:false,blending:T.AdditiveBlending}));
 flecks.frustumCulled=false;world.add(flecks);
 const color=new T.Color();
 function draw(){
  kept.clear();
  for(const a of [p,...realm.party(),...foes]){
   if(a.hp<=0)continue;
   const width=a.boss?4.5:a.mount>=0?2.54:a.species?1.98:1.55;
   entry(a,'shadow'+width,node=>strip(node,0,0,width,width*.88,shadowMat,.017))
  }
  for(const s of shots){
   const o=entry(s,'bolt',node=>{
    const r=s.owner===1?.101:.146;
    part(node,bead,paint(0xf3faff),0,0,0,r,r,r);
    part(node,bead,paint(s.c,.432,true),0,0,0,r*1.78,r*1.78,r*1.78);
    part(node,spire,paint(s.c,.529,true),-.453,0,0,.539,r*.612,r*.612);
    node.rotation.y=-Math.atan2(s.vy,s.vx)
   });
   o.position.y=.981
  }
  for(const d of drops){
   const o=entry(d,'drop',node=>{
    part(node,spire,paint(0xfa6657),0,.323,0,.106,.23,.106);
    part(node,bead,paint(0xff463d,.238,true),0,.308,0,.25,.32,.25)
   });o.position.y=prefs.motion?.059*Math.sin(age*3):0
  }
  for(const h of hazards)if(h.life>0)warning(h);
  for(const e of effects)effect(e);
  for(const [key,o] of active)if(!kept.has(key))drop(key,o);
  const count=prefs.motion?Math.min(particles.length,530):0;
  for(let i=0;i<count;i++){
   const v=particles[i],q=v.life/v.max;
   sparks.attributes.position.setXYZ(i,X(v.x),.188+Math.sin(q*Math.PI)*.874,Z(v.y+21));
   color.set(v.c).multiplyScalar(q*1.71);sparks.attributes.color.setXYZ(i,color.r,color.g,color.b)
  }
  sparks.setDrawRange(0,count);sparks.attributes.position.needsUpdate=sparks.attributes.color.needsUpdate=true
 }
 return {draw}
}
