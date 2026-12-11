// Material IDs above the original figures' 0–4 are baked only for this animal.
const bellDiverShell=0x214c50,bellDiverRidge=0x3f6869,bellDiverEdge=0x71877b;
const bellDiverDeep=0x213437,bellDiverJoint=0x382f2a,bellDiverClaw=0x885845;
const bellDiverIvory=0xbba888,bellDiverChip=0x9c9172,bellDiverSuture=0x192f32;
function bellDiverRegion(c){
 if([0x887850,0x557578,0xac986e,0x303b49].includes(c))return 2;
 if([bellDiverDeep,bellDiverJoint,bellDiverSuture,0x293d41].includes(c))return 6;
 if(c===bellDiverClaw||c===0x663e34)return 7;
 if([bellDiverIvory,bellDiverChip,0x939789,0xb6a373].includes(c))return 8;
 return 5;
}
// Broad pigment fields in local model space stay anchored to each shell during
// the walk and cast. This avoids applying the dragon-scale normal map to chitin.
function bellDiverPigment(region,x,y,z,ny){
 const drift=Math.sin(x*6.2+z*9.4+Math.sin(z*12.3)*.65);
 const mottle=Math.sin(x*18+z*10-y*4.3)*Math.sin(z*15.3-y*11+x*2.7);
 if(region===5)return .86+.17*drift+.11*mottle+.12*ny;
 if(region===7)return .86+.12*drift+.08*mottle+.10*ny;
 return .95+.065*mottle+.07*ny;
}
// The Bell Diver is a deepwater decapod carrying a recovered sounding bell.
// The rendered model and its animation clips use the same articulated joints.
function sculptBellDiver({T,model,pivot,shape,oval,sweep,shaft,animated}){
 const shell=bellDiverShell,edge=bellDiverEdge,ridge=bellDiverRidge,deep=bellDiverDeep;
 const joint=bellDiverJoint,claw=bellDiverClaw,ivory=bellDiverIvory;
 const brass=0x887850,patina=0x557578,rim=0xac986e,iron=0x303b49;
 const vector=p=>new T.Vector3(...p);

 // Elliptical sections form continuous, tapering pieces of shell. The section
 // with the last small radius is a real closed tip, including on curved toes.
 function carve(batch,sections,color,sides=12){
  const points=[],indices=[];
  const centers=sections.map(p=>vector(p.slice(0,3)));
  sections.forEach((section,j)=>{
   const tangent=centers[Math.min(j+1,centers.length-1)].clone().sub(centers[Math.max(0,j-1)]).normalize();
   const lateral=new T.Vector3().crossVectors(new T.Vector3(0,1,0),tangent).normalize();
   const vertical=new T.Vector3().crossVectors(tangent,lateral).normalize();
   for(let i=0;i<sides;i++){
    const theta=i*2*Math.PI/sides;
    const p=centers[j].clone().addScaledVector(lateral,Math.cos(theta)*section[3])
     .addScaledVector(vertical,Math.sin(theta)*section[4]);
    points.push(p.x,p.y,p.z);
    if(j){
     const a=(j-1)*sides+i,b=(j-1)*sides+(i+1)%sides;
     indices.push(a,b,a+sides,b,b+sides,a+sides);
    }
   }
  });
  const end=(sections.length-1)*sides;
  for(let i=1;i<sides-1;i++)indices.push(0,i+1,i,end,end+i,end+i+1);
  const g=new T.BufferGeometry();
  g.setAttribute('position',new T.Float32BufferAttribute(points,3));
  g.setIndex(indices);g.computeVertexNormals();shape(batch,g,color);
 }
 function turn(batch,profile,color,offset=[0,0,0],sides=32){
  const g=new T.LatheGeometry(profile.map(([r,y])=>new T.Vector2(r,y)),sides);
  shape(batch,g,color,offset);
 }
 // Each acorn barnacle has six calcified plates, a chipped orifice and a pair
 // of recessed opercular valves. All parts stay in their host's joint batch.
 function barnacle(batch,center,normal,radius,phase){
  const surfaces=new Map();
  function face(color,a,b,c){
   if(!surfaces.has(color))surfaces.set(color,[]);
   surfaces.get(color).push(...a,...b,...c);
  }
  function point(angle,r,h){
   return [Math.sin(angle)*r*.90,h,Math.cos(angle)*r];
  }
  const mid=[];
  for(let i=0;i<12;i++){
   const angle=phase+i*Math.PI/6,flute=i%2?.055:-.055;
   const chip=i===2?.32:i===3?.16:0;
   const high=.70+.075*Math.sin(i*3+phase)-chip;
   mid.push([
    point(angle,1+flute,-.10),point(angle,.81+flute,.33),
    point(angle,.57+flute,high),point(angle,.415+flute*.32,high-.044),
    point(angle,.35,.20)
   ]);
  }
  for(let i=0;i<12;i++){
   const p=mid[i],q=mid[(i+1)%12];
   const wall=[0x939789,bellDiverChip,ivory][Math.floor(i/2)%3];
   for(let j=0;j<4;j++){
    const color=j===3?bellDiverJoint:j===2?ivory:wall;
    face(color,p[j],q[j],p[j+1]);face(color,q[j],q[j+1],p[j+1]);
   }
   face(bellDiverSuture,[0,.19,0],p[4],q[4]);
  }
  // Two low ridges enclose the opercular slit below the top of the orifice.
  for(const s of [-1,1]){
   const fore=[s*.04,.23,.27],aft=[s*.04,.23,-.27];
   const lip=[s*.09,.30,0],outer=[s*.26,.205,0];
   face(bellDiverJoint,fore,lip,outer);face(bellDiverJoint,outer,lip,aft);
  }
  const tilt=new T.Quaternion().setFromUnitVectors(new T.Vector3(0,1,0),normal);
  for(const [color,vertices] of surfaces){
   const g=new T.BufferGeometry();
   g.setAttribute('position',new T.Float32BufferAttribute(vertices,3));
   g.computeVertexNormals();shape(batch,g,color,center.toArray(),[radius,radius,radius],tilt);
  }
 }
 function growBarnacles(batch,sites){
  // Settle each base onto the outermost plate, even where sculpted gills
  // overlap the main shield. The existing surface supplies its attachment angle.
  const end=batch.pos.length,p=new T.Vector3(),q=new T.Vector3(),r=new T.Vector3();
  const hit=new T.Vector3(),ray=new T.Ray(new T.Vector3(),new T.Vector3(0,-1,0));
  sites.forEach(([x,z,radius],index)=>{
   let top=-Infinity;
   const center=new T.Vector3(),normal=new T.Vector3();
   ray.origin.set(x,3,z);
   for(let i=0;i<end;i+=9){
    const region=batch.regions[i/3*2];
    if(region!==5&&region!==7)continue;
    p.fromArray(batch.pos,i);q.fromArray(batch.pos,i+3);r.fromArray(batch.pos,i+6);
    if(ray.intersectTriangle(p,q,r,false,hit)&&hit.y>top){
     top=hit.y;center.copy(hit);T.Triangle.getNormal(p,q,r,normal);
     if(normal.y<0)normal.negate();
    }
   }
   if(!Number.isFinite(top))throw Error('Barnacle site misses the host shell');
   barnacle(batch,center,normal,radius,index*2.39+z);
  });
 }
 // The gill chambers are broadest just aft of the eyes. Rows below the upper
 // lip tuck underneath the plastron, so the animal has an underside in motion.
 const body=pivot(model.node,0,.78,-.05);
 const carapace=[
  [0,-.10,-.91,.16,.12],[0,-.07,-.79,.61,.23],[0,-.04,-.52,.90,.34],
  [0,.00,-.17,1.05,.42],[0,.02,.15,1.10,.40],[0,.01,.40,.96,.33],
  [0,.02,.61,.66,.23],[0,.04,.68,.32,.14]
 ];
 const interveningRows=[];
 for(let i=0;i<carapace.length-1;i++){
  for(let n=0;n<4;n++){
   interveningRows.push(carapace[i].map((v,j)=>v+(carapace[i+1][j]-v)*n/4));
  }
 }
 carve(body,[...interveningRows,carapace.at(-1)],shell,64);
 carve(body,[[0,-.33,-.74,.19,.04],[0,-.27,-.55,.61,.14],[0,-.22,.19,.77,.13],[0,-.19,.53,.42,.09]],deep,24);
 // Thoracic sutures trace the actual dome. The raised, weathered side of each
 // seam ends before the next, leaving a broad uninterrupted median shield.
 function dorsalHeight(x,z){
  const i=carapace.findIndex(r=>r[2]>=z);
  const a=carapace[Math.max(0,i-1)],b=carapace[i];
  const t=b[2]===a[2]?0:(z-a[2])/(b[2]-a[2]);
  const w=a[3]+(b[3]-a[3])*t,h=a[4]+(b[4]-a[4])*t;
  return a[1]+(b[1]-a[1])*t+h*Math.sqrt(Math.max(0,1-x*x/(w*w)));
 }
 for(const s of [-1,1]){
  carve(body,[[s*.21,.19,-.77,.035,.025],[s*.50,.23,-.52,.15,.10],
   [s*.70,.24,-.16,.22,.13],[s*.77,.23,.15,.21,.12],[s*.68,.18,.43,.14,.08],[s*.51,.17,.56,.035,.028]],ridge,16);
  const margin=carapace.map(([x,y,z,w,h])=>[s*w,y+.015,z,.038,.058]);
  carve(body,margin,edge,10);
  for(const path of [
   [[.18,.54],[.20,.44],[.28,.34],[.39,.26],[.46,.11]],
   [[.38,.26],[.48,.29],[.57,.36],[.66,.40]],
   [[.43,.12],[.47,-.02],[.45,-.17],[.39,-.27]],
   [[.47,-.02],[.56,-.11],[.62,-.20],[.67,-.29]]
  ]){
   const section=(offset,lift,width)=>path.map(([xx,z],i)=>{
    const x=s*(xx+offset),taper=i===0||i===path.length-1?.34:1;
    return [x,dorsalHeight(x,z)+lift,z,width*taper,width*taper*.44];
   });
   carve(body,section(0,.009,.025),bellDiverSuture,8);
   carve(body,section(.023,.011,.014),edge,8);
  }
  for(let i=0;i<5;i++){
   const z=-.49+i*.17,x=.92+.13*Math.sin((i+1)*.52);
   carve(body,[[s*(x-.12),.05,z+.09,.07,.07],[s*x,.04,z,.085,.065],
    [s*(x+.10),.075,z-.105,.009,.012]],ridge,8);
  }
  // The stalks and recessed eyes are flanked by fixed protective horns.
  shaft(body,[s*.40,.12,.49],[s*.47,.245,.70],.10,.073,deep);
  oval(body,[s*.47,.25,.71],[.09,.064,.071],0x293d41);
  oval(body,[s*.475,.263,.754],[.068,.038,.035],0xb6a373);
  carve(body,[[s*.69,.09,.38,.16,.11],[s*.61,.18,.59,.12,.09],[s*.58,.22,.79,.016,.018]],edge);
  carve(body,[[s*.18,.03,.62,.12,.08],[s*.16,.07,.75,.084,.085],[s*.09,.13,.85,.016,.015]],ridge);
  for(let i=0;i<2;i++){
   const x=.14+i*.11;
   carve(body,[[s*x,-.12,.52,.06,.05],[s*(x+.06),-.17,.70,.043,.039],
    [s*(x+.04),-.10,.78,.025,.028],[s*(x-.01),-.09,.80,.009,.01]],claw,8);
  }
 }

 // Salvage straps pass over the carapace on either side of the bell. Its bell
 // mouth, shoulder, beadwork and clapper are separate surfaces, visible in profile.
 const bell=pivot(body.node,-.06,.53,-.27);
 bell.node.rotation.set(-.42,.09,-.20);
 turn(bell,[[.016,.31],[.20,.29],[.245,.24],[.258,.11],[.28,-.04],[.34,-.16],
  [.435,-.235],[.45,-.26],[.44,-.29],[.40,-.30],[.38,-.267],[.304,-.185],
  [.242,-.03],[.22,.20],[.15,.245],[.016,.25]].reverse(),brass);
 turn(bell,[[.437,-.27],[.459,-.253],[.446,-.23]],rim);
 turn(bell,[[.265,.088],[.277,.102],[.268,.12]],patina);
 turn(bell,[[.244,.202],[.252,.218],[.239,.235]],rim);
 sweep(bell,[[-.092,.27,0],[-.086,.375,0],[0,.407,0],[.086,.375,0],[.092,.27,0]],.026,iron,8);
 shaft(bell,[0,.24,0],[0,-.25,0],.022,.025,iron);
 oval(bell,[0,-.26,0],[.063,.068,.063],iron);
 for(const s of [-1,1]){
  sweep(body,[[s*.83,-.03,-.43],[s*.78,.24,-.43],[s*.52,.35,-.37],
   [s*.30,.49,-.29],[s*.23,.66,-.24]],.037,patina,7);
  oval(body,[s*.83,.028,-.42],[.068,.047,.061],rim);
 }
 growBarnacles(body,[
  [-.65,-.26,.115],[-.74,-.14,.083],[-.54,-.14,.072],[-.72,-.37,.064],
  [-.61,-.08,.046],[-.82,-.24,.043],[.72,-.49,.077],[.66,-.59,.050],[.81,-.52,.040]
 ]);

 // Four pairs of walking legs form two staggered support tripods plus the
 // posterior pair. Each raised knuckle terminates in an overlapping joint.
 for(const side of [-1,1]){
  for(let i=0;i<4;i++){
   const z=.31-i*.258,spread=[.30,.07,-.25,-.53][i],reach=[1.05,1.17,1.07,.90][i];
   const hip=pivot(model.node,side*.73,.62,z);
   const knee=[side*(reach*.70),.09,spread*.62];
   const ankle=[side*reach,-.33,spread];
   const toe=[side*(reach+.13),-.61,spread-.045];
   oval(hip,[0,0,0],[.165,.125,.139],joint);
   carve(hip,[[0,0,0,.092,.09],[side*.21,.066,spread*.22,.15,.13],
    [knee[0]*.85,.13,spread*.51,.13,.14],[...knee,.103,.105]],i%2?shell:ridge);
   oval(hip,knee,[.114,.119,.105],joint);
   carve(hip,[[...knee,.098,.103],[side*(reach*.79),.004,spread*.73,.137,.134],
    [side*(reach*.94),-.22,spread*.93,.081,.090],[...ankle,.055,.064]],shell);
   carve(hip,[[side*(reach*.64),.19,spread*.55,.043,.039],
    [side*(reach*.70),.206,spread*.58,.039,.037],[side*(reach*.74),.251,spread*.50,.006,.008]],edge,8);
   carve(hip,[[...ankle,.062,.060],[side*(reach+.051),-.44,spread+.005,.056,.06],
    [side*(reach+.09),-.54,spread-.004,.035,.047],[...toe,.010,.009]],claw,9);
   const alternating=side*(i%2?-1:1);
   animated.push((t,m,w)=>{
    const step=w*alternating;
    hip.node.rotation.y=step*.105;
    hip.node.rotation.z=side*Math.max(step,0)*.14;
   });
  }
 }
 // Major chela on the anatomical right: broad molar teeth and a high crushing
 // dactyl. The opposite propodus is slender and terminates in two cutting blades.
 for(const s of [-1,1]){
  const heavy=s===1,width=heavy?1:.70;
  const arm=pivot(model.node,s*.62,.66,.33);
  carve(arm,[[0,0,0,.148,.142],[s*.20,-.06,.09,.19,.15],[s*.37,-.08,.25,.16,.145],
   [s*.48,-.01,.36,.13,.13]],deep);
  oval(arm,[s*.48,-.015,.35],[.157,.143,.163],joint);
  carve(arm,[[s*.47,-.02,.34,.145,.134],[s*.53,.024,.52,.168,.172],
   [s*.49,.067,.65,.16,.144]],ridge);
  const palm=pivot(arm.node,s*.49,.07,.63);
  carve(palm,[[0,0,-.075,.116,.115],[s*.03,.015,.04,.18*width,.16*width],
   [s*.048,.045,.24,.315*width,.28*width],[s*.025,.034,.43,.29*width,.24*width],
   [-s*.015,.005,.54,.202*width,.153*width]],heavy?claw:0x663e34,24);
  carve(palm,[[s*.058,.12,.03,.04,.04],[s*.11,.18*width,.18,.116*width,.095*width],
   [s*.11,.225*width,.34,.108*width,.08*width],[s*.05,.168*width,.53,.047,.035]],heavy?0x663e34:claw);
  for(let i=0;i<3;i++){
   const z=.14+i*.095,y=(.18+.032*Math.sin(i)) * width;
   carve(palm,[[s*.11,y,z-.052,.061*width,.049*width],
    [s*.22*width,y+.029,z,.055*width,.05*width],
    [s*(heavy?.35:.26),y+.086,z-.025,.009,.011]],i===1?bellDiverChip:claw,9);
  }
  const length=heavy?.93:1.04;
  carve(palm,[[s*.07,-.035,.42,.17*width,.124*width],[s*.12,-.054,.57,.13*width,.114*width],
   [s*.14,-.035,.70,.088*width,.074*width],[s*.105,-.002,length-.074,.056*width,.047*width],
   [s*.060,.013,length,.015,.014]],claw);
  const finger=pivot(palm.node,-s*.104,.097,.424);
  carve(finger,[[s*.044,-.026,-.036,.10*width,.085*width],[0,.028,.052,.109*width,.106*width],
   [-s*.06,.047,.18,.089*width,.087*width],[-s*.076,.04,.30,.070*width,.060*width],
   [s*.046,.002,length-.49,.041*width,.035*width],[s*.16,-.079,length-.426,.013,.012]],ivory);
  for(let i=0;i<(heavy?3:2);i++){
   const n=.06-i*.012;
   oval(palm,[s*.061,.029,.59+i*.09],[n*width,n*.62,n*.7],ivory);
  }
  if(heavy)growBarnacles(palm,[[-.12,.32,.074],[-.16,.22,.049],[-.09,.40,.043]]);
  animated.push((t,m,w,cast)=>{
   const tide=Math.sin(t*Math.PI*2/2.4);
   arm.node.rotation.x=-cast*(heavy?.91:.24)-.023*tide-w*s*.055;
   arm.node.rotation.y=s*(cast*.14+.024*tide);
   palm.node.rotation.z=s*(cast*(heavy?.29:.12)-.06);
   finger.node.rotation.y=-s*(.41+.028*tide-cast*.41);
  });
 }
 animated.push((t,m,w,cast)=>{
  body.node.rotation.x=.014*Math.sin(t*Math.PI*2/2.4)-cast*.059;
  body.node.rotation.z=-w*.022;
  bell.node.rotation.x=-.42+cast*.31;
 });
}
