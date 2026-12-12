// The Reef Warden carries its crusher on the left. The longer right chela
// holds prey between narrow hooked fingers while the left molars close.
const WARDEN = {
 shell:0x344c55, flank:0x405a64, ridge:0x677e82, lip:0x82908c,
 crown:0x73938d, wornLip:0x99a9a0,
 hinge:0x243337, suture:0x28373a, pit:0x172327, tooth:0xaea48e
};
function reefWardenRegion(color){
 if(color===WARDEN.tooth)return 8;
 if(color===WARDEN.crown)return 9;
 if(color===WARDEN.wornLip)return 10;
 if([WARDEN.hinge,WARDEN.suture,WARDEN.pit].includes(color))return 6;
 return 5;
}

function sculptReefWarden({T,model,pivot,shape,oval,sweep,animated}){
 const {shell,flank,ridge,lip,crown,wornLip,hinge,suture,pit,tooth}=WARDEN;
 const body=pivot(model.node,0,.625,-.055);
 body.node.name='Thorax';
 function mesh(batch,points,indices,color){
  const g=new T.BufferGeometry();
  g.setAttribute('position',new T.Float32BufferAttribute(points,3));
  g.setIndex(indices);g.computeVertexNormals();shape(batch,g,color)
 }
 // The sections carry their own width and depth, including through the hook
 // and distal joint. Neighboring tangents keep the shell continuous at bends.
 function segment(batch,sections,color,sides=10){
  const path=sections.map(row=>new T.Vector3(...row.slice(0,3)));
  const points=[],indices=[];
  let oldSide;
  for(let i=0;i<path.length;i++){
   const tangent=path[Math.min(i+1,path.length-1)].clone().sub(path[Math.max(0,i-1)]).normalize();
   let side=new T.Vector3().crossVectors(new T.Vector3(0,1,0),tangent);
   if(side.lengthSq()<.008)side=new T.Vector3().crossVectors(new T.Vector3(0,0,1),tangent);
   side.normalize();
   if(oldSide&&side.dot(oldSide)<0)side.negate();
   oldSide=side;
   const normal=tangent.clone().cross(side).normalize();
   for(let j=0;j<sides;j++){
    const theta=j*2*Math.PI/sides;
    points.push(...path[i].clone().addScaledVector(side,Math.cos(theta)*sections[i][3])
     .addScaledVector(normal,Math.sin(theta)*sections[i][4]).toArray());
    if(i){
     const a=(i-1)*sides+j,b=(i-1)*sides+(j+1)%sides;
     indices.push(a,b,a+sides,b,b+sides,a+sides)
    }
   }
  }
  const end=(sections.length-1)*sides;
  for(let j=1;j<sides-1;j++)indices.push(0,j+1,j,end,end+j,end+j+1);
  mesh(batch,points,indices,color)
 }
 // The drawing is the perimeter, including actual gaps between the lateral
 // teeth. A biased crown and a rolled-under rim give each shield thickness.
 function plate(batch,outline,crown,base,rise,color){
  const points=[crown[0],base+rise,crown[1]],indices=[];
  const levels=[[.18,.98],[.38,.9],[.58,.74],[.76,.52],[.9,.27],[.98,.09],[1,0],[.94,-.18],[.36,-.30]];
  const n=outline.length;
  const signed=outline.reduce((sum,[x,z],i)=>{const [u,v]=outline[(i+1)%n];return sum+x*v-z*u},0);
  function tri(a,b,c){if(signed<0)indices.push(a,b,c);else indices.push(a,c,b)}
  function point(index,radius,height){
   const [x,z,rimY=0]=outline[(index+n)%n];
   return [crown[0]+(x-crown[0])*radius,base+rise*height+rimY*radius,
    crown[1]+(z-crown[1])*radius]
  }
  levels.forEach(([radius,height],k)=>{
   for(let i=0;i<n;i++){
    points.push(...point(i,radius,height));
    const a=1+k*n+i,b=1+k*n+(i+1)%n;
    if(k===0)tri(0,a,b);
    else{tri(a-n,a,b);tri(a-n,b,b-n)}
   }
  });
  const center=points.length/3;points.push(crown[0],base-rise*.30,crown[1]);
  const bottom=1+(levels.length-1)*n;
  for(let i=0;i<n;i++)tri(center,bottom+(i+1)%n,bottom+i);
  mesh(batch,points,indices,color);
  return point
 }
 const margins=[[0,.795,-.07],[.15,.85,-.055],[.215,.656,-.042],[.35,.61,-.025],
  [.55,.675,.01],[.63,.526,.025],[.84,.555,.025],[.763,.393,.02],
  [1.035,.358,.035],[.883,.204,.014],[1.132,.081,.015],[.948,-.024,-.008],
  [1.118,-.217,-.025],[.915,-.232,-.025],[.964,-.445,-.055],
  [.732,-.56,-.075],[.52,-.72,-.09],[.29,-.78,-.095],[0,-.8,-.095]];
 const rim=[...margins,...margins.slice(1,-1).reverse().map(([x,z,y])=>[-x,z,y])];
 // The old left rim has lost the point of its rear spine.
 rim[rim.length-12]=[-.982,-.17,-.017];
 plate(body,rim,[.018,-.11],.025,.43,shell);
 segment(body,[[0,-.135,-.72,.24,.055],[0,-.14,-.47,.60,.115],
  [0,-.12,.10,.80,.16],[0,-.12,.50,.53,.105],[0,-.12,.66,.28,.05]],hinge,20);
 for(const side of [-1,1]){
  const lobe=[[.26,.485,.035],[.43,.561,.023],[.72,.526,-.01],[.81,.393,-.026],
   [.93,.268,-.07],[.893,.08,-.08],[.965,-.111,-.085],[.89,-.30,-.07],
   [.697,-.506,-.05],[.45,-.571,.012],[.326,-.435,.095],[.377,-.25,.134],
   [.420,-.04,.151],[.392,.183,.134]].map(([x,z,y])=>[side*x,z,y]);
  const skin=plate(body,lobe,[side*.58,-.06],.228,.184,flank);
  for(const [a,b] of [[0,3],[4,7],[9,12]]){
   const line=[];
   for(let j=a;j<=b;j++){
    const p=skin(j,.91,.26);line.push([...p,j===a?.014:.036,j===b?.008:.020]);
   }
   segment(body,line,wornLip,7);
  }
  const cervical=[[side*.295,.397,.418],[side*.40,.398,.24],[side*.45,.421,.045],
   [side*.422,.431,-.14],[side*.342,.415,-.324],[side*.31,.378,-.47]];
  sweep(body,cervical,.016,suture,6);
  for(const i of [8,10,12]){
   if(side<0&&i===12)continue;
   const [x,z,y]=margins[i];
   segment(body,[[side*(x-.112),.087+y,z+.026,.069,.037],
    [side*(x-.032),.059+y,z+.008,.034,.021],[side*x,.032+y,z,.005,.006]],i===10?tooth:lip,8);
  }
  // The stalks nest beneath the frontal visor. A sliver of cornea catches
  // the light sideways; there is no emissive eye facing the camera.
  segment(body,[[side*.28,.018,.49,.091,.049],[side*.38,.045,.663,.078,.057],
   [side*.46,.058,.715,.055,.048]],hinge);
  oval(body,[side*.468,.066,.72],[.068,.060,.055],pit);
  segment(body,[[side*.36,.128,.541,.116,.048],[side*.47,.163,.634,.105,.049],
   [side*.536,.132,.716,.045,.032],[side*.56,.114,.746,.008,.009]],wornLip);
  // Paired mouth plates and two short filiform feelers sit below the rostrum.
  segment(body,[[side*.13,-.09,.552,.085,.082],[side*.13,-.117,.708,.078,.062],
   [side*.079,-.131,.782,.047,.034],[side*.02,-.113,.798,.008,.009]],flank);
  for(let k=0;k<2;k++)
   segment(body,[[side*(.21+k*.045),-.119,.64,.027,.025],[side*(.32+k*.07),-.087,.89,.018,.017],
    [side*(.46+k*.12),-.02,1.07+k*.045,.009,.009],[side*(.54+k*.16),-.04,1.24+k*.05,.002,.003]],lip,6);
 }
 // A tripartite median shield leaves the recessed cervical seams open.
 plate(body,[[0,.646,-.09],[.18,.519,-.025],[.286,.357,.026],[.331,.147,.08],
  [.295,-.055,.084],[.193,-.304,.063],[0,-.535,-.043],[-.215,-.311,.046],
  [-.282,-.106,.094],[-.333,.113,.09],[-.284,.369,.021],[-.153,.531,-.017]],
  [0,.061],.306,.186,crown);
 segment(body,[[.008,.399,.487,.025,.014],[.014,.496,.219,.04,.021],
  [-.012,.507,.015,.037,.018],[-.018,.478,-.159,.035,.017],[0,.382,-.369,.007,.01]],wornLip,8);
 // Tube worms trace only one old shield. The raised chalk tubes terminate in
 // dark apertures, leaving the rest of the carapace's pigment uninterrupted.
 for(const [x,z,y,r] of [[-.58,-.075,.424,.075],[-.66,-.16,.411,.052],[-.52,-.177,.415,.041]]){
  const tube=[];
  for(let n=0;n<11;n++){
   const u=n/10,angle=u*4.82,radius=r*(.26+.73*u);
   tube.push([x+radius*Math.cos(angle),y+.015*u,z+radius*Math.sin(angle),.009+.009*u,.009+.011*u])
  }
  segment(body,tube,tooth,7);
 }
 for(const side of [-1,1]){
  for(let i=0;i<4;i++){
   const z=.31-i*.236,swing=.26-i*.193;
   const leg=pivot(body.node,side*.56,-.13,z);
   leg.node.name=(side<0?'Left':'Right')+'Leg'+(i+1);
   const elbow=[side*(.55+i*.028),.174,swing];
   const knee=[side*(.87+i*.012),.21,swing*1.7];
   segment(leg,[[0,0,0,.136,.112],[side*.21,.031,swing*.48,.149,.112],
    [side*.42,.12,swing*.66,.106,.114],[...elbow,.083,.073]],flank,10);
   oval(leg,elbow,[.095,.079,.085],hinge);
   segment(leg,[[...elbow,.081,.067],[side*.68,.203,swing*1.34,.090,.079],
    [...knee,.071,.061]],ridge,9);
   const shin=pivot(leg.node,...knee);shin.node.name=leg.node.name+'Tibia';
   segment(shin,[[0,0,0,.077,.083],[side*.088,-.078,swing*.16,.077,.057],
    [side*.174,-.27,swing*.29,.057,.044],[side*.221,-.48,swing*.23,.035,.034],
    [side*.236,-.615,swing*.10,.029,.023]],flank,9);
   segment(shin,[[side*.236,-.595,swing*.108,.030,.025],[side*.258,-.669,swing*.02,.028,.021],
    [side*.24,-.699,-.052,.008,.005]],lip,8);
   animated.push((t,m,w,cast)=>{
    const phase=side*(i%2===0?1:-1)*w;
    leg.node.rotation.y=phase*.156;
    leg.node.rotation.z=side*(Math.max(0,phase)*.091+cast*(i<2?.027:-.012));
    shin.node.rotation.z=-side*Math.max(0,phase)*.18
   });
  }
  const crusher=side===-1;
  const arm=pivot(body.node,side*.51,-.092,.235);
  arm.node.name=crusher?'CrusherShoulder':'HookShoulder';
  segment(arm,[[0,0,0,.128,.134],[side*.17,.023,.043,.201,.153],
   [side*.36,.086,.165,.161,.14],[side*.461,.14,.275,.127,.121]],flank,14);
  oval(arm,[side*.468,.129,.278],[.142,.128,.122],hinge);
  const palm=pivot(arm.node,side*.471,.125,.257);
  palm.node.name=crusher?'CrusherPalm':'HookPalm';
  const knob=crusher?.315:.204;
  segment(palm,[[0,0,0,.125,.099],[side*.122,.043,.175,knob*.72,knob*.63],
   [side*.146,.086,.34,knob,knob*.77],[side*.092,.09,.514,knob*.94,knob*.69],
   [side*.025,.061,.649,knob*.56,knob*.51]],shell,18);
  const seam=[[side*.179,.136,.092,.026,.023],[side*.248,.21,.217,.06,.04],
   [side*.26,.29,.357,.052,.04],[side*.149,.232,.529,.042,.032],
   [side*.058,.169,.619,.012,.014]];
  if(!crusher)for(const p of seam){p[0]*=.8;p[1]*=.83}
  segment(palm,seam,crown,11);
  // Fixed finger curves inward; the movable dactyl sits on the opposite
  // side of the palm. Both jaws are visible from the raised game camera.
  const end=crusher?.97:1.142;
  segment(palm,[[side*.151,.044,.48,knob*.38,knob*.41],
   [side*.194,.05,.646,knob*.35,knob*.34],
   [side*.176,.046,.78,.073,.066],[side*.115,.045,end-.055,.043,.038],
   [side*.04,.071,end,.009,.015]],flank,12);
  const jaw=pivot(palm.node,-side*(crusher?.077:.042),.096,.49);
  jaw.node.name=crusher?'CrusherDactyl':'HookDactyl';
  segment(jaw,[[0,0,0,.116,.112],[-side*.078,.033,.146,.119,.09],
   [-side*.129,.048,.282,.076,.068],[-side*.11,.068,end-.55,.046,.047],
   [-side*.054,.073,end-.488,.012,.014]],ridge,12);
  const teeth=crusher?3:2;
  for(let i=0;i<teeth;i++){
   const z=.666+.089*i,r=(crusher?.047:.031)*(1-i*.11);
   segment(palm,[[side*(.19-.015*i),.071,z,r,r],
    [side*(.133-.014*i),.075,z+.007,r*.72,r*.70],
    [side*(.10-.014*i),.078,z+.026,r*.16,r*.22]],tooth,9);
   segment(jaw,[[-side*.093,.038,z-.475,r*.81,r*.73],
    [-side*.055,.043,z-.46,r*.65,r*.61],[-side*.022,.046,z-.452,r*.18,r*.16]],tooth,9);
  }
  animated.push((t,m,w,cast)=>{
   const breath=m?Math.sin(t*2.07+(crusher?.3:2.6))*.018:0;
   arm.node.rotation.y=side*(.022+w*.055-cast*(crusher?.39:.18));
   arm.node.rotation.x=breath+w*side*.043-cast*(crusher?.42:.23);
   palm.node.rotation.y=side*(crusher?.05:.10)+side*cast*.12;
   palm.node.rotation.z=side*(.024+cast*(crusher?.29:.11));
   jaw.node.rotation.y=-side*((crusher?.16:.23)+breath+cast*(crusher?.60:.38))
  });
 }
 animated.push((t,m,w,cast)=>{
  body.node.rotation.z=-.016+.015*w;
  body.node.rotation.x=-.028+.017*Math.abs(w)-cast*.066;
  body.node.position.y=.625+(m?.009*Math.sin(t*2.07):0)+.023*Math.abs(w)+.038*cast
 });
}
