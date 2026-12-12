// Velis is a coronate medusa. Its transparent outer bell, pigmented stomach,
// oral curtains and marginal tentacles are separate anatomical structures.
function sculptVelis(T) {
 const root = new T.Group();
 const materials = new Map(), joints = new Map(), swimmers = [];
 const turn = Math.PI * 2;
 const vec = (x=0,y=0,z=0) => new T.Vector3(x,y,z);
 const radial = (a,r,y) => vec(Math.sin(a)*r,y,Math.cos(a)*r);
 const smooth = x => { x=Math.max(0,Math.min(1,x));return x*x*(3-2*x); };

 function joint(parent,x=0,y=0,z=0) {
  const node=new T.Group();node.position.set(x,y,z);parent.add(node);
  return node;
 }
 // Collect fixed details of each joint by material before baking. Even the
 // tiny radial canals do not need individual draw calls.
 function add(node,geo,role,tint) {
  if(!joints.has(node))joints.set(node,new Map());
  const parts=joints.get(node);
  if(!parts.has(role))parts.set(role,{xyz:[],normal:[],color:[],index:[]});
  const b=parts.get(role),p=geo.attributes.position,n=geo.attributes.normal;
  const pigment=geo.attributes.color,uv=role==='velis_scute'?geo.attributes.uv:null;
  if(uv&&!b.uv)b.uv=[];
  const first=b.xyz.length/3, base=new T.Color(tint);
  for(let i=0;i<p.count;i++){
   const x=p.getX(i),y=p.getY(i),z=p.getZ(i);
   const grain=1+.037*Math.sin(13*x+5*y)*Math.sin(11*z-4.1*x);
   b.xyz.push(x,y,z);b.normal.push(n.getX(i),n.getY(i),n.getZ(i));
   b.color.push(base.r*grain*(pigment?pigment.getX(i):1),
    base.g*grain*(pigment?pigment.getY(i):1),base.b*grain*(pigment?pigment.getZ(i):1));
   if(uv)b.uv.push(uv.getX(i),uv.getY(i));
  }
  const indices=geo.index;
  for(let i=0;i<(indices?indices.count:p.count);i++)b.index.push(first+(indices?indices.getX(i):i));
  geo.dispose();
 }
 function finish() {
  for(const [node,parts] of joints){
   for(const [role,b] of parts){
    const g=new T.BufferGeometry();
    g.setAttribute('position',new T.Float32BufferAttribute(b.xyz,3));
    g.setAttribute('normal',new T.Float32BufferAttribute(b.normal,3));
    g.setAttribute('color',new T.Float32BufferAttribute(b.color,3));
    if(b.uv&&b.uv.length===b.xyz.length*2/3)g.setAttribute('uv',new T.Float32BufferAttribute(b.uv,2));
    g.setIndex(b.index);
    if(!materials.has(role)){
     const mat=new T.MeshStandardMaterial({color:0xffffff,vertexColors:true});
     mat.userData.velisSurface=role;materials.set(role,mat);
    }
    node.add(new T.Mesh(g,materials.get(role)));
   }
  }
 }
 // A ring of samples shares the seam's indices and surface normals.
 function ringSurface(rows,sides,point) {
  const xyz=[],index=[];
  for(let j=0;j<=rows;j++){
   for(let i=0;i<sides;i++){
    const p=point(j/rows,i*turn/sides);xyz.push(p.x,p.y,p.z);
    if(j){
     const a=(j-1)*sides+i,b=(j-1)*sides+(i+1)%sides;
     index.push(a,b,a+sides,b,b+sides,a+sides);
    }
   }
  }
  const geo=new T.BufferGeometry();
  geo.setAttribute('position',new T.Float32BufferAttribute(xyz,3));
  geo.setIndex(index);geo.computeVertexNormals();return geo;
 }
 function tubule(node,points,radii,role,tint,sides=7) {
  const path=new T.CatmullRomCurve3(points);
  // Fine feeding filaments are subpixel in play. Reserve sampling density
  // for the load-bearing arms and the broad surfaces that silhouette the bell.
  const rows=Math.max(6,Math.ceil(points.length*(Math.max(...radii)<.017?1.5:3)));
  const frames=path.computeFrenetFrames(rows,false);
  add(node,ringSurface(rows,sides,(t,a)=>{
   const row=Math.round(t*rows),f=t*(radii.length-1),k=Math.floor(f);
   const r=T.MathUtils.lerp(radii[k],radii[Math.min(k+1,radii.length-1)],f-k);
   return path.getPointAt(t).addScaledVector(frames.normals[row],r*Math.cos(a))
    .addScaledVector(frames.binormals[row],r*Math.sin(a));
  }),role,tint);
 }
 function oval(node,pos,dims,role,tint) {
  const g=new T.SphereGeometry(1,32,16);
  g.scale(...dims);g.translate(pos.x,pos.y,pos.z);add(node,g,role,tint);
 }

 const floatHeight=1.51;
 const mantle=joint(root,0,floatHeight,0),pendant=joint(mantle);
 // Scalloped lappets flare below a deep coronal groove, then the
 // exumbrella climbs to a small crater housing the exposed lens.
 const profile=[
  [1.055,-.004],[1.25,-.074],[1.32,-.019],[1.29,.072],
  [1.21,.150],[1.16,.228],[1.12,.315],[1.074,.42],
  [.994,.55],[.881,.70],[.715,.827],[.558,.917],[.415,.956],[.341,.933]
 ];
 function skin(t,a,inset=0){
  const f=t*(profile.length-1),i=Math.floor(f),p=profile[i],q=profile[Math.min(i+1,profile.length-1)];
  const r=T.MathUtils.lerp(p[0],q[0],f-i),y=T.MathUtils.lerp(p[1],q[1],f-i);
  const sweep=a+.037*Math.sin(a*3+1.4)+.039*Math.sin(a*2+2*t);
  const lobe=Math.cos(8*sweep+.13*Math.sin(3*a)),half=Math.cos(16*sweep-.09*Math.sin(5*a));
  const lip=Math.exp(-((y+.03)**2)/.037);
  const flute=.021*lobe+.013*half+lip*(.071*lobe+.019*half)+.024*Math.sin(3*a+1.5*t);
  const point=radial(a,(r+flute)*(1-inset),y-.105*lip*(.5+.5*lobe)+.048*lip*Math.sin(13*sweep)+.021*Math.sin(a*3));
  point.z+=.13*t*t;
  return point;
 }
 add(mantle,ringSurface(36,128,(t,a)=>skin(t,a)),'velis_glass',0x66acbe);
 add(mantle,ringSurface(34,112,(t,a)=>{
  const p=skin(t,a,.10+.035*Math.sin(Math.PI*t));p.y-=.036;return p;
 }),'velis_mesoglea',0x172b3b);
 // The subumbrella is a concave ink-blue bowl. Its pale folded septa
 // remain visible through the top layer and from below the rim.
 add(mantle,ringSurface(16,96,(t,a)=>{
  const outer=skin(0,a,.072);
  const r=.035+(Math.hypot(outer.x,outer.z)-.035)*t;
  return radial(a,r,.19*(1-t*t)+outer.y*t-.044+.018*Math.sin(16*a)*t);
 }),'velis_flesh',0x122840);
 for(let i=0;i<16;i++){
  const a=i*turn/16+.042*Math.sin(2.71*i),large=i%2===0;
  const ridge=[.11,.22,.35,.48,.61,.74,.87,.96].map(t=>skin(t,a+.064*Math.sin(t*7+i),-.001));
  tubule(mantle,ridge,[.006,large?.014:.009,.008,.010,.008,.005,.004,.002],
   'velis_nacre',large?0x827b69:0x585d63,7);
  for(const side of [-1,1]){
   for(let j=0;j<3;j++){
    const t=.32+j*.142;
    const fork=[0,.36,.71,1].map(u=>skin(t+.14*u,a+side*(.018+.12*u),.007));
    tubule(mantle,fork,[.008,.005,.003,.0015],'velis_flesh',0x536060,5);
   }
  }
  const nerve=[.06,.12,.19,.25,.31].map(t=>skin(t,a));
  tubule(mantle,nerve,[.005,.011,.013,.009,.003],'velis_nacre',large?0xab9d80:0x67696b);
 }
 // A second narrow pearl rail travels round the coronal furrow. Each
 // section ends at a wedge of mantle rather than forming a perfect torus.
 for(let i=0;i<8;i++){
  const points=Array.from({length:15},(_,k)=>{
   const az=(i+(k+.22)/15)*turn/8;
   return skin(.16+.028*Math.sin(az*13),az,-.004);
  });
  tubule(mantle,points,[.004,.012,.008,.009,.004,.006,.010,.007,.004,.002],
   'velis_nacre',0xa1937c);
 }

 // Imbricated mineral fans grow out of the mesoglea in two offset whorls.
 // Their ends lift off the bell like a scallop valve. The gaps expose the
 // dark canals and keep the opening above the coronal groove uninterrupted.
 function shellFan(sector,lower){
  const rows=14,sides=24,phase=sector*2.39996;
  const az=(sector+(lower?.5:0))*turn/8+.028*Math.sin(phase);
  const rootT=lower?.57+.035*Math.sin(phase):.79+.026*Math.cos(phase);
  const edgeT=lower?.12:.29+.020*Math.sin(phase);
  const colors=[],coords=[];
  const cold=new T.Color(lower?0x425969:0x506273);
  const shell=new T.Color(sector%3===0?0xc1bba8:0xa3bec3);
  const color=new T.Color();
  const g=ringSurface(rows,sides,(t,angle)=>{
   const x=Math.cos(angle),face=Math.sin(angle),width=Math.abs(x);
   const dorsal=Math.max(0,face);
   const yaw=.047*Math.sin(phase+2.6*t)+.055*t*(lower?-1:1);
   const spread=(lower?.245:.205)*(.38+.81*Math.sin(t*2.04))*(1+.07*Math.sin(phase));
   const a=az+yaw+x*spread;
   // The distal corners round back while the narrow, uneven center cleft
   // divides two raised palisades on each plate.
   const s=t*(1-.18*width**3-.12*Math.exp(-32*x*x)*t*t);
   const raised=Math.sin(Math.PI*s);
   const localT=rootT+(edgeT-rootT)*s;
   const flutes=.5+.5*Math.cos((width*3.5+.13*s)*Math.PI*2);
   const rise=-.048*(1-smooth(t/.16))+.007+.016*raised+(lower?.23:.12)*s*s+
    dorsal*(.022+.049*flutes+.023*raised)*(1-.68*width);
   const p=skin(localT,a);
   p.add(radial(a,rise+(lower?.070:.030)*s*s,.75*rise-.035*width*s));
   if(lower)p.y-=.14*s*s;
   // Dark socket, chipped silver lip and silken striae remain in the
   // vertex pigment underneath the charted mother-of-pearl finish.
   const lip=smooth((t-.75)/.25),keel=dorsal*(.25+.75*flutes);
   color.copy(cold).lerp(shell,.16+.35*keel+.28*lip+.12*t);
   colors.push(color.r,color.g,color.b);
   coords.push(.5+.5*x,1-t);
   return p;
  });
  // Stitch the two faces along the scalloped free edge so each valve has
  // a solid lip even at oblique angles. Its proximal end sinks into skin.
  const index=Array.from(g.index.array),last=rows*sides;
  for(let j=0;j<sides/2;j++){
   const top=last+j,next=top+1,back=last+(sides-j)%sides,backNext=last+sides-j-1;
   if(j>0)index.push(top,next,back);
   if(j+1<sides/2)index.push(next,backNext,back);
  }
  g.setIndex(index);
  g.computeVertexNormals();
  g.setAttribute('color',new T.Float32BufferAttribute(colors,3));
  g.setAttribute('uv',new T.Float32BufferAttribute(coords,2));
  add(mantle,g,'velis_scute',0xffffff);
 }
 for(let i=0;i<8;i++){
  shellFan(i,false);
  shellFan(i,true);
 }

 // Eight suspended septa run beneath the coronal furrow. Each folded vane
 // enlarges toward the outer bell, where its last pale filament is visible
 // through the gap between adjacent lappets.
 for(let i=0;i<8;i++){
  const az=(i+.94)*turn/8,phase=i*2.39996;
  function lamella(t,a){
   const sinT=Math.sin(Math.PI*t),lobe=1-.5*t;
   const radius=.56+.89*t+.025*Math.cos(2.4*t+phase);
   const turnAt=az-.17*(1-t)+.099*Math.sin(Math.PI*1.3*t+phase);
   const leafDepth=(.055+.235*sinT)*lobe;
   const side=Math.sin(a)*(.020+.049*sinT)+.036*Math.sin(10.*t+phase)*sinT*Math.cos(a);
   const p=radial(turnAt,radius,-.064-.105*t-.115*sinT+leafDepth*Math.cos(a));
   p.addScaledVector(radial(turnAt+Math.PI/2,1,0),side);
   return p;
  }
  add(mantle,ringSurface(13,12,lamella),'velis_flesh',i%3===0?0x787284:0x4f7080);
  const seam=Array.from({length:8},(_,j)=>lamella(j/7,Math.PI));
  tubule(mantle,seam,[.003,.009,.012,.008,.003],'velis_nacre',0x91aaab,5);
 }

 // The lens faces upward and slightly forward. Its fibrous iris and black
 // elongated pupil stay legible from either side of the overhead camera.
 const socket=joint(mantle,0,.855,.234);
 socket.rotation.x=.459;
 add(socket,ringSurface(14,88,(t,a)=>{
  const arch=1-.27*Math.pow(Math.sin(a),2),fade=1-t;
  const radius=.289+.425*t;
  return vec(Math.sin(a)*radius,.122-.255*t*t+.052*Math.sin(Math.PI*t)+.020*fade*Math.cos(3*a),
   Math.cos(a)*radius*.85*arch);
 }),'velis_flesh',0x2d3034);
 add(socket,ringSurface(8,88,(t,a)=>{
  const r=.438+.148*t, y=.072+.064*Math.sin(Math.PI*t), arch=1-.33*Math.pow(Math.sin(a),2);
  return vec(Math.sin(a)*r*1.07,y+.018*Math.sin(3*a+t),Math.cos(a)*r*.80*arch);
 }),'velis_flesh',0x343338);
 for(let i=0;i<32;i++){
  const a=turn*i/32;
  const roots=Array.from({length:5},(_,k)=>{
   const u=k/4,b=a+u*(.058+.091*Math.sin(a*7));
   return vec(Math.sin(b)*(.475+.14*u),.10-.092*u*u+.035*Math.sin(u*Math.PI),
    Math.cos(b)*(.361+.115*u));
  });
  tubule(socket,roots,[.009,.013,.010,.005,.0015],'velis_nacre',i%3?0x6d6458:0x9c8d78,6);
 }
 const iris=joint(socket,0,.122,0);
 oval(iris,vec(),[.443,.181,.367],'velis_iris',0x809698);
 for(let i=0;i<35;i++){
  const a=turn*i/52+.018*Math.sin(i*3.1);
  const path=Array.from({length:6},(_,j)=>{
   const u=j/5,r=.49+u*.42;
   const f=a+.10*Math.sin(Math.PI*u+i*.6)*u;
   return vec(Math.sin(f)*r*.443,.183*Math.sqrt(1-r*r)+.003,Math.cos(f)*r*.367);
  });
  tubule(iris,path,[.003,.004,.003,.002,.0015,.0008],'velis_nacre',
   i%4===0?0x998e73:i%3===0?0x576568:0x6e7979,5);
 }
 // A shallow, transverse aperture follows the actual corneal curvature.
 // Its gently scalloped centerline bends at the two ends of the slit.
 const corneaY=(x,z)=>.181*Math.sqrt(1-(x/.443)**2-(z/.367)**2);
 function cornealPatch(rows,sides,point,role,tint) {
  const p=point(0,0),xyz=[p.x,p.y,p.z],index=[];
  for(let row=1;row<=rows;row++){
   for(let i=0;i<sides;i++){
    const at=point(row/rows,i*turn/sides);
    xyz.push(at.x,at.y,at.z);
    const edge=1+(row-1)*sides+i,next=1+(row-1)*sides+(i+1)%sides;
    if(row===1)index.push(0,next,edge);
    else index.push(edge-sides,next-sides,edge,next-sides,next,edge);
   }
  }
  const surface=new T.BufferGeometry();
  surface.setAttribute('position',new T.Float32BufferAttribute(xyz,3));
  surface.setIndex(index);surface.computeVertexNormals();
  add(iris,surface,role,tint);
 }
 cornealPatch(5,44,(r,a)=>{
  const s=r*Math.cos(a),x=.150*s,z=.014*Math.cos(turn*s)+.035*r*Math.sin(a);
  const lift=.006*(1-r*r)-.0018*r**4;
  return vec(x,corneaY(x,z)+lift,z);
 },'velis_pupil',0x070c10);
 // A narrow reflected edge sits on the wet iris, clear of the pupil.
 cornealPatch(3,18,(r,a)=>{
  const long=.022*r*Math.cos(a),across=.0045*r*Math.sin(a);
  const x=-.105+long,z=.068+across+.24*long;
  return vec(x,corneaY(x,z)+.0023*(1-r*r)-.0007*r*r,z);
 },'velis_nacre',0x9ca9aa);
 // Shingled lids move from a low seam over the pearl into the surrounding
 // hood. Their folding geometry is keyed separately from the lens.
 const lids=[];
 for(const side of [-1,1]){
  const lid=joint(socket,0,.115,side*.018);lids.push(lid);
  const xyz=[],idx=[],rows=12,cols=48;
  for(let v=0;v<=rows;v++){
   for(let x=0;x<=cols;x++){
    const u=-.999+1.998*x/cols, arch=Math.sqrt(1-u*u),s=v/rows;
    xyz.push(u*.478,.012+arch*(.238*Math.cos(s*1.45)),side*arch*(.001+.397*Math.sin(s*1.45)));
    if(v&&x){
     const h=v*(cols+1)+x, quad=[h-cols-2,h-cols-1,h-1,h-cols-1,h,h-1];
     idx.push(...(side>0?quad.reverse():quad));
    }
   }
  }
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(xyz,3));g.setIndex(idx);g.computeVertexNormals();
  add(lid,g,'velis_flesh',0x292f36);
  const seam=Array.from({length:17},(_,j)=>{
   const u=(j-8)/8*.998;return vec(u*.479,.015+.239*Math.sqrt(1-u*u),side*.004);
  });
  tubule(lid,seam,[.004,.009,.012,.009,.004],'velis_nacre',0x897f71);
 }

 // Four thick folded oral curtains hang from the manubrium. Each link has
 // the same sampled cross section at the joint for a continuous silhouette.
 for(let arm=0;arm<4;arm++){
  const az=arm*turn/4+.35;
  const axis=t=>{
   const reach=1.30+.13*Math.cos(arm*2.4);
   const sag=.13-1.25*t+.70*t*t*t+.09*t*Math.sin(arm*2.7);
   const p=radial(az+.77*t,.29+reach*t+.21*Math.sin(2.4*Math.PI*t+arm*.4)*t,sag);
   p.z-=.64*t*t;
   return p;
  };
  const right=radial(az+Math.PI/2,1,0),out=radial(az,1,0);
  let parent=pendant,last=vec();
  for(let link=0;link<3;link++){
   const begin=link/3,end=(link+1)/3,origin=axis(begin);
   const delta=origin.clone().sub(last),bone=joint(parent,delta.x,delta.y,delta.z);
   const membrane=(t,a)=>{
    const s=begin+(end-begin)*t;
    const width=.36*Math.pow(1-s,.54)+.006;
    const curl=Math.cos(a)*width,frill=Math.sin(s*25+arm+a*.55)*Math.abs(Math.cos(a))**3;
    return axis(s).sub(origin).addScaledVector(right,curl*(1+.22*frill))
     .addScaledVector(out,Math.sin(a)*width*.28+.095*frill*Math.sin(Math.PI*s));
   };
   add(bone,ringSurface(12,24,membrane),'velis_frill',arm%2?0x7d738a:0x668694);
   for(const a of [0,Math.PI]){
    const edge=Array.from({length:6},(_,j)=>membrane(j/5,a));
    const thick=.012*(1-begin)+.002;
    tubule(bone,edge,[thick*.8,thick*1.14,thick*.62],'velis_nacre',0xb7b7a9,5);
   }
   swimmers.push({node:bone,arm,link,oral:true});
   parent=bone;last=origin;
  }
 }
 // Marginal feelers drift out from beneath the bell. Bent tubular chains
 // taper into the water with smaller pinnae along the longest strands.
 for(let arm=0;arm<16;arm++){
  const az=arm*turn/16+.05,extent=.77+.40*(.5+.5*Math.cos(arm*2.62));
  const plume=(arm%4===0?.81:arm%4===2?.51:.23)+.09*Math.sin(arm*2.3);
  const axis=t=>radial(az+.24*Math.sin(t*6+arm)*t,1.06+.28*Math.sin(Math.PI*t)+plume*t,-.056-extent*t);
  let last=vec(),parent=pendant;
  for(let link=0;link<2;link++){
   const t0=link*.5,start=axis(t0),offset=start.clone().sub(last),bone=joint(parent,offset.x,offset.y,offset.z);
   const path=Array.from({length:8},(_,j)=>axis(t0+.5*j/7).sub(start));
   tubule(bone,path,link?[.016,.011,.007,.002]:[.029,.025,.02,.016],'velis_flesh',arm%2?0x596572:0x799499,8);
   if(arm%2===0){
    for(let i=0;i<3;i++){
     const t=t0+.12+i*.135,p=axis(t).sub(start);
     const feather=radial(az+.7,.088*(1-t)+.02,-.082);
     tubule(bone,[p,p.clone().addScaledVector(feather,.65),p.clone().add(feather).add(vec(0,-.045,0))],
      [.009,.006,.001],'velis_nacre',0x819d9c,5);
    }
   }
   swimmers.push({node:bone,arm,link,oral:false});
   last=start;parent=bone;
  }
 }
 finish();
 root.userData.poseClip=(clip,u)=>{
  const phase=u*turn;
  const opening=clip==='gaze'?smooth((u-.302)/.073):
   clip==='cast'?.12+.75*Math.sin(Math.PI*u):.065+.025*Math.cos(phase);
  const beat=Math.sin(phase),stride=clip==='walk'?1:0;
  mantle.position.y=floatHeight+(.044+stride*.025)*beat;
  mantle.scale.set(1+.036*beat,1-.075*beat,1+.036*beat);
  mantle.rotation.x=-.028*Math.cos(phase)-stride*.083;
  for(let i=0;i<2;i++){
   const side=i*2-1;
   lids[i].rotation.x=side*opening*.29;
   lids[i].scale.set(1,1-.29*opening,1-.20*opening);
   lids[i].position.z=side*(.008+.127*opening);
  }
  iris.scale.set(1,.83+.27*opening,1);
  for(const w of swimmers){
   const k=w.oral?.093:.115,drift=phase-w.link*.56+w.arm*(w.oral?1.57:.84);
   w.node.rotation.x=k*Math.sin(drift)-stride*.095;
   w.node.rotation.z=k*.86*Math.cos(drift)-.035*opening*Math.cos(w.arm);
  }
 };
 root.userData.animate=()=>{};
 root.userData.poseClip('idle',0);
 return root;
}
