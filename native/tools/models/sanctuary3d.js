// Stonework outside the playable boundary leaves the approach and spell lanes clear.
function buildSanctuary(T,{put,link,lancet,standards,stone,metal,masonry,glint,left,right,north,south,town}){
 const charcoal=0x35434d,ashlar=0x72818a,pewter=0x938872,bronze=0x75634e;
 function block(x,y,z,w,h,d,color,angle=0){put('block',[x,y,z],[w,h,d],color,masonry,angle)}
 function ring(cx,cy,cz,radius,width,color,yaw=0,inclination=0,broken=false){
  const c=Math.cos(yaw),s=Math.sin(yaw);
  const point=theta=>{
   const x=radius*Math.cos(theta),vertical=radius*Math.sin(theta);
   const depth=vertical*Math.sin(inclination);
   return [cx+x*c+depth*s,cy+vertical*Math.cos(inclination),cz+depth*c-x*s]
  };
  for(let i=0;i<64;i++){
   if(broken&&i>=9&&i<=15)continue;
   const a=point(i*TAU/64),b=point((i+1)*TAU/64);
   link(a,b,width,color,metal);
   if(i%8===0)put('stone',a,[width*1.95,width*1.95,width*1.95],pewter,metal)
  }
 }
 function pier(x,z,height){
  for(const [y,w,h,d,c] of [[-.85,1.9,1.64,1.73,charcoal],[.08,1.73,.24,1.54,ashlar],
       [.41,1.38,.46,1.35,stone],[.72,1.5,.15,1.49,ashlar],
       [.81+height/2,.99,height,1.14,stone],[height+.91,1.31,.2,1.41,ashlar]]){
   block(x,y,z,w,h,d,c)
  }
  for(const side of [-1,1]){
   link([x+side*.30,.82,z+.57],[x+side*.30,height+.79,z+.57],.117,ashlar,masonry);
   link([x+side*.63,.36,z+1.25],[x+side*.46,height*.72,z+.38],.237,charcoal,masonry)
  }
 }
 // The bank is terraced into the harbor. Each bay has a sill, two lights
 // separated by a mullion, and a load-bearing arch springing from the piers.
 const bays=town?5:6,span=(right-left)/bays;
 for(let i=0;i<=bays;i++){
  const x=left+span*i,z=north(x)-1.12,h=town?2.16:1.55;
  pier(x,z,h);
  if(i===bays)break;
  const nx=x+span,nz=north(nx)-1.12,mid=(x+nx)/2,mz=(z+nz)/2;
  const w=Math.hypot(span,nz-z),dx=span/w,dz=(nz-z)/w,yaw=-Math.atan2(dz,dx);
  for(let course=0;course<4;course++){
   const offset=(course%2)*.49;
   for(let j=0;j<5;j++){
    const from=Math.max(0,j-offset),to=Math.min(4,j+1-offset);
    if(to<=from)continue;
    const t=(from+to)/8;
    block(x+span*t,-1.05+course*.42,z+(nz-z)*t,(to-from)*w/4-.028,.4,1.04,
          (i+j+course)%3?stone:ashlar,yaw)
   }
  }
  block(mid,.49,mz,w-.05,.17,1.26,ashlar,yaw);
  block(mid,h*.48+.48,mz,.23,h*.88,.42,ashlar,yaw);
  for(const side of [-1,1]){
   lancet(mid+dx*side*w*.242,mz+dz*side*w*.242,dx,dz,w*.47,h*.59+.45,stone)
  }
  lancet(mid,mz,dx,dz,w-.55,h+.68,ashlar);
  if(town&&i%2===0)standards(mid,mz-.39,h+1.49,3);
 }
 // A flight of broad steps descends into the tide on the western quay.
 const quay=left-.12,landing=(north(left)+south(left))*.5;
 for(let i=0;i<9;i++){
  block(quay-.36-i*.48,-.205-i*.173,landing,.63,.36,3.8, i%3?stone:ashlar);
  for(const side of [-1,1])block(quay-.43-i*.48,.02-i*.173,landing+side*2.08,.61,.73,.47,charcoal)
 }
 if(town){
  // The roof is visible above the open arcade, with a steep central gable.
  const z=north(0)-4.5;
  block(0,1.29,z,13,5.3,3.1,stone);
  for(const side of [-1,1]){
   const pitch=new T.Quaternion().setFromAxisAngle(new T.Vector3(1,0,0),side*.72);
   put('block',[0,4.91,z+side*1.11],[14.12,.26,3.21],0x293d48,masonry,pitch);
   for(let i=-6;i<=6;i+=2)link([i,5.92,z],[i,3.97,z+side*2.47],.115,bronze,metal)
  }
  link([-7.25,5.97,z],[7.25,5.97,z],.20,pewter,metal);
 }else{
  // Broken orrery on the western approach. The tilted rings share a real axle.
  const x=left-2.27,z=landing-3.1;
  for(const [y,w,h] of [[-.44,3.72,1.86],[.57,3.03,.22],[.91,2.18,.53],[1.24,2.52,.17]])
   put('shaft',[x,y,z],[w,h,w],stone,masonry);
  for(const side of [-1,1]){
   link([x+side*.97,1.31,z],[x+side*.61,3.33,z],.27,bronze,metal);
   link([x+side*.61,3.32,z],[x,3.6,z],.15,pewter,metal)
  }
  ring(x,3.62,z,2.14,.135,pewter,.12,-.2,true);
  ring(x,3.62,z,1.69,.097,bronze,.91,.38);
  ring(x,3.62,z,1.23,.084,pewter,1.96,-.54);
  put('stone',[x,3.62,z],[.64,.64,.64],0xa7c7da,glint);
 }
}
