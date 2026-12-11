// The six garments share the Wizard's joints. Cloth, hands and metal fittings
// are aggregated into their existing joint meshes by the native figure baker.
const WIZARD_REGALIA = [
 {robe:0x586367,cape:0x474e51,mantle:0x717777,lining:0x51585a,edge:0x857663,trim:0x9c9b8c,skin:0xb38b72,leather:0x594637},
 {robe:0x293d54,cape:0x1d304b,mantle:0x364b65,lining:0x546479,edge:0xa7aeb1,trim:0xd4d8c8,skin:0xc9a493,leather:0x41404a},
 {robe:0x35384b,cape:0x292f43,mantle:0x424758,lining:0x35394b,edge:0xad9165,trim:0xc0ad81,skin:0x74503d,leather:0x473b32},
 {robe:0xa39e91,cape:0x89877e,mantle:0xb4afa0,lining:0x777d79,edge:0xa7aeb1,trim:0xd4d8c8,skin:0xb59279,leather:0x6a5d50},
 {robe:0x3e5551,cape:0x314742,mantle:0x495b50,lining:0x50564a,edge:0x8e8467,trim:0xa69473,skin:0x9b7c60,leather:0x443b32},
 {robe:0x2a2a31,cape:0x1d242f,mantle:0x34343b,lining:0x474543,edge:0xad9165,trim:0xc0ad81,skin:0x59483c,leather:0x393336}
];
const WIZARD_WEAVE = new Set(WIZARD_REGALIA.flatMap(p=>[p.robe,p.cape,p.mantle,p.lining]));

function regaliaGrid(T,rows,columns,point){
 const positions=[],indices=[];
 for(let row=0;row<=rows;row++){
  for(let col=0;col<=columns;col++){
   positions.push(...point(row/rows,col/columns));
   if(row && col){
    const r=row*(columns+1)+col,l=r-1,above=r-columns-1;
    indices.push(above-1,above,l,above,r,l);
   }
  }
 }
 // Left and right gores can be parameterized in opposite directions. The
 // outside of each panel always faces away from the torso center line.
 const row=Math.floor(rows*.5),col=Math.floor(columns*.5);
 const sample=(r,c)=>new T.Vector3().fromArray(positions,3*(r*(columns+1)+c));
 const center=sample(row,col),across=sample(row,col+1).sub(center),down=sample(row+1,col).sub(center);
 if(across.cross(down).dot(new T.Vector3(center.x,0,center.z))<0){
  for(let i=0;i<indices.length;i+=3)[indices[i+1],indices[i+2]]=[indices[i+2],indices[i+1]];
 }
 const geometry=new T.BufferGeometry();
 geometry.setAttribute('position',new T.Float32BufferAttribute(positions,3));
 geometry.setIndex(indices);geometry.computeVertexNormals();
 return geometry;
}

// Elliptical sections follow the palm or finger. A fleshy pad widens each
// bent joint; the last section closes to a small rounded fingertip.
function wizardSections(batch,rows,hint,color,tools,sides=8){
 const {T,shape}=tools;
 const centers=rows.map(row=>new T.Vector3(row[0],row[1],row[2]));
 const vertices=[],indices=[];
 for(let j=0;j<rows.length;j++){
  const forward=centers[Math.min(j+1,rows.length-1)].clone().sub(centers[Math.max(0,j-1)]).normalize();
  const wide=new T.Vector3(...hint);
  wide.addScaledVector(forward,-wide.dot(forward)).normalize();
  const deep=forward.clone().cross(wide).normalize();
  for(let i=0;i<sides;i++){
   const a=2*Math.PI*i/sides;
   const p=centers[j].clone().addScaledVector(wide,Math.cos(a)*rows[j][3]).addScaledVector(deep,Math.sin(a)*rows[j][4]);
   vertices.push(...p.toArray());
   if(j){
    const previous=(j-1)*sides+i,next=(j-1)*sides+(i+1)%sides;
    indices.push(previous,next,previous+sides,next,next+sides,previous+sides);
   }
  }
 }
 const firstCenter=vertices.length/3,lastCenter=firstCenter+1,last=(rows.length-1)*sides;
 vertices.push(...centers[0].toArray(),...centers[centers.length-1].toArray());
 for(let i=0;i<sides;i++){
  const k=(i+1)%sides;
  indices.push(firstCenter,k,i,lastCenter,last+i,last+k);
 }
 const geometry=new T.BufferGeometry();
 geometry.setAttribute('position',new T.Float32BufferAttribute(vertices,3));
 geometry.setIndex(indices);geometry.computeVertexNormals();
 shape(batch,geometry,color);
}

