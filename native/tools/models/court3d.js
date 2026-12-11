// The combat limits cut the paving itself. The drop, buttresses and harbor
// are outside the same polygon used by pathing, even on the sloped bridges.
function realmCourt(T,scene,xOf,zOf,unit){
 const stage=new T.Group();scene.add(stage);
 let current=-1,seed=8619;
 const random=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
 const rng=(a,b)=>a+random()*(b-a);
 const V=(...q)=>new T.Vector3(...q);

 function rock(){
  const n=512,field=new Float32Array(n*n),grit=new Uint8Array(n*n*4);
  for(let size=4;size<=n;size*=2){
   const grid=Float32Array.from({length:size*size},()=>random()-.5);
   const get=(x,y)=>grid[(x%size)+(y%size)*size];
   const smooth=t=>t*t*(3-2*t);
   for(let j=0;j<n;j++){
    const y=j*size/n,b=Math.floor(y),v=smooth(y-b);
    for(let i=0;i<n;i++){
     const x=i*size/n,a=Math.floor(x),u=smooth(x-a);
     const lo=get(a,b)*(1-u)+get(a+1,b)*u,hi=get(a,b+1)*(1-u)+get(a+1,b+1)*u;
     field[i+j*n]+=((1-v)*lo+v*hi)*(74/Math.pow(size,.24))
    }
   }
  }
  for(let i=0;i<n*n;i++){
   const d=field[i],vein=clamp(1-Math.abs(d+19)*.39,0,1);
   const v=clamp(154+d*1.52+vein*23+rng(-15,15),40,240);
   grit.set([v-5,v,v+4,255],i*4)
  }
  const map=new T.DataTexture(grit,n,n,T.RGBAFormat);
  map.wrapS=map.wrapT=T.RepeatWrapping;map.generateMipmaps=true;
  map.magFilter=T.LinearFilter;map.minFilter=T.LinearMipmapLinearFilter;map.anisotropy=4;map.needsUpdate=true;
  return map
 }
 const slate=rock();
 const sealMap=new T.Texture(images.dragonseal);
 sealMap.colorSpace=T.SRGBColorSpace;sealMap.anisotropy=8;sealMap.needsUpdate=true;
 const water=new T.ShaderMaterial({
  uniforms:{clockTime:{value:0},tint:{value:new T.Color(0x244962)},waves:{value:slate}},
  vertexShader:`varying vec3 v;void main(){v=(modelMatrix*vec4(position,1.)).xyz;gl_Position=projectionMatrix*viewMatrix*vec4(v,1.);}`,
  fragmentShader:`varying vec3 v;uniform float clockTime;uniform vec3 tint;uniform sampler2D waves;
   void main(){
   vec2 q=v.xz,drift=vec2(.029,-.016)*clockTime;
   vec2 uv=vec2(.044,.094)*q;
   float deep=texture2D(waves,uv*.27-drift*.19,2.1).g;
   float ripple=texture2D(waves,uv+drift+deep*.111,2.35).r;
   float fine=texture2D(waves,vec2(q.x*.063+q.y*.051,q.y*.241)+ripple*.087-drift*.73,1.95).r;
   float h=.48*ripple+.52*fine;
   float crossWave=texture2D(waves,vec2(q.y*.13,q.x*.021)-drift*.39,2.75).r;
   vec3 norm=normalize(vec3((ripple-.58)*.84,1.,(fine-crossWave)*1.24));
   vec3 eye=normalize(cameraPosition-v);
   vec3 moon=normalize(vec3(-.25,.78,-.59));
   float reflection=pow(max(dot(norm,normalize(moon+eye)),0.),54.);
   float shine=pow(max(dot(norm,normalize(moon+eye)),0.),360.);
   float fresnel=pow(1.-clamp(dot(norm,eye),0.,1.),3.);
   vec3 sky=vec3(.23,.395,.57);
   vec3 color=tint*(.09+.33*deep+.31*h)+sky*(.22*fresnel+.095*reflection+.12*shine);
   gl_FragColor=vec4(color,1.);
   #include <tonemapping_fragment>
   #include <colorspace_fragment>
   }`
 });
 const sea=new T.Mesh(new T.PlaneGeometry(170,140),water);sea.rotation.x=-Math.PI*.5;sea.position.y=-1.42;scene.add(sea);
 const masonry=new T.MeshStandardMaterial({roughness:.83,metalness:.08,map:slate,bumpMap:slate,bumpScale:.036});
 const metal=new T.MeshStandardMaterial({roughness:.43,metalness:.58});
 const glint=new T.MeshBasicMaterial({toneMapped:false});
 const shapes={block:new T.BoxGeometry(),shaft:new T.CylinderGeometry(.5,.5,1,12),spire:new T.CylinderGeometry(.016,.5,1,8),stone:new T.DodecahedronGeometry(.5,0),flame:new T.OctahedronGeometry(.5)};
 const dummy=new T.Object3D(),batches=new Map(),up=V(0,1,0);
 function put(kind,pos,scale,col,mat=masonry,rotation=0){
  const key=kind+mat.uuid;
  if(!batches.has(key))batches.set(key,{g:shapes[kind],mat,records:[]});
  dummy.position.set(...pos);dummy.scale.set(...scale);
  if(typeof rotation==='number')dummy.rotation.set(0,rotation,0);
  else dummy.quaternion.copy(rotation);
  dummy.updateMatrix();
  batches.get(key).records.push([dummy.matrix.clone(),new T.Color(col)])
 }
 function link(a,b,r,c,mat=metal,tip=false){
  const p=V(...a),d=V(...b).sub(p);
  put(tip?'spire':'shaft',p.addScaledVector(d,.5).toArray(),[r,d.length(),r],c,mat,new T.Quaternion().setFromUnitVectors(up,d.normalize()))
 }
 function flush(){
  for(const {g,mat,records} of batches.values()){
   const mesh=new T.InstancedMesh(g,mat,records.length);
   for(let i=0;i<records.length;i++){mesh.setMatrixAt(i,records[i][0]);mesh.setColorAt(i,records[i][1])}
   mesh.castShadow=mesh.receiveShadow=mat!==glint;stage.add(mesh)
  }
  batches.clear()
 }
 function clear(){
  stage.traverse(o=>{if(o.isInstancedMesh)o.dispose();else if(o.isMesh){o.geometry.dispose();o.material.dispose()}});
  stage.clear()
 }
 function buildFloor(left,right,N,S,k){
  const positions=[],colors=[],uv=[],normals=[],base=[0x62707a,0x8497a6,0x687589,0x727d84,0x4d7174,0x545e73][k];
  function tri(a,b,c,shade){
   const n=V(...b).sub(V(...a)).cross(V(...c).sub(V(...a))).normalize();
   if(n.y<0)n.negate();
   for(const pt of [a,b,c]){
    positions.push(...pt);normals.push(...n.toArray());uv.push(pt[0]*.217,pt[2]*.217);
    colors.push(shade.r,shade.g,shade.b)
   }
  }
  // Polygon clipping preserves real open water at the corners of each terrace.
  function clip(poly,d){
   const out=[];
   for(let j=0;j<poly.length;j++){
    const a=poly[j],b=poly[(j+1)%poly.length],u=d(...a),v=d(...b);
    if(u>=0)out.push(a);
    if((u>=0)!==(v>=0)){const t=u/(u-v);out.push([a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t])}
   }
   return out
  }
  for(let z=-10;z<10;){
   const depth=rng(.71,1.26);
   for(let x=left-rng(.31,1.86);x<right;){
    const w=rng(1.05,2.52),r=rng(.029,.092),x0=x+.008,x1=x+w-.008,z0=z+.008,z1=z+depth-.008;
    let poly=[[x0+r,z0],[x1-r,z0],[x1,z0+r],[x1,z1-r],[x1-r,z1],[x0+r,z1],[x0,z1-r],[x0,z0+r]];
    for(const d of [u=>u-left,u=>right-u,(u,v)=>v-N(u),(u,v)=>S(u)-v])poly=clip(poly,d);
    x+=w;
    if(poly.length<3)continue;
    const cx=poly.reduce((s,p)=>s+p[0],0)/poly.length,cz=poly.reduce((s,p)=>s+p[1],0)/poly.length;
    const y=rng(-.014,.003),top=poly.map(([u,v])=>[u+(cx-u)*.029,y,v+(cz-v)*.045]);
    const edge=poly.map(([u,v])=>[u,y-.027,v]),bottom=poly.map(([u,v])=>[u,-1.59,v]);
    const c=new T.Color(base).multiplyScalar(rng(.61,1.14)*(.82+.18*Math.cos(cx*1.234+Math.sin(cz*1.7))));
    const side=c.clone().multiplyScalar(.319),lip=c.clone().multiplyScalar(1.18);
    for(let i=0;i<top.length;i++){
     const j=(i+1)%top.length;
     tri([cx,y,cz],top[j],top[i],c);
     tri(top[i],top[j],edge[j],lip);tri(top[i],edge[j],edge[i],lip);
     tri(edge[i],edge[j],bottom[j],side);tri(edge[i],bottom[j],bottom[i],side)
    }
   }
   z+=depth
  }
  const g=new T.BufferGeometry();
  for(const [name,arr,size] of [['position',positions,3],['normal',normals,3],['color',colors,3],['uv',uv,2]])g.setAttribute(name,new T.Float32BufferAttribute(arr,size));
  const mat=new T.MeshStandardMaterial({vertexColors:true,side:T.DoubleSide,map:slate,bumpMap:slate,bumpScale:.053,roughness:.78,roughnessMap:slate,metalness:.24,
   stencilWrite:true,stencilRef:1,stencilFunc:T.AlwaysStencilFunc,stencilZPass:T.ReplaceStencilOp});
  const mesh=new T.Mesh(g,mat);mesh.receiveShadow=true;stage.add(mesh)
 }
 function compass(x,z,r,patina){
  // Faded bronze and iron laid into the paving, with elongated compass points.
  const point=(t,d,h)=>[x+Math.cos(t)*r*d,h,z+Math.sin(t)*r*d];
  for(const [d,thickness,color] of [[1,.078,0x252f35],[.977,.034,patina],[.9,.021,patina],[.879,.081,0x252d34],[.51,.037,patina],[.28,.049,0x2d3a43]]){
   for(let j=0;j<88;j++)link(point(TAU*j/88,d,.009),point(TAU*(j+1)/88,d,.009),thickness,color)
  }
  for(let j=0;j<16;j++){
   const t=TAU*j/16,h=.014;
   const tip=point(t,j%2?.56:.873,h),core=point(t,.168,h);
   for(const s of [-1,1]){
    const p=point(t+.176*s,.332,h);link(p,tip,.028,patina);link(core,p,.022,0x867961);
    link(point(t+.117*s,.91,h),point(t+.071*s,.966,h),.025,patina)
   }
   if(j%2===0)link(core,tip,.047,0x25313c)
  }
 }
 function tower(x,z,height,tone){
  const dark=0x293445,base=0x677581;
  for(const [h,y,w,c] of [[1,-.38,1.98,dark],[.24,.17,1.69,base],[.54,.48,1.384,tone],[.12,.8,1.51,base],[height,.82+height/2,.866,tone],[.15,height+.69,1.12,base],[.18,height+.87,1.36,dark],[.17,height+1.04,1.48,base]])
   put('shaft',[x,y,z],[w,h,w],c);
  for(let n=0;n<8;n++){
   const t=n*TAU/8,dx=Math.sin(t),dz=Math.cos(t);
   put('shaft',[x+.433*dx,.83+height/2,z+.433*dz],[.126,height,.126],base);
   put('spire',[x+.526*dx,height+1.711,z+.526*dz],[.226,1.37,.226],n%2?dark:0x9b947e,metal)
  }
  put('spire',[x,height+2.35,z],[.937,2.52,.937],tone)
 }
 function lancet(x,z,dx,dz,width,y,stone){
  for(const s of [-1,1]){
   let last=null;
   for(let j=0;j<=11;j++){
    const u=j/11,off=s*(1-u*u)*width/2,v=y+width*(.807*u-.191*u*u);
    const pt=[x+dx*off,v,z+dz*off];
    if(last){
     link(last,pt,.369,stone,masonry);
     link([last[0],last[1]-.205,last[2]+.16],[pt[0],pt[1]-.205,pt[2]+.16],.071,0x948469)
    }
    last=pt
   }
  }
 }
 function lantern(x,z,h,bright){
  put('shaft',[x,h/2-.14,z],[.294,h+.28,.294],0x293341);
  put('shaft',[x,h,z],[.518,.117,.518],0x877b60,metal);
  for(let i=0;i<5;i++){
   const t=TAU*i/5;link([x,h-.114,z],[x+.242*Math.cos(t),h+.395,z+.242*Math.sin(t)],.093,0x9d8d6a,metal,true)
  }
  put('flame',[x,h+.228,z],[.21,.548,.21],bright?0xffdda2:0xb0edff,glint);
  const lamp=new T.PointLight(bright?0xffae5f:0x6cbde7,bright?9:7,5.2);
  lamp.position.set(x,h+.337,z);stage.add(lamp)
 }
 function standards(x,z,height,style){
  // Two-sided hanging cloth. Embroidered edges follow the same folds as
  // the indigo body and each thread ends in a different length of fringe.
  const W=30,H=21,pos=[],color=[],idx=[],uv=[];
  const c=new T.Color();
  for(let j=0;j<=H;j++)for(let i=0;i<=W;i++){
   const u=i/W,v=j/H,edge=Math.abs(2*u-1),torn=Math.pow(v,9)*(.036*Math.sin(i*15)+.09*(i%5===1));
   const ripple=Math.sin(30*u+v*1.7)*.043+Math.cos(u*11+v*2.7)*.089;
   pos.push(x+(u-.5)*1.39+v*v*.17,height-v*(2.18-.46*edge)+torn,z+ripple*(.24+.84*v)+.19*v*v);
   const trim=i===1||i===W-1||j===1||j===H-1||Math.abs(edge+Math.abs(v-.39)*2.65-.556)<.045||i===W/2&&j<18;
   c.setHex(trim?0xc1ac80:style===3?0x204561:0x493748).multiplyScalar(.96-v*.3);
   color.push(c.r,c.g,c.b);uv.push(u,v*1.98);
   const k=i+j*(W+1);
   if(i&&j)idx.push(k-W-2,k-1,k,k-W-2,k,k-W-1)
  }
  const g=new T.BufferGeometry();
  g.setAttribute('position',new T.Float32BufferAttribute(pos,3));
  g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));
  g.setAttribute('color',new T.Float32BufferAttribute(color,3));g.setIndex(idx);g.computeVertexNormals();
  const m=new T.Mesh(g,new T.MeshStandardMaterial({vertexColors:true,side:T.DoubleSide,map:slate,roughness:.89}));
  m.castShadow=true;m.receiveShadow=true;stage.add(m);
  link([x-.937,height,z],[x+.937,height,z],.081,0x897456);
  for(const s of [-1,1]){
   put('flame',[x+s*.91,height,z],[.169,.197,.169],0xccb286,metal);
   link([x+s*.533,height,z],[x+s*.086,height+.958,z-.367],.026,0x9d987e)
  }
 }
 function bell(x,z,y){
  link([x-.762,y+1.29,z],[x+.762,y+1.29,z],.148,0x332a28);
  for(const s of [-1,1]){
   link([x+s*.682,-1.34,z],[x+s*.682,y+1.62,z],.117,0x46484a);
   link([x+s*.682,y+.551,z],[x+s*.278,y+1.27,z],.068,0x6e5141)
  }
  for(const [dy,w,h] of [[0,1.091,.127],[.124,.935,.146],[.269,.798,.185],[.478,.715,.296],[.672,.737,.088],[.795,.617,.157],[.97,.289,.184],[1.14,.135,.269]]){
   put('shaft',[x,dy+y,z],[w,h,w],dy===.672||!dy?0xb39767:0x766344,metal)
  }
  put('stone',[x,y-.126,z],[.168,.352,.168],0x7d6855,metal)
 }
 function seal(x,z,width){
  const geometry=new T.PlaneGeometry(width,width,64,64);
  geometry.rotateX(-Math.PI/2);
  const surface=new T.MeshStandardMaterial({map:sealMap,bumpMap:sealMap,bumpScale:.046,
   displacementMap:sealMap,displacementScale:.012,metalness:.18,roughness:.72,
   stencilWrite:true,stencilRef:1,stencilFunc:T.AlwaysStencilFunc,stencilZPass:T.ReplaceStencilOp});
  const stone=new T.Mesh(geometry,surface);
  stone.position.set(x,.012,z);stone.receiveShadow=true;stage.add(stone);
  for(const s of [-1,1]){
   put('block',[x+s*(width*.5+.053),.003,z],[.103,.026,width+.21],0x786f5e,metal);
   put('block',[x,.003,z+s*(width*.5+.053)],[width,.026,.103],0x786f5e,metal)
  }
 }
 function setMap(k,limits,sanctuary,bellcrypt=false){
  const key=k+(sanctuary?10:0)+(bellcrypt?20:0);
  if(key===current)return;
  current=key;clear();seed=82633+k*71;
  const town=k===3,ice=k===1||k===5;
  const l=xOf(town?155:limits.rim)-.695,r=xOf(town?1415:W-limits.rim)+.695;
  const N=x=>zOf(town?331+Math.abs(x/unit+W/2-807)*.17:Math.max(limits.north(x/unit+W/2),184))-.759;
  const S=x=>zOf(town?816:Math.min(limits.south(x/unit+W/2),844))+.771;
  const stone=[0x49535e,0x5b7286,0x475465,0x506273,0x405e60,0x43485e][k];
  scene.fog.color.setHex([0x354858,0x506984,0x505872,0x35526d,0x244f55,0x414967][k]);
  water.uniforms.tint.value.setHex([0x173849,0x285875,0x2b405b,0x204763,0x164f57,0x232e51][k]);
  buildFloor(l,r,N,S,k);
  if(bellcrypt){
   buildDrownedBelfry(T,{stage,put,link,lantern,metal,masonry,north:N,south:S,left:l,right:r});
   flush();return
  }
  if(town||sanctuary){
   seal(town?-.15:0,town?1.293:0,town?8.2:8.6);
   buildSanctuary(T,{put,link,lancet,standards,stone,metal,masonry,glint,left:l,right:r,north:N,south:S,town})
  }else if(k!==0&&k!==4)compass(0,0,3.58,0x9d8b63);
  const n=town?7:6;
  for(let i=0;i<=n;i++){
   const x=l+(r-l)*i/n,z=N(x)-.837,y=2.64+(town?1:0);
   if(!town&&!sanctuary)tower(x,z,ice?rng(1.45,3.54):y,stone);
   if(k===2&&i>0&&i<n)standards(x,z+.69,3.227,k);
   if(k===0&&i>0){
    const midpoint=x-(r-l)/(n*2);bell(midpoint,N(midpoint)-.579,1.169);
   }
   if(i&&!ice&&!town){
    const from=x-(r-l)/n,b=N(from)-.837,width=Math.hypot(x-from,z-b);
    lancet((from+x)/2,(b+z)/2,(x-from)/width,(z-b)/width,width,y+.51,stone)
   }
   if(i===2||i===n-2)lantern(x,N(x)+.17,.95,k!==4)
  }
  // Broken steps, small parapet stones and drifts at the very edge of the walkable floor.
  for(let i=0;i<2;i++){
   const edge=i?S:N;
   for(let x=l;x<r;x+=.704){
    const z=edge(x),yaw=-Math.atan2(edge(x+.35)-edge(x-.35),.7);
    put('block',[x,-.373,z],[.745,rng(.755,.945),.471],stone,masonry,yaw);
    put('block',[x,.073,z],[.706,.062,.5],0x798692,masonry,yaw);
    if(random()<.54){
     for(let j=0;j<7;j++)put('stone',[x+rng(-.4,.4),.065,z+rng(-.49,.49)],[rng(.096,.45),rng(.052,.227),rng(.09,.298)],j%3?stone:0x92a6b0,masonry,random()*6)
    }
    if(!i&&ice&&!sanctuary)for(let j=0;j<4;j++){
     const w=rng(.2,.971);link([x,-.17,z-.53],[x+rng(-1.1,1.1),rng(.5,3.114),z-rng(.4,1.583)],w,0x7d9bac,masonry,true)
    }
   }
  }
  for(const x of [l,r]){
   const north=N(x),south=S(x);
   for(let z=north;z<south;z+=.735)put('block',[x,-.49,z],[.461,1.199,.698],stone);
   lantern(x,(north+south)/2,.81,town);
   for(let j=0;!town&&!sanctuary&&j<10;j++){
    const xx=x+Math.sign(x)*rng(2,7);
    tower(xx,rng(-15,13),rng(1,6),stone)
   }
  }
  for(let i=0;i<175;i++){
   const x=rng(l+.231,r-.231),d=rng(.214,1.521),z=i%2?N(x)+d:S(x)-d;
   const width=rng(.042,.267);put('stone',[x,.006,z],[width,width*rng(.11,.475),width*rng(.455,.941)],i%3?stone:0x84959b,masonry,random()*TAU)
  }
  // Thin veins and fractured flakes break up the mortar near both banks.
  for(let i=0;i<62;i++){
   let x=rng(l+1.46,r-1.46),z=rng(N(x)+.59,S(x)-.54),t=rng(0,TAU);
   for(let j=0;j<rng(3,10);j++){
    t+=rng(-.84,.84);
    const u=x+Math.sin(t)*rng(.06,.269),v=z+Math.cos(t)*rng(.08,.207);
    if(v<N(u)||v>S(u))break;
    link([x,.003,z],[u,.003,v],rng(.006,.021),0x212a32,masonry);x=u;z=v
   }
  }
  flush()
 }
 return {setMap,slate,animate:t=>{water.uniforms.clockTime.value=t*.87}}
}
