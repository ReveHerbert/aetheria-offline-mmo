// The old tide bell hangs in a flooded harbor gallery. All heavy stonework
// rests on the banks, leaving the center of the sounding court open.
function buildDrownedBelfry(T, {stage, put, link, lantern, metal, masonry, north, south, left, right}){
 const bronze=0x9b8060, iron=0x384554, salt=0x88969d;
 const courses=[0x5c6872,0x69757c,0x52636c,0x748087];
 const turn=2*Math.PI;

 function timber(a,b,width,depth,color){
  const start=new T.Vector3(...a),line=new T.Vector3(...b).sub(start);
  const orientation=new T.Quaternion().setFromUnitVectors(new T.Vector3(0,1,0),line.clone().normalize());
  put('block',start.addScaledVector(line,.5).toArray(),[width,line.length(),depth],color,masonry,orientation);
 }
 function chain(x,z,top,count,size){
  for(let i=0;i<count;i++){
   const y=top-i*size*1.35;
   const yaw=(i%2?.41:1.98);
   const at=a=>[x+Math.cos(yaw)*size*.50*Math.cos(a),y+size*Math.sin(a),z+Math.sin(yaw)*size*.50*Math.cos(a)];
   for(let j=0;j<10;j++)link(at(turn*j/10),at(turn*(j+1)/10),size*.29,iron,metal);
  }
 }

 // Closed wedges with bevels on both edges of the seaward face. Individual
 // voussoirs follow a two-center Gothic arc, including a separate crown joint.
 const positions=[], colors=[], coords=[];
 function face(a,b,c,d,color){
  for(const p of [a,b,c,a,c,d]){
   positions.push(...p);colors.push(color.r,color.g,color.b);coords.push((p[0]+p[2]*.45)*.55,p[1]*.55)
  }
 }
 function arcade(bayLeft,bayRight,z,spring){
  const mid=(bayLeft+bayRight)/2, half=(bayRight-bayLeft)/2-.47, radius=half*1.50;
  for(const side of [-1,1]){
   function point(u,offset,depth){
    const phi=Math.PI-u*(Math.PI-Math.acos(-(radius-half)/radius));
    const ratio=1+offset/half;
    return [mid-side*ratio*(radius-half+radius*Math.cos(phi)),spring+ratio*radius*Math.sin(phi),z+depth];
   }
   for(let i=0;i<8;i++){
    const a=i/8+.0025,b=(i+1)/8-.0025;
    const color=new T.Color(courses[(i+(side>0?1:0))%4]);
    const loop=(t,edge,front)=>[point(a+t,edge,front),point(b-t,edge,front),point(b-t,.44-edge,front),point(a+t,.44-edge,front)];
    const back=loop(0,0,-.52), rim=loop(0,0,.24),cut=loop(.003,.032,.29);
    // Both halves use the same local sections but are mirrored at the crown.
    const quad=(p,q,r,s,col)=>side<0?face(s,r,q,p,col):face(p,q,r,s,col);
    quad(cut[3],cut[2],cut[1],cut[0],color);
    quad(back[0],back[1],back[2],back[3],color);
    for(let n=0;n<4;n++){
     const m=(n+1)%4;
     quad(back[n],rim[n],rim[m],back[m],color);
     quad(rim[n],cut[n],cut[m],rim[m],color.clone().multiplyScalar(1.13));
    }
   }
  }
 }
 const piers=[left+.63,-9.6,-2.05,3.8,9.65,right-.63];
 const archZ=-7.55, spring=1.85;
 for(let i=0;i<piers.length;i++){
  const x=piers[i],z=archZ+.03*Math.abs(x);
  for(let level=0;level<9;level++){
   const wet=level<3, width=level<2?1.64:level===8?1.50:1.14;
   put('block',[x,-1.69+level*.423,z],[width,.41,1.58],wet?0x405862:courses[(i*3+level)%4]);
  }
  for(const dx of [-.40,.40]){
   put('shaft',[x+dx,.65,z+.78],[.28,2.1,.28],0x758087);
   put('shaft',[x+dx,1.72,z+.78],[.41,.16,.41],salt);
  }
  // Bolted bronze tide gauges carry the old harbor's sounding marks.
  put('block',[x,.32,z+.795],[1.08,.044,.024],0x859692);
  put('block',[x,1.03,z+.82],[.42,.88,.064],0x425955,metal);
  for(const height of [.70,1.36])for(const offset of [-.15,.15])
   put('stone',[x+offset,height,z+.865],[.076,.076,.039],0x8d805e,metal);
  for(let mark=0;mark<4;mark++)
   put('block',[x-.055,.83+.126*mark,z+.855],[mark%2?.13:.21,.019,.018],0x928975,metal);
  if(i)arcade(piers[i-1],x,archZ+.03*Math.abs((piers[i-1]+x)*.5),spring);
 }
 const stones=new T.BufferGeometry();
 for(const [name,array,size] of [['position',positions,3],['color',colors,3],['uv',coords,2]])stones.setAttribute(name,new T.Float32BufferAttribute(array,size));
 stones.computeVertexNormals();
 const arcadeMesh=new T.Mesh(stones,new T.MeshStandardMaterial({vertexColors:true,roughness:.82}));
 arcadeMesh.name='Tidal gallery voussoirs';stage.add(arcadeMesh);

 // The casting has a hollow waist, a thick sound bow and a jagged
 // break where the open lip has sprung apart along the original casting seam.
 const cx=-5.825,cz=north(cx)+.16,lip=.83;
 const rings=[
  [0,1.36], [.045,1.44], [.11,1.47], [.16,1.45], [.22,1.37],
  [.26,1.32], [.285,1.32], [.305,1.34], [.34,1.31], [.37,1.26],
  [.58,1.09], [.85,.92], [1.12,.80], [1.39,.74], [1.56,.725],
  [1.59,.77], [1.64,.77], [1.665,.72], [1.71,.72], [1.74,.76],
  [1.78,.76], [1.81,.71], [1.99,.66], [2.12,.59], [2.19,.47], [2.23,.20], [2.24,.07]
 ];
 const bellPts=[],bc=[],indices=[],steps=80,layer=rings.length*(steps+1);
 const seam=[[0,.13],[.22,.16],[.37,.11],[.58,.22],[.85,.13],[1.12,.20],[1.39,.09],[1.56,.14],[2.25,.14]];
 function fracture(h){
  const i=seam.findIndex(p=>p[0]>=h);
  if(i<=0)return seam[0][1];
  const [a,v]=seam[i-1],[b,w]=seam[i];return v+(w-v)*(h-a)/(b-a);
 }
 for(let skin=0;skin<2;skin++)for(let j=0;j<rings.length;j++){
  const [h,r]=rings[j],gap=.088*Math.pow(Math.max(0,1-h/1.57),.65),base=fracture(h);
  for(let i=0;i<=steps;i++){
   const t=base+gap+(turn-2*gap)*i/steps;
   const radius=skin?Math.max(.038,r-.10-.02*(h<.25)):r;
   bellPts.push(radius*Math.sin(t),h,radius*Math.cos(t));
   const patina=.5+.3*Math.sin(7*t+2*h)+.16*Math.sin(13*t-h)+.12*Math.cos(23*t+4*h);
   const ridge=[1,2,7,15,16,19,20].includes(j);
   const c=new T.Color(skin?0x39413e:ridge?0xbba27c:0x9b805d);
   if(!skin)c.lerp(new T.Color(0x466c68),Math.max(0,patina-.35)*(ridge?.32:.87));
   c.multiplyScalar(.90+.10*Math.cos(4*t+h));bc.push(c.r,c.g,c.b);
   if(j<rings.length-1 && i<steps){
    const a=skin*layer+j*(steps+1)+i,b=a+1,d=a+steps+1,e=d+1;
    indices.push(...(skin?[a,d,b,b,d,e]:[a,b,d,b,e,d]));
   }
  }
 }
 const wall=(a,b)=>indices.push(a,a+layer,b,b,a+layer,b+layer);
 for(let i=0;i<steps;i++){
  wall(i,i+1);
  const top=(rings.length-1)*(steps+1)+i;wall(top+1,top);
 }
 for(let j=0;j<rings.length-1;j++){
  const a=j*(steps+1),b=a+steps+1;wall(b,a);wall(a+steps,b+steps);
 }
 const casting=new T.BufferGeometry();
 casting.setAttribute('position',new T.Float32BufferAttribute(bellPts,3));
 casting.setAttribute('color',new T.Float32BufferAttribute(bc,3));
 casting.setIndex(indices);casting.computeVertexNormals();
 const bell=new T.Mesh(casting,new T.MeshStandardMaterial({metalness:.64,roughness:.46,vertexColors:true}));
 bell.material.userData.castBronze=true;
 bell.name='Fractured harbor bell';bell.position.set(cx,lip,cz);stage.add(bell);
 put('shaft',[cx,.71+lip,cz],[.115,1.70,.115],iron,metal);
 put('stone',[cx,lip-.085,cz],[.38,.49,.38],0x75634e,metal);
 // Foundry stamps between the two shoulder fillets.
 for(let i=1;i<=16;i++){
  const a=turn*i/17,x=cx+.77*Math.sin(a),z=cz+.77*Math.cos(a);
  put('stone',[x,lip+1.69,z],[.072,.095,.044],bronze,metal,a);
 }
 for(const side of [-1,1]){
  const x=cx+side*2.50;
  put('block',[x,.16,cz],[.91,.35,1.03],0x717e82);
  put('block',[x,2.22,cz],[.37,4.14,.42],0x53504a);
  timber([x,.32,cz-.7],[x,3.80,cz],.22,.26,0x4f4d47);
  timber([x,2.61,cz],[cx+side*1.31,4.15,cz],.22,.29,0x60594d);
  for(const y of [.57,2.71,4.02])put('block',[x,y,cz],[.41,.12,.46],iron,metal);
  chain(cx+side*.36,cz,3.99,5,.134);
  link([cx+side*.43,lip+2.10,cz],[cx+side*.36,3.24,cz],.165,bronze);
 }
 put('block',[cx,4.18,cz],[5.60,.39,.45],0x62584b);
 for(const dx of [-2.49,-.40,.40,2.49])put('block',[cx+dx,4.18,cz],[.21,.43,.49],iron,metal);
 for(const dx of [-2.51,2.51])lantern(cx+dx,cz+.55,1.03,false);

 // Quays descend beside the court, with iron mooring rings and tide marks
 // cut into pale stone. At the near edge only low curbs cross the sightline.
 for(const bank of [-1,1]){
  const edge=bank<0?left:right;
  for(let step=0;step<4;step++)for(let j=0;j<7;j++){
   const z=-5.35+j*1.85, x=edge+bank*(.43+.70*step);
   put('block',[x,-.21-step*.30,z],[.74,.47,1.81],courses[(step+j)%4]);
  }
  for(const z of [-3.65,1.12,5.43]){
   const x=edge-bank*.23;
   put('shaft',[x,.21,z],[.49,.45,.49],iron,metal);
   put('shaft',[x,.43,z],[.65,.14,.65],0x83745e,metal);
  }
 }
 for(let i=0;i<29;i++){
  const x=-14+i;
  put('block',[x,.026,south(x)-.10],[.965,.135,.29],courses[i%4],masonry);
 }
 // Broken bronze sounding lines sweep outward from the bell. The low relief
 // leaves the brighter combat telegraphs visible.
 for(const radius of [3.15,3.37,5.73,5.93]){
  for(let i=0;i<54;i++){
   if((i%13)<2)continue;
   const at=a=>[cx+Math.sin(a)*radius,.011,cz+Math.cos(a)*radius];
   const a=-1.05+2.1*i/54,b=a+2.1/54;
   link(at(a),at(b),.032,0x746e60,metal);
  }
 }
}