// A cobbler's last is almost flat under the heel and broadens at the ball
// of the foot before narrowing again at the toe. Separate cross sections
// preserve that silhouette even when only the lower vamp shows below a robe.
function wizardBootLast(batch,stations,color,tools){
 const {T,shape}=tools;
 const profile=[[-.78,0],[.76,0],[.97,.17],[1.,.4],[.86,.75],[.50,.95],
  [0,1.],[-.52,.94],[-.88,.72],[-1.,.4],[-.97,.17]];
 const positions=[],indices=[],n=profile.length;
 for(let row=0;row<stations.length;row++){
  const [z,w,bottom,top,x]=stations[row];
  for(let i=0;i<n;i++){
   const [u,v]=profile[i];
   positions.push(x+w*u,bottom+(top-bottom)*v,z);
   if(row){
    const a=(row-1)*n+i,b=(row-1)*n+(i+1)%n;
    indices.push(a,b,a+n,b,b+n,a+n);
   }
  }
 }
 for(const [row,front] of [[0,false],[stations.length-1,true]]){
  const [z,w,bottom,top,x]=stations[row];
  const middle=positions.length/3,start=row*n;
  positions.push(x,(bottom+top)*.5,z);
  for(let i=0;i<n;i++){
   const a=start+i,b=start+(i+1)%n;
   indices.push(middle,front?a:b,front?b:a);
  }
 }
 const geometry=new T.BufferGeometry();
 geometry.setAttribute('position',new T.Float32BufferAttribute(positions,3));
 geometry.setIndex(indices);geometry.computeVertexNormals();
 shape(batch,geometry,color);
}

function sculptWizardBoot(look,side,boot,tools){
 const {shaft,sweep}=tools,p=WIZARD_REGALIA[look];
 const leather=[0x554b44,0x44424a,0x453e39,0x6a6158,0x504b40,0x38363c][look];
 const width=[1.03,.86,.98,.90,1.05,.94][look];
 const stations=[
  [-.077,.042,-.523,-.403,0],[-.061,.061,-.526,-.362,0],
  [-.016,.064,-.527,-.336,0],[.042,.061,-.525,-.356,-.001],
  [.083,.063,-.526,-.397,-.002],[.131,.072,-.526,-.432,-.004],
  [.179,.067,-.523,-.449,-.009],[.216,.054,-.516,-.458,-.014],
  [.233,.037,-.512,-.468,-.017]
 ].map(([z,w,b,t,x])=>[z,w*width,b,t,x*side]);
 // Layered heel, outsole and edge welt. The sole turns up at the toes.
 const sole=stations.map(([z,w,b,t,x])=>[z*1.025,w+.004,b-.016,b+.004,x]);
 wizardBootLast(boot,sole,0x35312e,tools);
 wizardBootLast(boot,sole.map(([z,w,b,t,x])=>[z,w+.001,t-.005,t+.001,x]),0x716452,tools);
 wizardBootLast(boot,[[-.080,.044*width,-.550,-.530,0],[-.061,.060*width,-.550,-.527,0],
  [-.017,.061*width,-.549,-.527,0],[.013,.058*width,-.547,-.526,0]],0x393532,tools);
 wizardBootLast(boot,stations,leather,tools);
 wizardSections(boot,[
  [0,-.418,-.003,.060*width,.047],[0,-.375,-.002,.066*width,.054],
  [0,-.329,-.006,.061*width,.050],[0,-.27,-.015,.064*width,.054],
  [0,-.14,-.024,.078*width,.064],[0,0.,-.019,.084*width,.073]
 ],[1,0,0],leather,tools,16);
 for(const s of [-1,1]){
  sweep(boot,[[s*.064*width,-.324,-.011],[s*.066*width,-.388,.020],
   [s*.063*width,-.445,.081],[s*.064*width,-.478,.145]],.0033,p.leather,5);
 }
 shaft(boot,[0,-.298,-.012],[0,-.277,-.014],.068*width,.069*width,p.leather,12);
 sweep(boot,[[-.058*width,-.435,.066],[-.029*width,-.391,.074],[.025*width,-.397,.081],
  [.060*width,-.442,.091]],.0057,look===5?p.edge:p.leather,5);
}

