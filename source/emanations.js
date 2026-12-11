// Cosmetic layers use a private stream. Building these textures must never
// consume a roll from the encounter, loot or spell simulation.
const emanations=(()=>{
 let vapour,rift,coal,hoarfrost;
 function prepare(){
  let n=22893;
  const roll=()=>(n=Math.imul(1664525,n)+1013904223>>>0)/4294967296;
  // Interpolate several octaves of density once, then move the wisps in world space.
  const w=384,h=144;
  vapour=texture(w,h);
  const m=vapour.getContext('2d'),density=new Float32Array(w*h);
  for(let grid=64;grid>=2;grid/=2){
   const nx=Math.ceil(w/grid)+1,ny=Math.ceil(h/grid)+1;
   const values=Float32Array.from({length:nx*ny},()=>roll()-.5);
   const ease=t=>t*t*(3-2*t),weight=(grid/64)**.36;
   for(let y=0;y<h;y++){
    const v=ease(y%grid/grid),row=Math.floor(y/grid)*nx;
    for(let x=0;x<w;x++){
     const i=row+Math.floor(x/grid),u=ease(x%grid/grid);
     const a=values[i]*(1-u)+values[i+1]*u,b=values[i+nx]*(1-u)+values[i+nx+1]*u;
     density[y*w+x]+=(a*(1-v)+b*v)*weight
    }
   }
  }
  const cloud=m.createImageData(w,h);
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
   const i=y*w+x,j=4*i;
   const falloff=clamp(1-(x*2/w-1)**2-(y*2/h-1)**2,0,1);
   cloud.data[j]=162;cloud.data[j+1]=190;cloud.data[j+2]=220;
   cloud.data[j+3]=clamp(.48+density[i],0,1)*falloff**1.63*214
  }
  m.putImageData(cloud,0,0);
  // Paint splintered seams and little fingers of ice into a common relief.
  // The light dies at a different depth along each branch.
  function veins(){
   const a=texture(480,480),c=a.getContext('2d');c.translate(240,240);
   c.lineJoin='round';
   function branch(x,y,t,length,width,level){
    const path=new Path2D();path.moveTo(x,y);
    const count=Math.ceil(length/7);
    for(let j=0;j<count;j++){
     const angle=t+(roll()-.5)*1.37;
     x+=Math.cos(angle)*7;y+=Math.sin(angle)*7;
     path.lineTo(x,y);
     if(level&&roll()<.125)branch(x,y,t+(roll()>.5?1:-1)*(.22+roll()*.8),length*(.1+roll()*.19),width*.55,level-1);
     if(roll()<.66)c.fillRect(x+roll()*19-10,y+roll()*19-10,roll()*2.5,.5+roll())
    }
    c.lineWidth=width*4;c.strokeStyle='#ffffff1e';c.stroke(path);
    c.lineWidth=width;c.strokeStyle='#ffffffcc';c.stroke(path)
   }
   c.fillStyle='#ffffff8a';
   for(let i=0;i<21;i++){
    const t=i*2.4+roll()*.25,d=roll()*54;
    branch(d*Math.cos(t),d*Math.sin(t),t,84+roll()*137-d,.67+roll()*1.35,2)
   }
   return a
  }
  const plate=veins();
  function tone(color){
   const a=texture(480,480),c=a.getContext('2d');
   c.drawImage(plate,0,0);c.globalCompositeOperation='source-in';
   c.fillStyle=color;c.fillRect(0,0,480,480);return a
  }
  rift=colors.map(tone);coal=tone('#f5914c');hoarfrost=tone('#c4e2fa')
 }
 function mist(x,y,w,h,a,t=0){
  ctx.save();ctx.translate(x,y);ctx.rotate(t);
  ctx.globalAlpha*=a;ctx.drawImage(vapour,-w*.5,-h*.5,w,h);ctx.restore()
 }
 const banks=[
  [[610,186,690,162,-.42],[1372,807,725,186,-.5],[246,531,621,95,-.38]],
  [[341,370,698,104,-.38],[1076,622,710,95,-.29],[1330,273,439,102,-.42]],
  [[1136,142,680,162,.34],[452,197,632,86,.48],[261,618,547,108,.39]],
  [[1097,150,681,155,.08],[532,386,558,80,-.29],[1366,795,649,95,-.44]]
 ];
 function fog(k){
  const t=prefs.motion?age:0;
  for(const [x,y,w,h,a] of banks[k]){
   const u=Math.sin(t*.13+x);
   mist(x+u*63,y-18*u,w,h,.39,a);
   mist(x+46*Math.cos(t*.23+y),y+23,w*.82,h*.6,.28,a-.07)
  }
  if(k===1){
   // A thin pulse in the ice above the submerged dragon.
   glow(1305,441,105,'#94c9ed',.09+.064*Math.sin(t*1.31),.47,'screen')
  }
 }
 function focus(f){
  const r=f.r+14;
  glow(f.x,f.y,r*1.94,'#e9e4c9',.34,.46,'screen');
  for(const side of [-1,1]){
   const x=f.x+r*side;
   seg(x-7*side,f.y+6,x+6*side,f.y-3,'#030714e0',3.2);
   seg(x-7*side,f.y+6,x+6*side,f.y-3,'#ded9c8',1.35)
  }
 }
 function mark(f,c){
  const r=f.r+13,t=prefs.motion?age:0;
  ctx.save();ctx.globalAlpha*=clamp(f.mark*3,0,1);
  glow(f.x,f.y,r*1.75,c,.49,.43,'screen');
  for(let j=0;j<7;j++){
   const u=(j*.618+t*.82)%1;
   const x=f.x+Math.cos(j*2.4+u*.55)*r*.95,y=f.y+6-44*u;
   ctx.globalAlpha=clamp(f.mark*3,0,1)*Math.sin(u*Math.PI);
   glow(x,y,10,c,.79,.91,'screen');
   seg(x,y,x+1,y-3-j%3,c,1.55)
  }
  ctx.restore()
 }
 function stain(x,y,r,c,seed,opacity=1){
  const i=colors.indexOf(c),image=i>=0?rift[i]:c===gold||c==='#ffc578'?coal:hoarfrost;
  ctx.save();ctx.translate(x,y);ctx.scale(1,.79);ctx.rotate(seed);
  ctx.globalAlpha*=opacity;ctx.globalCompositeOperation='screen';
  ctx.drawImage(image,-r,-r,r*2,r*2);ctx.restore()
 }
 function surge(x,y,r,c,q,seed){
  const d=r*(1-(1-q)**4);
  stain(x,y,d*1.15,c,seed,.86);
  for(let i=0;i<6;i++){
   const a=i*2.4+seed,v=d*(.51+.28*Math.cos(i*11+seed));
   const xx=x+Math.cos(a)*v,yy=y+.72*Math.sin(a)*v-q*32;
   mist(xx,yy,r*1.03,r*.6,.71,.5*Math.sin(a));
   glow(xx,yy,r*.55,c,.24,.56,'screen')
  }
 }
 return {prepare,mist,fog,focus,mark,stain,surge}
})();
