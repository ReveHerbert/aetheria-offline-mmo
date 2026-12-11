// Joint-local studies of the six Lysmer Wizards. The head looks down +Z.
// Each material family shares an indexed mesh, including all of its ridges
// and locks. Only the neck joint needs an animation track.
function sculptWizardHead(T, head, look) {
 const groups=new Map(),turn=Math.PI*2;
 const elder=look===0,queen=look===1,scholar=look===2,oracle=look===3,pilgrim=look===4,mask=look===5;
 const woman=queen||oracle;
 const width=[1,.94,1.04,.97,.94,.96][look],height=[1,1.02,1.02,.985,.99,1.02][look];
 const skin=[0xb68f79,0xc3a292,0x76513e,0xb89987,0x9e8170,0x9eacac][look];
 const hair=[0x9e998a,0xb8b8b2,0x282522,0xa7a39c,0x524a42,0x353c3e][look];
 const lipTint=[0x926e61,0xaf817c,0x704c42,0x997970,0x89695e,0xa4adac][look];
 const iris=[0x617273,0x607a82,0x4a382c,0x53646b,0x5c6356,0x192028][look];
 const flesh=mask?'wizard_metal':'wizard_skin', hairRole='wizard_hair', metal='wizard_metal', wool='wizard_wool';
 const V=(x,y,z)=>new T.Vector3(x,y,z),lerp=(a,b,t)=>a+(b-a)*t;
 const clamp=(v,l,h)=>Math.max(l,Math.min(h,v));
 const falloff=t=>Math.exp(-t*t);
 const bump=(x,y,cx,cy,dx,dy)=>falloff((x-cx)/dx)*falloff((y-cy)/dy);
 function meshGrid(role,tint,n,m,point,options={}) {
  const positions=[],indices=[],uv=[],colors=[],color=new T.Color(tint);
  for(let j=0;j<=m;j++)for(let i=0;i<=n;i++){
   const u=i/n,v=j/m,p=point(u,v);
   positions.push(...p);
   const tex=options.uv?options.uv(u,v,p):[u,v];uv.push(...tex);
   const f=options.tone?options.tone(u,v,p):1;
   colors.push(color.r*f,color.g*f,color.b*f);
  }
  for(let j=0;j<m;j++)for(let i=0;i<n;i++){
   const a=j*(n+1)+i,b=a+1,c=a+n+1,d=c+1;
   if(options.flip)indices.push(a,c,b,b,c,d);else indices.push(a,b,c,b,d,c);
  }
  const g=new T.BufferGeometry();
  g.setAttribute('position',new T.Float32BufferAttribute(positions,3));
  g.setIndex(indices);g.computeVertexNormals();
  const norms=Array.from(g.attributes.normal.array);
  if(options.seam)for(let j=0;j<=m;j++){
   const a=3*j*(n+1),b=a+n*3;
   const avg=V(norms[a]+norms[b],norms[a+1]+norms[b+1],norms[a+2]+norms[b+2]).normalize();
   for(const at of [a,b]){norms[at]=avg.x;norms[at+1]=avg.y;norms[at+2]=avg.z;}
  }
  if(!groups.has(role))groups.set(role,{p:[],n:[],uv:[],rgb:[],idx:[]});
  const batch=groups.get(role),start=batch.p.length/3;
  batch.p.push(...positions);batch.n.push(...norms);batch.uv.push(...uv);batch.rgb.push(...colors);
  for(const index of indices)batch.idx.push(start+index);
  g.dispose();
 }
 function rings(role,color,rows,n=32,warp=null) {
  meshGrid(role,color,n,rows.length-1,(u,v)=>{
   const a=u*turn,row=rows[Math.round(v*(rows.length-1))];
   const [y,rx,rz,z=0,x=0]=row;
   const p=[x+rx*Math.sin(a),y,z+rz*Math.cos(a)];
   return warp?warp(p,a,v):p;
  },{seam:true,tone:(u,v)=>.94+.07*Math.cos(3*u*turn+.4*v)});
 }
 function ellipsoid(role,tint,c,d,n=12,m=7){
  meshGrid(role,tint,n,m,(u,v)=>{
   const lat=(v-.5)*Math.PI*.997,a=u*turn,k=Math.cos(lat);
   return [c[0]+Math.sin(a)*k*d[0],c[1]+Math.sin(lat)*d[1],c[2]+Math.cos(a)*k*d[2]];
  },{seam:true});
 }
 function tube(role,tint,points,radii,sides=6,steps=(points.length-1)*3){
  const curve=new T.CatmullRomCurve3(points.map(p=>V(...p)));
  const frames=curve.computeFrenetFrames(steps,false);
  const pts=Array.from({length:steps+1},(_,i)=>curve.getPointAt(i/steps));
  meshGrid(role,tint,sides,steps,(u,v)=>{
   const i=Math.round(v*steps),a=u*turn,f=v*(radii.length-1),k=Math.floor(f);
   const radius=lerp(radii[k],radii[Math.min(k+1,radii.length-1)],f-k);
   return pts[i].clone().addScaledVector(frames.normals[i],radius*Math.cos(a))
    .addScaledVector(frames.binormals[i],radius*Math.sin(a)).toArray();
  },{seam:true,flip:false});
 }
 function lock(tint,points,radii,depth=.68,role=hairRole,textureBand=0){
  const curl=textureBand===8;
  const steps=(points.length-1)*(curl?2:3),curve=new T.CatmullRomCurve3(points.map(p=>V(...p)));
  const pointsAt=Array.from({length:steps+1},(_,i)=>curve.getPointAt(i/steps));
  meshGrid(role,tint,curl?5:8,steps,(u,v)=>{
   const i=Math.round(v*steps),p=pointsAt[i],a=turn*u,f=v*(radii.length-1),k=Math.floor(f);
   const r=lerp(radii[k],radii[Math.min(radii.length-1,k+1)],f-k);
   const tangent=curve.getTangentAt(v).normalize(),side=V(0,0,1).cross(tangent);
   if(side.lengthSq()<.05)side.copy(V(1,0,0).cross(tangent));side.normalize();
   const back=tangent.clone().cross(side).normalize();
   return p.clone().addScaledVector(side,r*Math.cos(a)).addScaledVector(back,r*depth*Math.sin(a)).toArray();
  },{seam:true,uv:(u,v)=>[textureBand+u,v],tone:(u,v)=>.94+.09*Math.cos(turn*u*3+.4*Math.sin(5*v))});
 }
 // Vertical cranial sections: chin, mandibular angle, zygoma, temple,
 // parietal vault. The occiput extends further back than the brow extends forward.
 const profile=[
  [.014,.023,.042,.034,.014],[.027,.049,.062,.047,.012],[.051,.071,.073,.064,.007],
  [.079,.080,.083,.086,.004],[.114,.087,.089,.104,.001],[.152,.096,.092,.116,-.001],
  [.188,.098,.090,.121,-.003],[.223,.100,.093,.122,-.005],[.256,.098,.091,.119,-.007],
  [.285,.089,.081,.109,-.009],[.307,.073,.067,.088,-.010],[.322,.046,.039,.061,-.012],
  [.330,.012,.013,.020,-.014]
 ];
 function section(y){
  let k=1;while(k<profile.length-1&&profile[k][0]<y)k++;
  const prev=profile[k-1],next=profile[k],t=clamp((y-prev[0])/(next[0]-prev[0]),0,1);
  const ring=prev.map((value,i)=>lerp(value,next[i],t));
  const jaw=falloff((y-.069)/.045),malar=falloff((y-.153)/.032);
  ring[1]*=1+(woman?-.105:scholar?.075:pilgrim?-.058:0)*jaw+(woman?.028:elder?-.025:0)*malar;
  return ring;
 }
 function relief(x,y){
  const a=Math.abs(x),noseWidth=scholar?1.19:woman?.88:1,age=elder||pilgrim?1:.45;
  return .011*bump(a,y,.060,.155,.026,.024)       // cheekbone
   -.013*bump(a,y,.040,.188,.027,.014)           // orbit
   +.009*bump(a,y,.039,.205,.033,.011)           // supraorbital arch
   +.024*bump(x,y,0,.165,.013*noseWidth,.040)
   +(woman?.031:elder?.044:.039)*bump(x,y,0,.134,.016*noseWidth,.014)
   +.020*bump(a,y,.016*noseWidth,.130,.009*noseWidth,.009)
   +.008*bump(a,y,.011,.104,.010,.020)
   +.008*bump(x,y,0,.083,.036,.025)
   +.012*bump(x,y,0,.047,.035,.017)
   -.005*age*bump(a,y,.034+(.128-y)*.25,.100,.005,.041);
 }
 function faceDepth(x,y){
  const [,r,depth,,cz]=section(y),cf=Math.sqrt(Math.max(0,1-(x/r)**2));
  return cz+depth*Math.pow(cf,.73)+relief(x,y)*Math.min(1,cf*1.6);
 }
 const tile=[0,1,2,1,3,0][look];
 function portraitUV(_u,_v,p){
  // The paint is a forehead-cropped frontal study. Register its eyes (.28),
  // nose base (.56), lips (.74) and chin (.98) to the modeled landmarks.
  const fx=clamp(.5+p[0]/(.200*width),.018,.982),fy=clamp((.250-p[1]/height)*4.45,.012,.984);
  return [((tile%2)+fx)*.5,1-(Math.floor(tile/2)+fy)*.5];
 }
 meshGrid(mask?metal:'wizard_visage',skin,64,42,(u,v)=>{
  const a=(u-.5)*turn,y=lerp(.014,.330,v),[,r,front,back,cz]=section(y);
  const x=r*Math.sin(a),cf=Math.cos(a);
  const z=cf>=0?faceDepth(x,y):cz+back*cf;
  return [x*width,y*height,z];
 },{seam:true,uv:portraitUV,tone:(u,v,p)=>.98+.035*Math.cos((u-.5)*turn)-.050*falloff((v-.12)/.12)+.018*Math.sin(p[0]*137+p[1]*36)});
 // The neck meets beneath the collar and sits behind the jaw.
 rings(flesh,skin,[[-.067,.070,.062,-.017],[-.018,.060,.055,-.015],[.035,.051,.056,-.010],[.071,.058,.060,-.010]],22);
 function onFace(x,y,push=0){return [x*width,y*height,faceDepth(x,y)+push];}
 for(const sign of [-1,1]){
  const eyeX=sign*.040,eyeY=.187,half=woman?.0196:.0192;
  const centers=[[.308,.715,.275],[.301,.694,.292],[.297,.730,.278],[.299,.714,.263]][tile];
  const eyeUV=(u,v,p)=>{
   const mapped=portraitUV(u,v,p);
   mapped[0]+=(centers[sign<0?0:1]-(sign<0?.3:.7))*.5;
   mapped[1]-=(centers[2]-(.250-eyeY)*4.45)*.5;
   return mapped;
  };
  const atEye=(u,v)=>{
   const x=eyeX+(u*2-1)*half,arc=Math.pow(Math.max(.003,Math.sin(Math.PI*u)),.82);
   const y=eyeY+(u-.5)*sign*.002+arc*lerp(-.0043,.0057,v);
   return onFace(x,y,.0042+.0030*arc*Math.sin(Math.PI*v));
  };
  if(!oracle){
   meshGrid(mask?metal:'wizard_visage',mask?0x20272a:scholar?0x8c8178:0xa99c8f,16,6,atEye,{uv:eyeUV});
   if(!mask){
    // Clip the circular iris to the same curved eye opening as the sclera.
    // A flat ball placed in front of this slanted socket pokes through a lid.
    for(const pupil of [false,true]){
     const r=pupil?.0037:.0071;
     meshGrid('wizard_visage',pupil?0x242623:iris,14,6,(u,v)=>{
      const x=(u*2-1)*r,ey=.5+x/(half*2),arc=Math.pow(Math.max(.003,Math.sin(Math.PI*ey)),.82);
      const radiusY=Math.sqrt(Math.max(0,r*r-x*x));
      const y=lerp(Math.max(-radiusY,-.0043*arc),Math.min(radiusY,.0057*arc),v);
      const normalized=clamp((y/arc+.0043)/.010,0,1);
      const p=atEye(ey,normalized);
      p[2]+=pupil?.0011:.0006;
      return p;
     },{uv:eyeUV});
    }
   }
   for(const lid of [0,1]){
    const pts=Array.from({length:7},(_,i)=>atEye(i/6,lid));
    tube(flesh,mask?0xa9b8b5:skin,pts,lid?[.0006,.0023,.003,.0032,.0027,.0019,.0006]:[.0005,.0014,.0018,.002,.0017,.0012,.0005],5,12);
   }
   // The brow hairs follow the form of the frontal bone instead of resting on the eyeball.
   if(!mask){
    const pts=Array.from({length:6},(_,i)=>{const u=i/5;return onFace(sign*(.017+.051*u),.204+.008*Math.sin(u*Math.PI)-.004*u,.002);});
    lock(elder?0x827a69:scholar?0x3e322b:queen?0x88847b:0x655b4e,pts,[.002,.0048,.0042,.0038,.0026,.0007],.65);
   }
  }
  // Helix, concha and antihelix, in the slanted plane of the outer ear.
  const earX=width*(scholar?.100:.098);
  ellipsoid(flesh,skin,[sign*earX,.154*height,-.006],[.013,.030,.018],14,9);
  if(!mask){
   ellipsoid(flesh,scholar?0x624239:0xa27b70,[sign*(earX+.009),.156*height,.000],[.0042,.017,.009],12,7);
   const earPoints=[[.001,-.020,.005],[.009,-.007,.014],[.012,.013,.010],[.009,.025,-.002],[.004,.012,-.015],[.003,-.009,-.012]].map(([x,y,z])=>[sign*(earX+x),(.154+y)*height,-.003+z]);
   tube(flesh,skin,earPoints,[.002,.003,.004,.004,.003,.0015],5);
   ellipsoid(flesh,scholar?0x4f3830:0x705952,onFace(sign*.013,.127,.002),[.0042,.0019,.0009],9,5);
  }
 }
 // Upper lip, cupid's bow and lower vermilion are separate from the chin pad.
 for(const upper of [false,true]){
  const span=scholar?.033:.030;
  meshGrid(mask?metal:'wizard_visage',lipTint,20,4,(u,v)=>{
   const x=(u*2-1)*span,shape=Math.pow(Math.max(.001,Math.sin(Math.PI*u)),.7);
   const center=.085+.0014*Math.cos(x/span*Math.PI)-.0018*falloff(x/.006);
   const thickness=upper?(.0053+.002*falloff((Math.abs(x)-.009)/.005)):.0060;
   const y=center+shape*(upper?thickness*v:-thickness*(1-v));
   return onFace(x,y,.0015+shape*(.0028+.0032*Math.sin(Math.PI*v)));
  },{uv:portraitUV});
 }
 const seam=Array.from({length:9},(_,i)=>{const x=(i/4-1)*.029;return onFace(x,.085+.0014*Math.cos(x/.030*Math.PI)-.0018*falloff(x/.006),.0040);});
 tube(flesh,mask?0x596366:scholar?0x49332d:0x775949,seam,[.0003,.0009,.0012,.0013,.0011,.0013,.0012,.0009,.0003],5,14);
 function hairCap(tint){
  meshGrid(hairRole,tint,64,14,(u,v)=>{
   const a=(u-.5)*turn,f=Math.cos(a),line=.186+.066*f-.017*Math.pow(Math.sin(a),2);
   const y=lerp(line,.333,v),[,r,,back,cz]=section(Math.min(y,.329));
   const grain=.0017*Math.cos(23*a+7*v);
   const shell=(.008+grain)*(1-.65*Math.pow(v,6)),x=r*Math.sin(a);
   const z=f>0?faceDepth(x,Math.min(y,.329)):cz+f*back;
   return [x*width+shell*Math.sin(a),(y+shell*.6)*height,z+f*shell];
  },{seam:true,tone:(u,v)=>.98+.12*Math.sin(u*turn*23+v*7)});
 }
 function croppedCurls(){
  const crown=(angle,v,lift=0)=>{
   const s=Math.sin(angle),f=Math.cos(angle);
   const temple=falloff((Math.abs(angle)-1.34)/.24);
   const margin=.190+.067*f-.010*s*s-.020*temple
    +.0025*Math.sin(9*angle+.4)+.0018*Math.cos(17*angle);
   const y=lerp(margin,.332,v),[,r,,back,cz]=section(y);
   const fade=clamp(v/.12,0,1),crownTaper=clamp((1-v)/.045,0,1);
   const coil=.0018*Math.sin(19*angle+v*24)*Math.cos(11*angle-v*25);
   const shell=.0008+fade*(.0058+coil)+lift;
   const x=r*s,z=f>=0?faceDepth(x,y):cz+back*f;
   return [(x*width+s*shell)*crownTaper,y*height+(.002+shell)*v,
    cz+(z-cz+shell*f)*crownTaper];
  };
  meshGrid(hairRole,0x35312d,96,24,(u,v)=>crown((u-.5)*turn,v),{
   seam:true,uv:(u,v)=>[2+u,v],tone:(u,v)=>.96+.06*Math.sin(u*turn*13+v*27)
  });
  // Overlapping C-shaped locks break the hairline and carry a soft, close
  // nap over the rounded scalp. Each row has fewer curls toward the crown.
  const shades=[0x37332e,0x302d29,0x3c3631,0x332f2c];
  for(let row=0;row<8;row++){
   const count=32-3*row;
   for(let j=0;j<count;j++){
    const seed=j*13.7+row*1.91;
    const a=turn*((j+(row%2)*.5+.14*Math.sin(seed))/count-.5);
    const v=.021+row*.126+.018*Math.sin(seed*1.4);
    const pts=Array.from({length:6},(_,i)=>{
     const t=i/5,theta=lerp(-1.12,2.7,t)+.47*Math.sin(seed);
     let phi=a+(.072+.033*v)*Math.sin(theta)+.027*t;
     phi=Math.atan2(Math.sin(phi),Math.cos(phi));
     return crown(phi,clamp(v+.038*Math.cos(theta)+.011*t,0,.974),.0008+.0012*Math.sin(Math.PI*t));
    });
    lock(shades[(j+row)%4],pts,[.0007,.0023,.0032,.0027,.0017,.0004],.73,hairRole,8);
   }
  }
 }
 function flowingHair(tint,count,long){
  const point=(angle,v,lift=0)=>{
   const wave=.060*Math.sin(v*7+angle*2)+.048*Math.sin(v*12-angle*3);
   const a=angle+v*wave,s=Math.sin(a),f=Math.cos(a);
   const taper=1-.15*v*v,locks=.004*Math.cos(angle*count*.87+v*4)+.0018*Math.cos(angle*count*1.66-v*5);
   const rootY=elder||pilgrim?.232:.284;
   const y=lerp(rootY,long?-.135:.015,v)+v*v*(.013*Math.sin(angle*5.2)+.014*Math.cos(angle*count*.87));
   if(v<.38){
    const [,r,,back,cz]=section(y),x=r*s;
    const shell=.008+locks+lift;
    return [x*width+s*shell,y*height,(f>=0?faceDepth(x,y):cz+f*back)+f*shell];
   }
   const topY=lerp(rootY,long?-.135:.015,.38),[,r,,back,cz]=section(topY);
   const x=r*s,z=f>=0?faceDepth(x,topY):cz+f*back,t=(v-.38)/.62;
   const rx=lerp(r*width*1.02,(long?.135:.105)*taper,t)+.008+locks+lift;
   return [s*rx,y*height,z+f*(.008+locks+lift+t*.016)-t*(long?.095:.044)];
  };
  meshGrid(hairRole,tint,100,24,(u,v)=>point(.94+u*(turn-1.88),v),{flip:true,tone:(u,v)=>.90+.14*Math.cos((.94+u*(turn-1.88))*count*.87+v*4)});
  // Fine, overlapping ribbon edges lie in the same hair mass. The ends have
  // separate lengths but share a silhouette down to the shoulders.
  for(let j=0;j<count;j++){
   const start=.94+(j+.1)/count*(turn-1.88),span=(turn-1.88)/count*.98;
   meshGrid(hairRole,tint,5,13,(u,v)=>{
    const edge=Math.sin(Math.PI*u),angle=start+span*u*(1-.64*v*v)+.045*Math.sin(j*1.9+v*6)*v;
    const p=point(angle,v,.0015+.002*edge);
    p[1]-=.014*v*v*edge;
    return p;
   },{flip:true,tone:(u,v)=>.89+.19*Math.sin(Math.PI*u)+.05*Math.cos(4*Math.PI*u+v)});
  }
 }
 function grownBeard(long){
  const sweep=1.48;
  const beardAt=(angle,v,lift=0)=>{
   const a=angle+v*(long?.056:.016)*Math.sin(7*v+3*angle),s=Math.sin(a),f=Math.cos(a);
   const cheek=Math.pow(Math.abs(Math.sin(angle)),2.3);
   const top=.061+.075*cheek+.003*Math.cos(5*angle)-.002*Math.sin(8*angle);
   if(!long){
    // Sample the modeled cheek in its own coordinates. A constant-width
    // ribbon cuts through the shrinking mandible as it approaches the chin.
    const bottom=.018+.073*cheek,y=lerp(top,bottom,v);
    const r=section(y)[1],x=r*s;
    const thickness=.0009+.0029*Math.sin(v*Math.PI)+lift;
    return [x*width+s*thickness,y*height,faceDepth(x,y)+f*thickness];
   }
   const end=-.145+.074*cheek+.009*Math.sin(8*angle);
   const y=lerp(top,end,v),r=section(top)[1],x=r*s;
   const along=clamp((top-y)/.082,0,1);
   const beardWidth=lerp(r*width,.081-.029*v,along);
   const root=faceDepth(x,top);
   // The long growth falls over the outer edge of the standing collar.
   const chest=.091+.064*f+.38*Math.max(0,.026-y);
   const depth=lerp(root,chest,along);
   return [s*(beardWidth+lift)+.003*v*Math.sin(9*v+2*angle),y*height,depth+f*lift];
  };
  const band=long?6:4,bodyLength=long?.83:1;
  meshGrid(hairRole,long?0x97918a:0x3a302a,88,22,(u,v)=>{
   const a=(u*2-1)*sweep;
   const end=bodyLength+(long?.032*Math.sin(19*a+.6):0);
   return beardAt(a,v*end);
  },{flip:true,uv:(u,v)=>[band+u,v],tone:(u,v)=>.95+.045*Math.sin(14*turn*u+v*5)});
  if(long){
   // Narrow locks overlap and taper individually below the undergrowth.
   // Their paths curve across the jaw before falling onto the chest.
   const shades=[0xa29d94,0xaaa49c,0x908b82,0x9d9892,0xb4aca1];
   for(let j=0;j<57;j++){
    const seed=j*2.39,angle=lerp(-sweep,sweep,(j+.5)/57);
    const start=.025+.14*(.5+.5*Math.sin(seed));
    const end=.88+.16*(.5+.5*Math.sin(seed*1.41));
    const size=.0034+.0014*(.5+.5*Math.sin(seed*2.2));
    const pts=Array.from({length:7},(_,i)=>{
     const t=i/6,v=lerp(start,end,t);
     return beardAt(angle+.066*Math.sin(v*8+seed)*v,v,.0009+.0015*Math.sin(t*Math.PI));
    });
    lock(shades[j%5],pts,[.0005,size*.72,size,size*.94,size*.77,size*.49,.00018],.65);
   }
  }else{
   const shades=[0x3a302a,0x443832,0x302a27];
   for(let row=0;row<4;row++)for(let j=0;j<31;j++){
    const seed=j*2.83+row*1.25,angle=(2*(j+.45*(row%2))/31-1)*sweep;
    const start=.04+.207*row+.041*Math.sin(seed);
    const pts=Array.from({length:4},(_,i)=>{
     const t=i/3;
     return beardAt(angle+.025*Math.sin(seed+t*3),start+t*.17,.0006+.0007*Math.sin(t*Math.PI));
    });
    lock(shades[(j+row)%3],pts,[.00045,.00145,.0012,.00035],.72,hairRole,8);
   }
  }
  for(const s of [-1,1]) for(let j=0;j<3;j++){
   const points=[onFace(s*.002,.106-j*.001,.002),onFace(s*.018,.102-j*.002,.004),onFace(s*.031,.094-j*.002,.006),
    onFace(s*(.037+j*.003),long?.069-j*.004:.087-j*.002,.003)];
   lock(long?0xb7af9c:0x3b302b,points,[.002,.005,.005,.0005],.7);
  }
 }
 function crookedHat(fen){
  const felt=fen?0x3a4440:0x575958,piping=fen?0x595c4e:0x74746b;
  const brimAt=(u,v)=>{
   const a=(u-.5)*turn,edge=1-v,f=Math.cos(a),s=Math.sin(a);
   const rx=lerp(fen?.273:.255,.102,v),rz=lerp(fen?.245:.232,.109,v);
   const deform=1+edge*(.037*Math.sin(a*3+look)+.021*Math.sin(a*6-1));
   return [rx*s*deform-edge*.012,.243+edge*(.020*Math.sin(a*2-.5)+.013*s+.014*f-.011*Math.sin(a*3)),rz*f*deform-.017];
  };
  meshGrid(wool,felt,64,6,brimAt,{seam:true,tone:(u,v)=>.92+.10*v+.044*Math.sin(u*turn*9+v*5)});
  tube(wool,piping,Array.from({length:33},(_,i)=>brimAt(i/32,0)),Array(33).fill(.0027),5,64);
  const flip=fen?-1:1;
  rings(wool,felt,[[.237,.115,.126,-.014],[.256,.119,.125,-.014],[.269,.115,.121,-.015],
   [.293,.110,.117,-.016],[.329,.087,.096,-.023,-.004*flip],[.354,.084,.085,-.037,-.014*flip],
   [.361,.071,.078,-.040,-.017*flip],[.398,.064,.065,-.062,-.032*flip],[.409,.049,.056,-.074,-.039*flip],
   [.435,.040,.046,-.104,-.055*flip],[.452,.029,.035,-.133,-.071*flip],[.450,.021,.024,-.164,-.084*flip],
   [.435,.014,.017,-.186,-.094*flip],[.409,.002,.004,-.207,-.101*flip]],44,
   (p,a,v)=>[p[0]+.004*Math.cos(5*a+v*4),p[1]+.005*Math.sin(a*2+v*5),p[2]]);
  rings(wool,0x504539,[[.248,.121,.129,-.013],[.269,.118,.125,-.015]],42);
  tube(metal,0x978261,[[.064,.249,.095],[.078,.252,.088],[.075,.267,.087],[.061,.265,.096],[.064,.249,.095]],Array(5).fill(.0025),5,12);
 }
 function circlet(dark){
  const tint=dark?0x8e7950:0xb1aaa0,level=dark?.260:.230;
  rings(metal,tint,[[level,.104,.111,-.009],[level+.009,.104,.111,-.009]],40);
  for(let i=0;i<11;i++){
   const a=i/11*turn,s=Math.sin(a),c=Math.cos(a),h=.048+.039*Math.pow((c+1)/2,3)+.014*Math.sin(i*2.63);
   const branch=(angle,y,dist)=>[Math.sin(angle)*dist,level+y,Math.cos(angle)*(dist+.006)-.010];
   const path=[branch(a,0,.101),branch(a+.07,h*.4,.116),branch(a-.02,h*.77,.125),branch(a-.10,h,.139)];
   tube(metal,tint,path,[.0045,.0036,.0024,.0005],5);
   tube(metal,tint,[path[1],branch(a+.16,h*.63,.123),branch(a+.23,h*.74,.133)],[.0026,.0017,.0004],5);
   if(!dark&&i%2===0)ellipsoid(metal,0x94a9ab,path[1],[.0031,.0055,.0031],8,5);
  }
 }
 function drape(tint,covered){
  // An open mantle falls behind the face and folds onto the shoulders.
  meshGrid(wool,tint,42,16,(u,v)=>{
   const a=.87+u*(turn-1.74),f=Math.cos(a),s=Math.sin(a),k=Math.sin(Math.PI*v);
   const rx=lerp(.085,.175,v)+.014*k,rz=lerp(.105,.175,v);
   const fold=.007*Math.cos(a*15+v*2)+.003*Math.sin(a*27-v*3);
   return [s*(rx+fold),lerp(covered?.265:.281,-.113,v)+.025*Math.cos(a*5)*v, f*(rz+fold)-.027-.038*v];
  },{flip:true,tone:(u,v)=>.96+.12*Math.cos((.87+u*(turn-1.74))*15+v*2)});
 }
 if(elder||pilgrim){
  hairCap(hair);flowingHair(hair,elder?23:19,false);crookedHat(pilgrim);
  if(elder)grownBeard(true);
 }else if(queen){
  hairCap(hair);flowingHair(hair,31,true);circlet(false);
 }else if(scholar){
  croppedCurls();grownBeard(false);
 }else if(oracle){
  hairCap(hair);drape(0xc0b9a5,false);
  for(let i=0;i<4;i++)rings(wool,[0xbab3a4,0xc9c3b4,0xada99d,0xc5c0b3][i],
   [[.162+i*.009,.104,.110,-.003],[.182+i*.009,.105,.112,-.004]],42,
   (p,a)=>[p[0],p[1]+.009*Math.sin(a+.5)+.004*Math.sin(2*a+i*.6),p[2]]);
 }else{
  hairCap(0x303738);drape(0x36393c,true);circlet(true);
 }
 for(const [role,b] of groups){
  const geometry=new T.BufferGeometry();
  for(const [id,data,size] of [['position',b.p,3],['normal',b.n,3],['color',b.rgb,3],['uv',b.uv,2]])
   geometry.setAttribute(id,new T.Float32BufferAttribute(data,size));
  geometry.setIndex(b.idx);
  const material=new T.MeshStandardMaterial({color:0xffffff,vertexColors:true,
   side:T.DoubleSide,roughness:role===metal?.44:.76,metalness:role===metal?.61:0});
  material.userData.wizardSurface=role;
  const mesh=new T.Mesh(geometry,material);mesh.name=role;head.node.add(mesh);
 }
}