function sculptWizardHand(look,side,forearm,tools){
 const {shaft,sweep}=tools,p=WIZARD_REGALIA[look];
 const bell=[.079,.106,.102,.084,.085,.097][look];
 // The sleeve follows the bent forearm. A dark inner cuff and a narrow wrist
 // make a visible break between the hanging cloth and the back of the hand.
 wizardSections(forearm,[
  [side*.087,-.326,-.060,.095,.089],[side*.103,-.353,.016,.099,.085],
  [side*.12,-.378,.103,.08,.071],[side*.132,-.394,.166,bell*.94,bell*.87],
  [side*.134,-.399,.191,bell,bell*.93]
 ],[1,0,0],p.robe,tools,16);
 shaft(forearm,[side*.132,-.396,.178],[side*.134,-.4,.193],bell*1.012,bell*1.026,p.edge,16);
 shaft(forearm,[side*.136,-.397,.192],[side*.142,-.396,.219],.051,.045,p.leather,12);
 if(look===1||look===3||look===5){
  shaft(forearm,[side*.128,-.389,.151],[side*.130,-.390,.159],bell*.96,bell*.97,p.trim,16);
 }
 // The right hand closes around the actual inclined shaft, stacking the
 // knuckles along its axis. The other hand extends with four unequal fingers.
 const bare=look!==5, skin=bare?p.skin:p.leather;
 if(side>0){
  wizardSections(forearm,[
   [.145,-.393,.202,.04,.027],[.158,-.389,.216,.047,.029],
   [.175,-.387,.244,.056,.025],[.176,-.384,.267,.052,.022],
   [.171,-.382,.281,.040,.015]
  ],[0,1,0],skin,tools,12);
  for(let i=0;i<4;i++){
   const y=-.35-i*.0231,z=.257-i*.0014,k=1.-i*.036;
   const x=.141+.058*(y+.397);
   wizardSections(forearm,[
    [x+.041,y,z+.004,.013*k,.014*k],[x+.038,y+.001,z+.024,.014*k,.013*k],
    [x+.021,y,z+.034,.012*k,.012*k],[x+.003,y-.004,z+.036,.013*k,.012*k],
    [x-.014,y-.007,z+.029,.010*k,.009*k],[x-.025,y-.007,z+.016,.010*k,.009*k],
    [x-.026,y-.005,z+.008,.006*k,.006*k]
   ],[0,1,0],skin,tools);
  }
  wizardSections(forearm,[
   [.163,-.347,.221,.019,.018],[.151,-.335,.232,.017,.017],
   [.131,-.333,.243,.015,.014],[.115,-.34,.250,.014,.013],
   [.111,-.351,.260,.012,.013],[.116,-.357,.268,.008,.009]
  ],[0,1,0],skin,tools);
 }else{
  wizardSections(forearm,[
   [-.142,-.397,.202,.035,.024],[-.148,-.393,.224,.042,.026],
   [-.157,-.389,.251,.047,.024],[-.163,-.385,.27,.046,.023],
   [-.167,-.382,.283,.043,.018]
  ],[1,0,0],skin,tools,12);
  for(let i=0;i<4;i++){
   const x=-.135-i*.022,y=-.379-i*.004,z=.277-[0,.002,.006,.014][i];
   const length=[.082,.091,.081,.063][i],splay=(1.1-i)*.012,drop=[.002,.020,.034,.031][i],r=[.0112,.0118,.0106,.0095][i];
   wizardSections(forearm,[
    [x,y,z,r*1.21,r*1.18],[x+splay*.25,y+.005,z+length*.29,r*1.10,r*1.07],
    [x+splay*.45,y+.006-drop*.21,z+length*.45,r*1.14,r*1.07],
    [x+splay*.73,y+.006-drop*.59,z+length*.71,r*.88,r*.83],
    [x+splay*.9,y+.004-drop*.8,z+length*.87,r*.91,r*.83],
    [x+splay,y-drop,z+length,r*.53,r*.54]
   ],[1,0,0],skin,tools);
  }
  wizardSections(forearm,[
   [-.127,-.389,.229,.017,.017],[-.113,-.393,.242,.017,.015],
   [-.100,-.394,.257,.015,.013],[-.093,-.388,.275,.013,.012],
   [-.09,-.382,.284,.008,.008]
  ],[1,0,0],skin,tools);
 }
 if(look===2||look===5){
  sweep(forearm,[[side*.166,-.376,.200],[side*.172,-.364,.217],[side*.177,-.355,.233]],.0033,p.edge,5);
 }
}

