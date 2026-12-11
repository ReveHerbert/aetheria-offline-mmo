// Meshes in a figure use local +Z as forward. Fixed details are baked into
// a single vertex-colored surface per joint, keeping the draw cost predictable.
function realmFigure(T,a,hero,familiar,grain){
 const root=new T.Group(),V=(x,y,z)=>new T.Vector3(x,y,z),joints=[],animated=[];
 const metal=0xa7aeb1,bronze=0xad9165,iron=0x303b49,bone=0xbebba7,shade=0x101b26;
 const up=V(0,1,0);
 function pivot(parent,x=0,y=0,z=0){
  const node=new T.Group();node.position.set(x,y,z);parent.add(node);
  const batch={node,pos:[],normal:[],color:[],regions:[]};joints.push(batch);return batch
 }
 function shape(b,geom,c,pos=[0,0,0],scale=[1,1,1],q){
  const g=geom.index?geom.toNonIndexed():geom;
  const col=new T.Color(c);g.scale(...scale);if(q)g.applyQuaternion(q);
  g.translate(...pos);
  const {position,normal}=g.attributes;
  const clothTint=[0x334d60,0x596f81,0x303754,0x455757,0x303c45,0x202731,0x172b3b,0x5c6e7c,shade].includes(c);
  const metalTint=[metal,bronze,iron,0xd4d8c8,0xc0ad81,0xa3adb0].includes(c);
  const wingTint=[0x546876,0x42778a,0x423742].includes(c);
  const region=a.bellDiver?bellDiverRegion(c):clothTint?3:metalTint?2:wingTint?1:a.species||a.mount>=0?0:4;
  for(let i=0;i<position.count;i++){
   b.pos.push(position.getX(i),position.getY(i),position.getZ(i));
   b.normal.push(normal.getX(i),normal.getY(i),normal.getZ(i));
   const x=position.getX(i),y=position.getY(i),ny=normal.getY(i);
   const f=a.bellDiver?bellDiverPigment(region,x,y,position.getZ(i),ny):1+.087*Math.sin(16*y+x*8)+ny*.08;
   b.color.push(col.r*f,col.g*f,col.b*f)
   b.regions.push(region,0)
  }
  g.dispose();if(g!==geom)geom.dispose()
 }
 function sweep(b,pts,r,c,segments=5){
  const path=new T.CatmullRomCurve3(pts.map(pt=>V(...pt)));
  shape(b,new T.TubeGeometry(path,Math.max(4,pts.length*2),r,segments,false),c)
 }
 function oval(b,pos,size,c,tilt=0){
  shape(b,new T.SphereGeometry(1,12,8),c,pos,size,new T.Quaternion().setFromAxisAngle(V(1,0,0),tilt))
 }
 function shaft(b,s,e,r0,r1,c,n=8){
  const p=V(...s),v=V(...e).sub(p);
  shape(b,new T.CylinderGeometry(r1,r0,v.length(),n),c,p.addScaledVector(v,.5).toArray(),[1,1,1],new T.Quaternion().setFromUnitVectors(up,v.normalize()))
 }
 function cloth(b,rows,color,folds=0,n=48){
  const pts=[],idx=[];
  rows.forEach(([y,w,d,z=0,curl=0],j)=>{
   for(let i=0;i<n;i++){
    const u=i*TAU/n,k=1+folds*(Math.sin(u*11+j*.26)+.43*Math.sin(u*19));
    pts.push(Math.sin(u)*w*k,y+curl*Math.cos(u),z+Math.cos(u)*d*k);
    if(j){const l=(j-1)*n+i,r=(j-1)*n+(i+1)%n;idx.push(l,r,l+n,r,r+n,l+n)}
   }
  });
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(pts,3));g.setIndex(idx);g.computeVertexNormals();shape(b,g,color)
 }
 function glow(node,pos,c,r){
  const m=new T.Mesh(new T.OctahedronGeometry(r,1),new T.MeshBasicMaterial({color:c}));
  m.position.set(...pos);m.scale.y=1.65;node.add(m);return m
 }
 function wizard(parent,look,ride){
  const gown=[0x334d60,0x596f81,0x303754,0x455757,0x303c45,0x202731][look];
  const edge=hero?0xc0ad81:look%2?metal:0x9b865e;
  const trim=hero?0xd4d8c8:0xa3adb0;
  const b=pivot(parent,0,ride?.79:0,ride?-.12:0);
  // Keep the original material coordinates while giving the coat, neck and
  // forearms real hinge points. The upright meshes meet beneath the belt.
  function hinge(parent,x,y,z){
   const joint=pivot(parent,x,y,z);joint.drawOffset=V(-x,-y,-z);
   joint.node.userData.restoreFromFall=true;return joint
  }
  const hipY=1.062,coat=hinge(b.node,0,hipY,0),head=hinge(b.node,0,1.598,0);
  const fallenLimbs=[];
  const hem=ride?.57:.155;
  cloth(coat,[[hem,.45,.39,-.07,.024],[hem+.05,.46,.39,-.07],[.86,.272,.215],[1.075,.193,.166]],gown,.056);
  cloth(coat,[[hem+.035,.462,.398,-.07],[hem+.064,.462,.397,-.07]],edge,.035);
  cloth(b,[[1.049,.199,.172],[1.09,.185,.16],[1.33,.254,.175],[1.49,.292,.184],[1.6,.142,.135]],gown,.056);
  cloth(b,[[1.014,.21,.186],[1.094,.208,.18]],iron,.01);
  cloth(b,[[1.02,.216,.19],[1.037,.216,.19]],edge);
  const cloak=pivot(b.node,0,1.52,-.122);
  cloth(cloak,[[hem-1.49,.53,.215,-.285,.056],[hem-1.41,.51,.21,-.255],[ -.71,.311,.144,-.138],[-.2,.325,.134,-.026],[.014,.32,.115],[.093,.165,.082]],look===1?0x5c6e7c:0x172b3b,.093);
  for(const s of [-1,1]){
   if(!ride){
    const boot=pivot(coat.node,s*.139,.55-hipY,.018);
    boot.node.userData.restoreFromFall=true;
    shaft(boot,[0,0,0],[0,-.389,.035],.088,.069,0x343135);
    oval(boot,[0,-.452,.09],[.096,.098,.199],0x383338,-.07);
    shaft(boot,[0,-.26,.013],[0,-.228,.01],.093,.092,0x766957);
    animated.push((t,m,w)=>{boot.node.rotation.x=s*w*.53;boot.node.position.y=.55-hipY+Math.max(0,s*w)*.051});
    fallenLimbs.push(()=>{
     boot.node.rotation.set(s<0?.93:.14,s*.18,s<0?-.2:.09);
     boot.node.position.z=s<0?.21:.045
    });
   }
   sweep(b,[[s*.116,1.54,.166],[s*.078,1.27,.191],[s*.065,1.06,.186]],.012,edge);
   sweep(coat,[[s*.065,1.06,.186],[s*.112,.69,.245],[s*.173,hem+.08,.319]],.012,edge);
   sweep(cloak,[[s*.19,.01,-.099],[s*.11,-.19,-.165],[0,-.32,-.205]],.012,edge);
   oval(b,[s*.278,1.469,.008],[.152,.105,.198],iron);
   for(let i=0;i<3;i++){
    const X=s*(.267+i*.048),Y=1.552-i*.053;
    shaft(b,[X,Y,.16],[s*(.355+i*.06),Y+.066,-.138],.073,.008,i===1?edge:trim,6)
   }
   const arm=pivot(b.node,s*.293,1.465,.011);
   const forearm=hinge(arm.node,s*.087,-.326,-.06);
   shaft(arm,[0,0,0],[s*.087,-.326,-.06],.113,.092,gown);
   shaft(forearm,[s*.087,-.326,-.06],[s*.133,-.398,.204],.099,.14,gown);
   shaft(forearm,[s*.13,-.39,.175],[s*.134,-.398,.203],.14,.145,edge);
   oval(forearm,[s*.148,-.39,.258],[.061,.079,.084],iron);
   if(s===1){
    const staff=pivot(forearm.node,-s*.087,.326,.06);
    root.userData.fallStaff=staff.node;
    staff.node.userData.restoreFromFall=true;
    shaft(staff,[.102,-1.052,.23],[.201,.637,.295],.023,.019,bronze);
    shaft(staff,[.184,.476,.285],[.203,.674,.295],.028,.051,metal);
    for(const dir of [-1,1]){
     sweep(staff,[[.202,.575,.295],[.2+dir*.129,.778,.296],[.2+dir*.075,.944,.293]],.016,edge);
     shaft(staff,[.2+dir*.097,.83,.295],[.2+dir*.054,1.028,.295],.026,0,trim)
    }
    const gem=glow(staff.node,[.205,.79,.295],[0xb5ebff,0xffd99d,0x80ffe3][a.aura]||0xb5ebff,.063);
    animated.push((t,m)=>{gem.rotation.y=t;gem.scale.y=1.65+Math.max(0,a.cast||0)*2});
    root.userData.placeFallenStaff=()=>{
     b.node.updateWorldMatrix(true,true);
     const rest=new T.Matrix4().makeRotationY(.32).multiply(new T.Matrix4().makeRotationZ(-.19));
     rest.setPosition(.65,1.0,-.52);
     // The staff has slipped out of the hand and rests along the outer hip.
     const local=new T.Matrix4().copy(forearm.node.matrixWorld).invert().multiply(b.node.matrixWorld).multiply(rest);
     local.decompose(staff.node.position,staff.node.quaternion,staff.node.scale)
    }
   }
   fallenLimbs.push(()=>{
    // The lower arm opens onto the floor. The opposite forearm folds across the ribs.
    arm.node.rotation.set(s<0?-.57:-.5,s<0?-.40:.55,s<0?-.80:.36);
    forearm.node.rotation.set(s<0?-.10:-.85,s<0?.20:-1.05,s<0?-.42:.3)
   });
   animated.push((t,m,walk,cast)=>{arm.node.rotation.x=-cast*(s===1?.96:1.32)+walk*s*.16;arm.node.rotation.z=s*(.08+cast*.21)})
  }
  oval(b,[0,1.615,-.015],[.259,.088,.212],look===0?0x94948c:iron);
  oval(head,[0,1.735,.017],[.122,.158,.131],look===5?iron:0xa48d7a);
  if(look<4){
   shaft(head,[0,1.79,.139],[0,1.709,.184],.021,.028,0x927c6c);
   for(const s of [-1,1]){
    shaft(head,[s*.012,1.76,.154],[s*.105,1.776,.11],.018,.012,look===0?bone:iron);
    oval(head,[s*.05,1.741,.136],[.023,.008,.01],shade);
    sweep(head,[[s*.108,1.8,.025],[s*.128,1.716,-.048],[s*.17,1.593,-.078],[s*.177,1.488,-.121]],.036,look===0?bone:0x635749)
   }
  }
  if(look===0||look===4){
   for(let i=-3;i<=3;i++){
    const x=i*.034;
    shaft(head,[x,1.693,.122-Math.abs(x)*.32],[x*.65,1.315+Math.abs(x)*1.3,.227],.049,.005,i%2?0xa9a89f:bone)
   }
  }
  if(look===0||look===2){
   cloth(head,[[1.799,.368,.343,-.035,-.028],[1.825,.359,.326,-.045,-.035],[1.86,.17,.159,-.023],[1.992,.123,.116,-.053],[2.12,.071,.077,-.13],[2.19,.031,.04,-.23],[2.192,.001,.001,-.335]],gown,.039);
   cloth(head,[[1.84,.184,.174,-.029],[1.864,.178,.169,-.029]],edge)
  }else if(look===1||look===3){
   oval(head,[0,1.736,-.082],[.152,.22,.152],look===1?bone:shade);
   for(let i=-3;i<=3;i++){
    const x=i*.047;shaft(head,[x,1.797,.141-Math.abs(x)*.7],[x*1.52,2.104-Math.abs(x)*.92,-.095],.038,0,edge)
   }
   if(look===3)oval(head,[0,1.755,.063],[.146,.053,.108],iron)
  }else{
   cloth(head,[[1.54,.237,.204,-.044],[1.755,.17,.166,-.026],[1.892,.129,.15,-.034],[1.987,.036,.048,-.118],[2,.005,.01,-.166]],shade,.041);
   oval(head,[0,1.732,.14],[.119,.162,.065],look===5?0x65727a:0x353c3e);
   shaft(head,[0,1.851,.194],[0,1.59,.204],.028,.004,edge)
  }
  animated.push((t,m,walk,cast)=>{cloak.node.rotation.x=(m?.045*Math.cos(t*2.7):0)+Math.abs(walk)*.125;b.node.rotation.x=cast*.09;b.node.position.y=(ride?.79:0)+(m?.012*Math.sin(2*t):0)+Math.abs(walk)*.019})
  if(!ride){
   function fabricStretch(panel){
    const children=panel.node.children.slice(),stretch=pivot(panel.node).node;
    for(const child of children)stretch.add(child);
    panel.surfaceNode=stretch;
    stretch.userData.restoreFromFall=true;return stretch
   }
   const coatFold=fabricStretch(coat),capeFold=fabricStretch(cloak);
   root.userData.fallPivot=parent;
   parent.userData.restoreFromFall=true;
   root.userData.fallPose=()=>{
    head.node.rotation.set(.16,-.65,-.14);
    coat.node.rotation.set(-.42,.12,-.20);
    coatFold.scale.set(1.16,.83,.78);
    cloak.node.rotation.set(-.10,-.24,.24);
    cloak.node.position.z=.05;
    capeFold.scale.set(1.28,.95,.38);
    for(const pose of fallenLimbs)pose();
    root.userData.placeFallenStaff()
   }
  }
 }
 // Sweep elliptical sections along a curving spine. The dorsal vector follows
 // each tangent so a neck, a brow ridge and a tail can share the same skin.
 function spine(b,profile,c,n=12){
  const pos=[],idx=[],centers=profile.map(s=>V(...s)),axis=V(1,0,0);
  for(let j=0;j<profile.length;j++){
   const [,,,w,h]=profile[j],dir=centers[Math.min(j+1,centers.length-1)].clone().sub(centers[Math.max(0,j-1)]).normalize();
   const vertical=dir.clone().cross(axis).normalize();
   for(let i=0;i<n;i++){
    const u=i*TAU/n;
    pos.push(...centers[j].clone().addScaledVector(axis,Math.cos(u)*w).addScaledVector(vertical,Math.sin(u)*h).toArray());
    if(j){const l=(j-1)*n+i,r=(j-1)*n+(i+1)%n;idx.push(l,r,l+n,r,r+n,l+n)}
   }
  }
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(pos,3));g.setIndex(idx);g.computeVertexNormals();shape(b,g,c)
 }
 function web(b,edges,base,c,sag){
  const pos=[],idx=[],n=7;
  for(let j=0;j<edges.length-1;j++){
   const l=V(...edges[j]),r=V(...edges[j+1]),o=V(...base);
   for(let k=0;k<=n;k++){
    const t=k/n,tip=l.clone().lerp(r,t),arc=Math.sin(Math.PI*t);
    tip.lerp(o,.17*arc);
    for(let i=0;i<=n;i++){
     const v=i/n,pt=o.clone().lerp(tip,v);pt.y+=sag*arc*v+.089*Math.sin(Math.PI*v)*arc;
     const old=pos.length/3;pos.push(...pt.toArray());
     if(k&&i)idx.push(old-1,old-n-1,old,old-n-2,old-n-1,old-1)
    }
   }
  }
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(pos,3));g.setIndex(idx);g.computeVertexNormals();shape(b,g,c)
 }
 function drake(b,type,riding){
  const isVaelora=a.boss&&type==='D'&&run.site===17;
  const pale=type==='W',sea=type==='S',skin=pale?0x8198a4:sea?0x295361:0x344354;
  const scale=pale?0xcbc8b5:sea?0x77acaf:0x8498a9;
  const horn=pale?0xc1bba3:0x918675,fin=pale?0x546876:sea?0x42778a:0x423742;
  const torso=[[.92,.17,-2.62,.007,.012],[.64,.26,-2.19,.087,.11],[.14,.46,-1.7,.157,.16],[-.04,.63,-1.25,.27,.25],[0,.78,-.77,.47,.42],[0,.95,-.22,.47,.39],[0,1.04,.23,.55,.49],[0,1.09,.57,.45,.46]];
  if(isVaelora){
   torso.push([0,1.18,.73,.285,.255],[0,1.23,.77,.09,.09]);
   root.userData.breathHead=sculptVaeloraHead({T,parent:b.node,pivot,spine,shape,sweep,oval,shaft,glow})
  }else{
   torso.push([0,1.29,.79,.292,.29],[0,1.54,.9,.248,.251],[0,1.65,1.18,.212,.21]);
   spine(b,[[0,1.7,.92,.16,.17],[0,1.725,1.135,.3,.286],[0,1.702,1.376,.262,.225],[0,1.631,1.555,.175,.132],[0,1.605,1.866,.137,.118],[0,1.593,1.947,.064,.043]],skin,14);
   spine(b,[[0,1.499,1.155,.173,.155],[0,1.452,1.489,.154,.064],[0,1.441,1.836,.121,.043],[0,1.47,1.91,.013,.018]],scale)
  }
  spine(b,torso,skin,18);
  for(let i=0;i<15;i++){
   const z=-1.582+i*.166,y=.636+Math.sin(i*.108)*.91+.091*Math.sin(i*.41);
   if(riding&&Math.abs(z)<.49)continue;
   const x=.061+.092*Math.sin(i*.217);
   oval(b,[0,y-.029,z],[x,.073,.189],i%3?scale:horn,-.18);
   shaft(b,[0,y,z],[0,y+.144+.061*Math.cos(i*.94),z-.182],.048,.002,scale,6)
  }
  for(const s of [-1,1]){
   for(let j=0;j<3;j++)for(let i=0;i<8;i++){
    const z=-.967+i*.196+j*.064,side=.311+.068*j+.05*Math.sin(i*.571);
    oval(b,[s*side,.975+.042*i-.099*j,z],[.096,.089,.147],(i+j)%3?skin:scale,-.25)
   }
   if(!isVaelora){
   const temple=[s*.185,1.868,1.16],joint=[s*.405,2.079,.75];
   shaft(b,temple,joint,.118,.053,horn);
   shaft(b,joint,[s*.463,2.287,.459],.055,.001,bone);
   shaft(b,[s*.144,1.868,1.61],[s*.364,1.937,1.038],.038,.106,scale);
   shaft(b,[s*.205,1.567,1.294],[s*.57,1.665,.838],.115,.002,horn);
   glow(b.node,[s*.252,1.765,1.424],pale?0xb7ecff:0xffbb75,.035);
   for(let i=0;i<5;i++){
    const z=1.48+i*.082;shaft(b,[s*(.164-i*.008),1.553,z],[s*(.15-i*.007),1.464+.04*(i%2),z+.025],.018,.001,bone)
   }
   }
   for(let i=0;i<9;i++){
    const t=i/8,z=-1.52+2.35*t,y=.62+Math.sin(t*1.72)*.89;
    if(riding&&Math.abs(z)<.43)continue;
    shaft(b,[s*(.146+.192*Math.sin(t*3)),y-.13,z],[s*(.27+.26*Math.sin(t*3)),y+.086,z-.219],.089,.008,i%2?scale:horn)
   }
   if(!sea)for(const dir of [-1,1]){
    const z=dir*.62,leg=pivot(b.node,s*.362,.921,z);
    if(isVaelora){
     oval(leg,[s*.066,.048,-dir*.036],[.286,.328,.318],skin,-dir*.36);
     spine(leg,[[s*.012,.15,.028,.213,.23],[s*.14,-.07,-dir*.072,.232,.207],
       [s*.26,-.227,-dir*.173,.174,.15],[s*.34,-.339,-dir*.17,.123,.113],
       [s*.379,-.494,-dir*.091,.108,.107],[s*.405,-.614,-dir*.037,.084,.085]],skin,14)
    }
    shaft(leg,[0,0,0],[s*.338,-.285,-dir*.205],.244,.159,skin);
    shaft(leg,[s*.338,-.285,-dir*.205],[s*.449,-.739,.027],.146,.095,scale);
    oval(leg,[s*.457,-.8,.136],[.166,.084,.228],skin);
    for(let j=-1;j<2;j++)shaft(leg,[s*.45+j*.084,-.8,.216],[s*.47+j*.149,-.897,.394-Math.abs(j)*.04],.056,0,horn);
    animated.push((t,m,w)=>{leg.node.rotation.x=s*dir*w*.264})
   }
   const wing=pivot(b.node,s*.361,1.262,.316);
   const tips=sea?[[s*.55,.08,.28],[s*1.17,.145,-.31],[s*.713,.07,-.65],[s*.333,0,-1.01]]:
    [[s*1.05,.73,.865],[s*2.559,1.128,.63],[s*2.97,1.06,-.763],[s*2.64,.718,-1.643],[s*1.8,.276,-2.05],[s*.69,.003,-1.902],[0,-.183,-1.063]];
   const wrist=sea?[0,0,0]:[s*.975,.698,.436];
   web(wing,tips,wrist,fin,-.154);
   if(!sea){
    web(wing,[[0,0,0],tips[0],tips[1]],wrist,fin,.11);
    web(wing,[tips.at(-1),[0,0,0]],wrist,fin,.09);
    shaft(wing,[0,0,0],wrist,.145,.081,skin);
    shaft(wing,wrist,[s*1.15,.975,1.197],.078,.001,horn)
   }
   tips.forEach((tip,i)=>{
    const mid=wrist.map((v,j)=>v*.56+tip[j]*.44);
    mid[1]+=.019;
    shaft(wing,wrist,mid,i===1?.088:.051,.033,isVaelora?skin:i===1?horn:scale,7);
    shaft(wing,mid,tip,.034,.006,isVaelora?0x62707a:i===1?horn:scale,6);
    if(!sea&&i>0&&i<6)shaft(wing,tip,tip.map((v,j)=>v+(v-mid[j])*.124-(j===1?.063:0)),.022,.001,bone,6)
   });
   animated.push((t,m,w,cast)=>{
    wing.node.rotation.z=s*((sea?.08:riding?.34:isVaelora?.43:.027)+(m?Math.sin(t*(familiar?7:2.17))*(familiar?.445:.073):0)+cast*.123);
    if(isVaelora){wing.node.rotation.y=s*(.47-cast*.31);wing.node.scale.x=.84+cast*.13}
   })
  }
  if(riding){
   oval(b,[0,1.275,-.136],[.42,.155,.39],0x432e27);
   for(const z of [-.462,.221])sweep(b,[[-.468,.91,z],[-.339,1.271,z],[0,1.38,z],[.339,1.271,z],[.468,.91,z]],.031,bronze)
  }
 }
 function manta(b){
  oval(b,[0,.963,0],[.624,.235,1.02],0x324f6b);
  for(const s of [-1,1]){
   const wing=pivot(b.node,s*.356,.983,0),tips=[[0,0,.812],[s*.647,.036,.646],[s*1.944,.409,-.404],[s*.833,-.119,-.489],[0,-.067,-.923]];
   web(wing,tips,[0,.093,.017],0x536d8f,-.076);
   sweep(wing,tips.slice(0,3),.038,0xa2c8d8);
   sweep(b,[[s*.419,.994,.239],[s*.469,1.093,.913],[s*.679,1.24,1.194]],.055,0x83a6ac);
   glow(b.node,[s*.374,1.1,.66],0xb8fdff,.032);
   animated.push((t,m)=>{wing.node.rotation.z=m?s*Math.sin(t*2.4)*.24:0})
  }
  sweep(b,[[0,1,-.551],[.046,.972,-1.311],[.3,.77,-1.94],[.238,.782,-2.745]],.036,0x73a6ac)
 }
 function crab(b){
  oval(b,[0,.524,.014],[.844,.421,.648],0x66544a);
  for(let j=-3;j<=3;j++){
   const x=j*.195,h=.929-x*x*.551;
   shaft(b,[x,h-.092,.35],[x*1.248,h+.046,-.481],.132,.014,j%2?0x978577:0x637687)
  }
  for(const s of [-1,1]){
   for(let i=0;i<4;i++){
    const z=.354-i*.278,leg=pivot(b.node,s*.434,.537,z);
    const bend=[s*(.663-i*.047),.129,z*.65];
    shaft(leg,[0,0,0],bend,.125,.098,0x667587);
    shaft(leg,bend,[s*(.91-i*.035),-.531,z*.912],.113,.004,bone);
    animated.push((t,m,w)=>{leg.node.rotation.x=w*.155*(i%2?1:-1)*s})
   }
   shaft(b,[s*.497,.48,.21],[s*.946,.437,.763],.199,.136,iron);
   oval(b,[s*.8,.575,.945],[.33,.23,.354],0x92745c);
   for(const y of [.5,.72])shaft(b,[s*.771,y,1.084],[s*.469,y===.5?.529:.687,1.411],.145,.01,bone);
   glow(b.node,[s*.296,.747,.553],0xf3c38c,.045)
  }
 }
 function medusa(b){
  cloth(b,[[.87,.634,.618],[1.018,.603,.573],[1.297,.483,.471],[1.466,.285,.283],[1.563,.009,.009]],0x518ca1,.054);
  cloth(b,[[.846,.635,.615],[.909,.648,.63]],0x9ac4b9,.049);
  glow(b.node,[0,1.484,0],0xbdffff,.119);
  for(let i=0;i<12;i++){
   const x=Math.cos(i*TAU/12),z=Math.sin(i*TAU/12);
   sweep(b,[[x*.37,1.462,z*.37],[x*.609,1.062,z*.609],[x*.609,.853,z*.609],[x*.372,.485,z*.372],[x*.55,.128+i%3*.065,z*.55]],.018,i%3?0x88afc8:0xb89c7a)
  }
  animated.push((t,m)=>{b.node.position.y=m?.134+.123*Math.sin(2*t):.14})
 }
 const mount=a.mount>=0,model=pivot(root);
 if(a.species==='C'&&a.bellDiver)sculptBellDiver({T,model,pivot,shape,oval,sweep,shaft,animated});
 else if(a.species==='C')crab(model);
 else if(a.species==='J')medusa(model);
 else if(familiar||a.species)drake(model,familiar?'W':a.species,false);
 else{
  if(mount){if(a.mount===1)manta(model);else drake(model,a.mount===0?'W':'S',true)}
  if(!a.noRider)wizard(model.node,a.look||0,mount)
 }
 const size=familiar?1.66:a.boss?(a.species==='D'?1.581:1.425):a.species?(a.species==='C'?.771:.804):hero?1.1:.973;
 root.scale.setScalar(size);
 const surface=new T.MeshStandardMaterial({vertexColors:true,metalness:.27,roughness:.719,side:T.DoubleSide,
  bumpMap:grain,bumpScale:.006,roughnessMap:grain});
 for(const b of joints){
  if(!b.pos.length)continue;
  const g=new T.BufferGeometry();
  const uv=new Float32Array(b.pos.length/3*2);
  for(let i=0;i<b.pos.length/3;i++){
   const x=b.pos[i*3],y=b.pos[i*3+1],z=b.pos[i*3+2];
   uv[2*i]=x*.81+z*.48;uv[2*i+1]=y*.83-z*.62
  }
  g.setAttribute('uv',new T.BufferAttribute(uv,2));
  g.setAttribute('uv1',new T.Float32BufferAttribute(b.regions,2));
  for(const [name,arr] of [['position',b.pos],['normal',b.normal],['color',b.color]])g.setAttribute(name,new T.Float32BufferAttribute(arr,3));
  const mesh=new T.Mesh(g,surface);if(b.drawOffset)mesh.position.copy(b.drawOffset);
  mesh.castShadow=true;mesh.receiveShadow=true;(b.surfaceNode||b.node).add(mesh);
  b.pos=b.normal=b.color=b.regions=null
 }
 root.userData.top=(mount?3.12:a.bellDiver?1.86:a.species==='C'?1.19:a.species==='J'?1.97:2.32)*size;
 root.userData.animate=(a,t,m)=>{
  const time=t+(a.seed||0),walk=m&&a.walk?Math.sin(a.walk*Math.PI):0;
  const cast=clamp((a.cast||0)*4,0,1);
  for(const fn of animated)fn(time,m,walk,cast);
  surface.emissive.setHex(a.hurt>0?0x411e17:a.freeze>0?0x276296:a.mark>0?0x0b3446:a.immune>0?0x123250:0);
  if(a.species&&a.species!=='J'&&!a.bellDiver)model.node.position.y=m?.027*Math.sin(time*2.181):0;
  if(a.dash>0)model.node.rotation.x=.279;else model.node.rotation.x=0
 };
 return root
}
