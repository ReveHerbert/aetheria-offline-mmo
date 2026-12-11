// The combat simulation keeps its original coordinates. Every mesh, cursor ray,
// and warning uses the same metric transform into the XZ plane.
const realm3d=(()=>{
 const T=window.THREE,field=$('field3d'),scale=.024;
 const xOf=x=>(x-W/2)*scale,zOf=y=>(y-H/2)*scale;
 let renderer,scene,camera,ray,plane,stage,world,rig,fx,light,weather;
 let lastRun=null,frameTime=0,zoomGoal=1,distance=1,failed=false;
 const nodes=new Map();
 function load(){
  if(!T)throw Error('Missing 3D runtime');
  return Promise.resolve()
 }
 function hide(){field.style.display='none';lastRun=null}
 function resize(){
  if(!renderer)return;
  camera.aspect=innerWidth/innerHeight;
  camera.fov=2*Math.atan(Math.tan(Math.PI/12)*Math.max(1,1.52/camera.aspect))*180/Math.PI;
  camera.updateProjectionMatrix();
  renderer.setPixelRatio(Math.min(1.6,devicePixelRatio,Math.sqrt(2950000/(innerWidth*innerHeight))));
  renderer.setSize(innerWidth,innerHeight,false)
 }
 function unavailable(){
  failed=true;hide();home();
  panel('3D graphics unavailable','<p>Enable hardware acceleration in your desktop browser, then reopen Aetheria.</p>'+act('home','Title Screen',true))
 }
 function init(){
  const gl=field.getContext('webgl2',{alpha:false,antialias:true,stencil:true,powerPreference:'high-performance'});
  if(!gl){unavailable();return}
  renderer=new T.WebGLRenderer({canvas:field,context:gl,alpha:false,antialias:true,stencil:true});
  renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFSoftShadowMap;
  renderer.toneMapping=T.ACESFilmicToneMapping;renderer.toneMappingExposure=1.13;
  scene=new T.Scene();scene.background=new T.Color(0x192f44);
  scene.fog=new T.FogExp2(0x344c65,.0103);
  camera=new T.PerspectiveCamera(30,1,.4,125);rig=new T.Vector3();
  ray=new T.Raycaster();plane=new T.Plane(new T.Vector3(0,1,0),0);
  scene.add(new T.HemisphereLight(0xc3deff,0x596573,1.35));
  const moon=new T.DirectionalLight(0xc0e1ff,3.8);
  moon.position.set(-11,19,-9);moon.castShadow=true;
  Object.assign(moon.shadow.camera,{left:-24,right:24,top:21,bottom:-21,near:.5,far:65});
  moon.shadow.camera.updateProjectionMatrix();
  moon.shadow.mapSize.set(1536,1536);moon.shadow.normalBias=.018;moon.shadow.bias=-.0002;
  scene.add(moon);
  const fill=new T.DirectionalLight(0x96a8c9,1.1);fill.position.set(6,5,12);scene.add(fill);
  light=new T.PointLight(0xa6dfff,7,5);scene.add(light);
  world=new T.Group();scene.add(world);
  stage=realmCourt(T,scene,xOf,zOf,scale);
  fx=realmSpells(T,world,scale,xOf,zOf,gl.getContextAttributes().stencil);
  const flakes=new Float32Array(660*3);
  for(let i=0;i<flakes.length;i++)flakes[i]=Math.sin(i*17.27+.14)*[25,6,17][i%3];
  const geometry=new T.BufferGeometry();geometry.setAttribute('position',new T.BufferAttribute(flakes,3));
  weather=new T.Points(geometry,new T.PointsMaterial({color:0xc2dcf8,size:.043,transparent:true,opacity:.57,depthWrite:false}));
  scene.add(weather);resize();
  field.addEventListener('webglcontextlost',event=>{event.preventDefault();pause()})
 }
 function aim(pos){
  ray.setFromCamera({x:2*pos.x/view.w-1,y:1-2*pos.y/view.h},camera)
 }
 function project(a,height=0){
  if(!renderer||lastRun!==run)return null;
  const v=new T.Vector3(xOf(a.x),height,zOf(a.y)).project(camera);
  return {x:(1+v.x)*view.w*.5,y:(1-v.y)*view.h*.5}
 }
 function point(ev){
  if(!renderer||lastRun!==run)return {x:p.x,y:p.y};
  aim({x:ev.clientX,y:ev.clientY});
  const v=ray.ray.intersectPlane(plane,new T.Vector3());
  return v?{x:v.x/scale+W/2,y:v.z/scale+H/2}:{x:p.x,y:p.y}
 }
 function pick(pos,actors){
  if(!renderer||lastRun!==run)return null;
  aim(pos);
  let nearest=null,best=Infinity;
  for(const a of actors){
   const o=nodes.get(a);if(!o||!o.visible)continue;
   const hit=ray.intersectObject(o,true)[0];
   if(hit&&hit.distance<best){nearest=a;best=hit.distance}
  }
  return nearest
 }
 function zoom(delta){zoomGoal=clamp(zoomGoal*Math.pow(1.09,Math.sign(delta)),.72,1.25)}
 function follow(dt,changed){
  // Move the eye and target together. A dash never turns the camera or
  // changes its pitch. The small forward offset keeps the skill bar clear.
  const elevation=51*Math.PI/180;
  const target=new T.Vector3(xOf(p.x),0,zOf(p.y)-.9);
  if(changed||!prefs.motion)rig.copy(target);
  else rig.lerp(target,1-Math.exp(-dt*17));
  distance+=(zoomGoal-distance)*(prefs.motion?1-Math.exp(-dt*11):1);
  const radius=(run.town?31:run.site===17?40:35)*distance;
  camera.position.copy(rig);camera.position.y+=Math.sin(elevation)*radius;
  camera.position.z+=Math.cos(elevation)*radius;
  camera.lookAt(rig);camera.updateMatrixWorld()
 }
 function releaseObject(root){
  const materials=new Set(),geometries=new Set();
  root.traverse(m=>{if(m.geometry)geometries.add(m.geometry);if(m.material)materials.add(m.material)});
  for(const g of geometries)g.dispose();
  for(const m of materials)m.dispose();
  root.removeFromParent()
 }
 function updateModels(dt){
  const active=new Set([p,...realm.party(),...foes]);
  if(!run.town&&dragon.flight)active.add(dragon);
  for(const [a,o] of nodes){
   if(active.has(a)&&o.userData.key===modelKey(a))continue;
   nodes.delete(a);releaseObject(o)
  }
  for(const a of active){
   let o=nodes.get(a);
   if(!o){
    o=realmFigure(T,a,a===p,a===dragon,stage.slate);
    o.userData.key=modelKey(a);nodes.set(a,o);world.add(o);
    o.rotation.y=a.yaw??(a===p?.29:a.face*1.35)
   }
   o.visible=a.hp==null||a.hp>0;
   if(!o.visible)continue;
   const flying=a===dragon,breath=a.species&&hazards.find(h=>h.type==='breath'&&h.caster===a.id);
   const yaw=flying?a.face*Math.PI/2:breath?Math.atan2(breath.ux,breath.uy):a.yaw??o.rotation.y;
   const dy=yaw-o.rotation.y;o.rotation.y+=Math.atan2(Math.sin(dy),Math.cos(dy))*(prefs.motion?1-Math.exp(-dt*18):1);
   o.position.set(xOf(a.x),flying?3.5:0,zOf(a.y));
   o.userData.animate(a,age,prefs.motion);
  }
  light.position.set(xOf(p.x)-.4,2.4,zOf(p.y)+.65);
  light.intensity=6+Math.max(0,p.cast)*95
 }
 function modelKey(a){return [a.look,a.mount,a.aura,a.species].join('/')}
 function label(a,height,content,color,size=13){
  const at=project(a,height);
  if(!at||at.x<0||at.x>view.w||at.y<0||at.y>view.h)return;
  ctx.font='500 '+size+'px Source,serif';ctx.fillStyle=color;
  ctx.fillText(content,at.x,at.y)
 }
 function annotations(){
  ctx.save();ctx.textAlign='center';ctx.shadowColor='#030610';ctx.shadowBlur=4;ctx.shadowOffsetY=1;
  if(run.town){
   const focus=realm.focus();
   if(focus)label(focus,focus.mount<0?2.45:3.26,focus.name,'#f3e7d0',16)
  }else{
   for(const a of labels){
    ctx.globalAlpha=Math.min(1,a.life*4);
    label(a,2.15+(labelLife-a.life)*(prefs.motion?1.12:0),a.text,a.c,a.heavy?17:14)
   }
   ctx.globalAlpha=1;
   for(const f of foes)if(!f.boss&&f.hp<f.max){
    const v=new T.Vector3(xOf(f.x),nodes.get(f).userData.top,zOf(f.y)).project(camera);
    const x=(1+v.x)*view.w*.5-21,y=(1-v.y)*view.h*.5;
    ctx.fillStyle='#07080b';ctx.fillRect(x-1,y-1,44,4);
    ctx.fillStyle=f.mark>0?'#99e3fe':'#b56661';ctx.fillRect(x,y,42*f.hp/f.max,2)
   }
  }
  ctx.restore()
 }
 function render(){
  if(failed){unavailable();return}
  if(!renderer)init();
  if(!renderer)return;
  field.style.display='block';
  const changed=lastRun!==run,dt=clamp(now-frameTime,0,.1);frameTime=now;
  if(changed){stage.setMap(run.map,run.town?null:ground[region()]);lastRun=run}
  follow(dt,changed);updateModels(dt);fx.draw();stage.animate(prefs.motion?age:0);
  weather.visible=prefs.motion;
  if(weather.visible){
   weather.position.set(Math.sin(age*.26)*2,4,0);
   const a=weather.geometry.attributes.position;
   for(let i=0;i<a.count;i++){const y=a.getY(i)-dt*(.4+i%7*.12);a.setY(i,y< -4?8:y)}
   a.needsUpdate=true
  }
  renderer.render(scene,camera);annotations()
 }
 window.addEventListener('resize',resize);
 return {load,render,point,pick,project,zoom,hide,ready:()=>!!renderer&&!!run&&lastRun===run}
})();