function dressWizard(look,body,coat,cloak,hem,tools){
 const {T,shape,oval,sweep,shaft}=tools,p=WIZARD_REGALIA[look];
 const parameters=[
  [.31,.149,.063,.071],[.22,.119,.021,.022],[.25,.148,.073,.028],
  [.279,.131,.025,.040],[.28,.157,.045,.089],[.20,.145,.025,.019]
 ][look];
 const [drop,backDrop,asymmetry,fray]=parameters;
 // Close the neckline between the live neck joint and the outer yoke. A
 // rising bias-cut facing remains visible beneath the chin in portrait view.
 shape(body,regaliaGrid(T,8,56,(v,u)=>{
  const a=2*Math.PI*u,front=Math.cos(a),s=Math.sin(a);
  const folds=(.0045*Math.sin(7*a+.8*v)+.0028*Math.sin(12*a-v))*(.25+Math.sin(Math.PI*v));
  const width=.055+.104*v+folds,depth=.054+.103*v+folds;
  const top=1.654-.025*Math.max(0,front)-.006*s;
  const height=top+(1.590-top)*Math.pow(v,.72)+folds*.64;
  return [s*width,height,front*depth-.011*(1.-v)];
 }),p.lining);
 // Sample the mantle once for cloth, bound edges and applied embroidery. Its
 // neckline sits under the head; the outer edge drops lower behind the arms.
 function mantlePoint(u,t,lift=0){
  const opening=.27-.110*t,angle=opening+u*(2*Math.PI-2*opening);
  const x=Math.sin(angle),z=Math.cos(angle),aft=(1-z)*.5,side=Math.abs(x);
  const shoulder=Math.sin(t*Math.PI*.72),edge=Math.pow(t,1.8);
  const fold=(.007*Math.sin(angle*14.+t*.62)+.0045*Math.sin(angle*9.-t*.71))*(.2+.8*t);
  const wx=.143+.237*shoulder+.04*t, wz=.142+(.070+.034*aft)*Math.sin(t*1.55);
  const notch=fray*(.28*Math.sin(angle*7+.83)+.18*Math.cos(angle*13));
  const slope=.032*t+edge*(drop*(.28+.47*side)+backDrop*aft+asymmetry*(x<0?-x:0)+notch);
  return [x*(wx+fold+lift),1.606-slope+lift*.5,z*(wz+fold+lift)-.026*aft];
 }
 function clothBand(batch,from,to,color,lift=0){
  shape(batch,regaliaGrid(T,2,52,(v,u)=>mantlePoint(u,from+(to-from)*v,lift)),color);
 }
 shape(body,regaliaGrid(T,8,56,(v,u)=>mantlePoint(u,v)),p.mantle);
 clothBand(body,.907,1.,p.lining,.002);
 clothBand(body,.919,.936,p.edge,.0036);
 if(look===1||look===2||look===5)clothBand(body,.964,.977,p.trim,.0042);
 if(look===0||look===4){
  // A second weathered capelet lies across the upper shoulder; a turned hem
  // leaves shallow ridges that still survive at the gameplay camera distance.
  shape(body,regaliaGrid(T,5,45,(v,u)=>mantlePoint(u,.05+v*.63,.009)),p.cape);
  clothBand(body,.643,.681,p.lining,.011);
 }
 if(look===1||look===3){
  // Short paired branches are raised embroidery, following the surface
  // instead of projecting rigid spikes from the shoulders.
  for(const direction of [0,1]){
   for(let leaf=0;leaf<6;leaf++){
    const u=.042+.05*leaf,mirror=a=>direction?1.-a:a;
    const trace=(a,v)=>mantlePoint(mirror(a),v,.005);
    sweep(body,[trace(u-.013,.90),trace(u,.797),trace(u+.012,.704)],.0036,p.trim,5);
    sweep(body,[trace(u,.80),trace(u-.012,.764),trace(u-.017,.72)],.0032,p.edge,5);
   }
  }
 }
 if(look===5){
  for(const u of [.205,.795]){
   // Three curved lames articulate visually beneath the funerary mantle.
   for(let j=0;j<3;j++){
    const band=(v,k)=>mantlePoint(u+(k-.5)*(.18-j*.016),.48+j*.12+v*.113,.008-j*.0011);
    shape(body,regaliaGrid(T,2,15,band),j===1?0x303b49:0x534c43);
    shape(body,regaliaGrid(T,1,15,(v,k)=>band(.83+v*.13,k)),p.edge);
   }
  }
 }
 // Collar pin, a short loop of chain and a hanging focus give each upper
 // torso a different center of weight above the belt. Fit them to the
 // finished cloth, including the underlying robe in the mantle's front split.
 const panels=[];
 for(let i=0;i<body.pos.length;i+=9){
  const a=new T.Vector3().fromArray(body.pos,i),b=new T.Vector3().fromArray(body.pos,i+3),c=new T.Vector3().fromArray(body.pos,i+6);
  if(Math.max(a.y,b.y,c.y)>=1.25&&Math.min(a.y,b.y,c.y)<=1.58&&Math.max(a.z,b.z,c.z)>0)panels.push([a,b,c]);
 }
 const ray=new T.Ray(new T.Vector3(),new T.Vector3(0,0,-1)),hit=new T.Vector3();
 function chestDepth(x,y){
  ray.origin.set(x,y,.6);
  let z=0;
  for(const [a,b,c] of panels)if(ray.intersectTriangle(a,b,c,false,hit))z=Math.max(z,hit.z);
  return z;
 }
 function chain(point,radius){
  const count=24,points=Array.from({length:count+1},(_,i)=>{
   const [x,y]=point(i/count);
   return [x,y,chestDepth(x,y)+radius+.0035];
  });
  // A chain spans a recessed fold. Keep the highest support on either
  // side of that fold and interpolate between those contact points.
  const supports=[];
  for(let i=0;i<=count;i++){
   while(supports.length>=2){
    const b=supports[supports.length-1],a=supports[supports.length-2];
    if((points[b][2]-points[a][2])/(b-a)>(points[i][2]-points[b][2])/(i-b))break;
    supports.pop();
   }
   supports.push(i);
  }
  for(let j=1;j<supports.length;j++){
   const a=supports[j-1],b=supports[j];
   for(let i=a+1;i<b;i++)points[i][2]=points[a][2]+(points[b][2]-points[a][2])*(i-a)/(b-a);
  }
  sweep(body,points,radius,p.edge,6);
 }
 function pin(x,y,rx,ry,stone){
  const dx=(chestDepth(x+.009,y)-chestDepth(x-.009,y))/.018;
  const dy=(chestDepth(x,y+.009)-chestDepth(x,y-.009))/.018;
  const outward=new T.Vector3(-dx,-dy,1).normalize();
  const rotation=new T.Quaternion().setFromUnitVectors(new T.Vector3(0,0,1),outward);
  const center=new T.Vector3(x,y,chestDepth(x,y)+.006);
  shape(body,new T.SphereGeometry(1,16,10),p.edge,center.toArray(),[rx,ry,.012],rotation);
  center.addScaledVector(outward,.012);
  shape(body,new T.SphereGeometry(1,16,10),stone,center.toArray(),[rx*.67,ry*.72,.008],rotation);
 }
 const claspX=[-.12,0,-.128,0,.098,0][look];
 const claspY=[1.46,1.51,1.49,1.48,1.46,1.505][look];
 if(look!==0){
  for(const side of [-1,1]){
   const x=side*.215,drop=Math.abs(x-claspX)*.12;
   chain(t=>[x+(claspX-x)*t,1.535+(claspY-1.535)*t-drop*Math.sin(Math.PI*t)],.0046);
  }
 }
 pin(claspX,claspY,.037,.045,[0x736b55,0x405e78,0x617578,0xada491,0x626947,0x454954][look]);
 if(look===2||look===5){
  for(let i=0;i<2;i++){
   const y=1.472-i*.052;
   chain(t=>[(t-.5)*.355,y+.027+.010*t-.096*Math.sin(Math.PI*t)],.0038);
  }
  chain(t=>[.002,1.356-.061*t],.0038);
  pin(.002,1.295,.019,.027,p.trim);
 }
 // Split front stole. Each half remains on its original hinge in the fallen
 // pose. The tailored width and borders are visible under a raised arm.
 if(look===1||look===2||look===3||look===5){
  const width=look===3?.07:.05;
  for(const s of [-1,1]){
   const panel=(v,u)=>{
    const x=s*(.076+.111*v+(u-.5)*width*(1+.58*v));
    const skirtRadius=.20+.26*Math.pow(v,.84);
    const front=.185+.165*Math.pow(v,.86);
    return [x,1.055-v*(1.055-hem-.096)-.038*(1.-Math.abs(2*u-1))*v*v,
     front*Math.sqrt(Math.max(.12,1-(x/skirtRadius)**2))+.014+.005*Math.cos(v*5+u*4)];
   };
   shape(coat,regaliaGrid(T,9,5,panel),p.mantle);
   for(const edgeU of [.03,.91]){
    shape(coat,regaliaGrid(T,9,1,(v,u)=>{
     const xyz=panel(v,edgeU+u*.06);xyz[2]+=.0028;return xyz;
    }),p.edge);
   }
  }
 }
 if(look===0||look===4){
  const x=look===0?.207:-.207;
  sweep(body,[[x*.66,1.096,.125],[x*.87,1.07,.154],[x,1.032,.152]],.014,p.leather,7);
  oval(coat,[x,.982,.122],[.073,.089,.056],p.leather,.16);
  oval(coat,[x,1.015,.145],[.068,.044,.048],0x60564a,.22);
  oval(coat,[x,1.003,.19],[.011,.010,.007],p.edge);
 }
 // The back carries one legible seam running with the cape joint. Its
 // downward curve stays well above the gameplay rig's ground contact.
 for(const s of [-1,1]){
  const seam=[[s*.124,.012,-.101],[s*.229,-.185,-.15],[s*.239,-.52,-.216],[s*.343,hem-1.386,-.433]];
  sweep(cloak,seam,look===0||look===4?.007:.010,p.lining);
 }
}
