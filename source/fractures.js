// Ground damage has two registered layers. The incisions stay in the stone
// while light travels through them. All dimensions below are in floor units.
const fractures=(()=>{
 const plates=new Map();
 function band(inner,r){
  const path=new Path2D();
  path.arc(0,0,r,0,TA);
  if(inner){path.moveTo(inner,0);path.arc(0,0,inner,0,TA,true)}
  return path
 }
 function paint(kind,r,inner=0,variant=0){
  // A separate random stream keeps the paintings independent of combat rolls.
  let seed=71873+r+variant*173;
  const random=()=>(seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296;
  const range=(a,b)=>a+(b-a)*random();
  const extent=Math.ceil(r*1.28),scale=extent/r;
  function layer(){
   const c=texture(2*extent,2*extent).getContext('2d');
   c.translate(extent,extent);c.scale(scale,scale);
   c.clip(band(inner,r));c.lineJoin='round';
   return c
  }
  const rock=layer(),light=layer(),curse=kind==='curse',claw=kind==='claw';
  const point=(a,d)=>[Math.cos(a)*d,Math.sin(a)*d];
  function stroke(c,path,width,color){
   c.lineWidth=width;c.strokeStyle=color;c.stroke(path)
  }
  function chip(x,y,w,t){
   rock.save();rock.translate(x,y);rock.rotate(t);
   const shard=new Path2D();
   shard.moveTo(-w,0);shard.lineTo(-w*.44,-w*.49);shard.lineTo(w,-w*.1);
   shard.lineTo(w*.52,w*.46);shard.lineTo(-w*.53,w*.22);shard.closePath();
   rock.fillStyle='#02050bdd';rock.fill(shard);
   rock.translate(0,-w*.31);
   rock.fillStyle=random()<.4?'#364255da':'#172032d9';rock.fill(shard);
   rock.beginPath();rock.moveTo(-w,0);rock.lineTo(-w*.44,-w*.49);rock.lineTo(w,-w*.1);
   rock.strokeStyle='#b5c7da96';rock.lineWidth=.65;rock.stroke();rock.restore()
  }
  // Subdivide each fracture at uneven intervals, with small splinters
  // on the edges. The shadow and the upturned lip share the exact path.
  function split(path,x,y,X,Y,rough){
   const dx=X-x,dy=Y-y;
   if(dx*dx+dy*dy<23){
    path.lineTo(X,Y);
    if(random()<.14)chip(X+range(-4,4),Y+range(-4,4),range(.45,2.6),range(0,TA));
    return
   }
   const u=range(.35,.65),j=range(-rough,rough),mx=x+dx*u-dy*j,my=y+dy*u+dx*j;
   split(path,x,y,mx,my,rough);split(path,mx,my,X,Y,rough)
  }
  function cut(points,w,rough=.21){
   const path=new Path2D();
   path.moveTo(...points[0]);
   for(let i=1;i<points.length;i++)split(path,...points[i-1],...points[i],rough);
   stroke(rock,path,6*w,'#01051022');stroke(rock,path,3.1*w,'#01051353');
   rock.save();rock.translate(0,w*.72);stroke(rock,path,w*1.4,'#a5bcd082');rock.restore();
   stroke(rock,path,w*1.7,'#02050bf5');stroke(rock,path,w*.59,'#283347c9');
   stroke(light,path,w*6,curse?'#947fd421':'#dc4b2319');
   stroke(light,path,w*2.8,curse?'#92619264':'#e24b354f');
   stroke(light,path,w*.94,curse?'#d5aed5dc':'#fa6b4bcc');
   stroke(light,path,w*.36,curse?'#e8f6ffed':'#ffe0b6df')
  }
  // Uneven deposits of ash leave the underlying masonry and ice visible.
  for(let i=0;i<r*1.6;i++){
   const [x,y]=point(random()*TA,range(inner,r)),d=range(6,Math.min(54,r*.34));
   const grad=rock.createRadialGradient(x,y,0,x,y,d);
   grad.addColorStop(0,random()<.75?'#0407127b':'#612c3e6a');grad.addColorStop(1,'#080c1700');
   rock.fillStyle=grad;rock.fillRect(x-d,y-d,d*2,d*2)
  }
  if(claw){
   for(let j=-1;j<=1;j++){
    const track=[];
    for(let i=0;i<=8;i++){
     const u=i/8;
     track.push([(u*1.66-.83)*r-j*6,(j*(.18+u*.19)+.26*Math.sin(Math.PI*u)-.14)*r])
    }
    for(let i=1;i<track.length;i++){
     cut([track[i-1],track[i]],.44+Math.sin(Math.PI*(i-.5)/8)*3.6,.085);
     if(i%2===0){
      const [x,y]=track[i];cut([[x,y],[x-12,y+range(-19,19)]],.84)
     }
    }
   }
  }else{
   const count=curse?6+variant:inner?29:13;
   for(let i=0;i<count;i++){
    const a=(i+range(-.38,.38))*TA/count,w=range(1.1,3.4);
    const twist=curse?range(.24,1.5)*(variant===1?-1:1):range(-.21,.21);
    const start=inner?inner-range(1,11):range(0,r*.19);
    const end=r*range(.84,1.1),points=[];
    for(let n=0;n<=7;n++){
     const u=n/7,d=start+(end-start)*u,theta=a+twist*u+range(-.043,.043);
     const [x,y]=point(theta,d);points.push([x,y]);
     if(n>0&&n<7&&random()<.58){
      const dir=theta+(random()<.5?-1:1)*range(.48,1.45),span=range(13,Math.min(89,r*.48));
      cut([[x,y],[x+span*Math.cos(dir),y+span*Math.sin(dir)]],w*range(.31,.69));
      if(random()<.5)chip(x,y,range(2,5),dir)
     }
    }
    cut(points,w,curse?.14:.24)
   }
  }
  // Crumbled stone just inside the rim. The true limit is drawn separately.
  for(let i=0;i<r*.65;i++){
   const a=random()*TA,d=r-range(1,Math.min(16,r*.1)),s=range(5,22)/r;
   cut([point(a,d),point(a+s,d+range(-4,6))],range(.42,1.8),.17);
   if(i%2)chip(...point(a,r-range(3,13)),range(.8,3.8),a+1.57)
  }
  // The fractured edge catches raking light in uneven patches.
  const fringe=rock.createRadialGradient(0,0,r*.76,0,0,r);
  fringe.addColorStop(0,'#00051100');fringe.addColorStop(.75,'#09081740');
  fringe.addColorStop(1,'#460f1f92');rock.fillStyle=fringe;rock.fillRect(-r,-r,2*r,2*r);
  for(let i=0;i<r*.93;i++){
   const a=random()*TA,d=r-range(1.2,3),w=range(1.4,7.8);
   const path=new Path2D();
   path.moveTo(...point(a,d));path.lineTo(...point(a+w/r,d-range(-1,5)));
   stroke(rock,path,range(.8,2.3),random()<.29?'#ffb7a6d5':'#bf513ec5')
  }
  plates.set(variant?kind+variant:kind,{rock:rock.canvas,light:light.canvas})
 }
 // A thin column of vapour rises where the curse will touch down.
 const vapour=texture(176,240);
 async function prepare(){
  paint('claw',86);paint('slam',bell.core);paint('outer',bell.edge,bell.core);
  for(let i=0;i<3;i++)paint('curse',128,0,i);
  const c=vapour.getContext('2d'),g=c.createLinearGradient(0,6,0,238);
  g.addColorStop(0,'#46569500');g.addColorStop(.47,'#7b9cec1b');
  g.addColorStop(.89,'#b1d4ff79');g.addColorStop(1,'#aaaaff00');
  c.strokeStyle=g;
  for(let j=0;j<86;j++){
   const side=Math.cos(j*21.9),k=Math.sin(j*5.37);
   c.globalAlpha=j%6?.13:.38;c.lineWidth=j%6?4.2:.97;
   c.beginPath();c.moveTo(88+16*side,233);
   c.bezierCurveTo(122+41*k,191,28+28*side,125,88+side*26,98);
   c.quadraticCurveTo(149+24*k,60,94+48*side,1);c.stroke()
  }
  // Freeze the detailed drawings at load time so the first attack can
  // composite the finished textures directly. Canvas is the fallback.
  if(window.createImageBitmap)await Promise.all([...plates.values()].flatMap(plate=>
   ['rock','light'].map(async key=>{
    try{plate[key]=await createImageBitmap(plate[key])}catch{}
   })
  ))
  // Compile the large annular clip and upload its two layers before play.
  // Flush a single pixel through a separate canvas to keep the field accelerated.
  const previous=view.s;
  ctx.save();
  try{
   const scale=view.s=Math.min(1,canvas.width/900,canvas.height/720)||1;
   ctx.setTransform(scale,0,0,scale,0,0);
   warning({x:450,y:360,type:'toll',r:bell.edge,inner:bell.core},.18);
   const sample=texture(1,1).getContext('2d',{willReadFrequently:true});
   sample.drawImage(canvas,Math.floor(760*scale),Math.floor(360*scale),1,1,0,0,1,1);
   sample.getImageData(0,0,1,1)
  }finally{
   ctx.restore();view.s=previous;draw()
  }
 }
 function place(h){
  const {x,y,inner=0}=h;
  ctx.translate(x,y);ctx.scale(1,.79);
  ctx.rotate(h.bearing??Math.sin(x*.075+y*.017)*Math.PI);
  if(h.type==='curse'){
   const variant=Math.floor(Math.abs(Math.sin(x*1.29+y*.1))*677)%3;
   return plates.get(variant?'curse'+variant:'curse')
  }
  return plates.get(inner?'outer':h.type==='toll'?'slam':h.type)
 }
 function stamp(image,r,alpha){
  ctx.save();ctx.globalAlpha*=alpha;ctx.drawImage(image,-r,-r,2*r,2*r);ctx.restore()
 }
 function warning(h,q){
  ctx.save();
  const {r,inner=0}=h,plate=place(h),front=inner?r-(r-inner)*q:r*q;
  const field=band(inner,r),spent=inner?band(front,r):band(0,front);
  const hot=clamp((q-.72)/.28,0,1);
  const px=Math.max(1,1.1/view.s);
  ctx.fillStyle='#420f242f';ctx.fill(field);
  stamp(plate.rock,r,.83);stamp(plate.light,r,.18+.08*q);
  ctx.save();ctx.clip(spent);
  const heat=ctx.createRadialGradient(0,0,0,0,0,r);
  heat.addColorStop(0,h.type==='curse'?'#43437f2d':'#ad293326');
  heat.addColorStop(.8,h.type==='curse'?'#96344a36':'#ad28302e');heat.addColorStop(1,'#df40234f');
  ctx.fillStyle=heat;ctx.fill(field);
  stamp(plate.light,r,.7+.3*hot);
  ctx.restore();
  // The advancing pale edge and true boundary remain visible without
  // motion embellishments and over both dark paving and mirror-bright ice.
  if(front>1){
   oval(0,0,front,front,'#d042303c',false,8+hot*5);
   oval(0,0,front,front,'#2c060d95',false,3.2*px);
   oval(0,0,front,front,'#ffe3cef5',false,(1.6+hot*.39)*px)
  }
  oval(0,0,r,r,'#130811b8',false,3.7*px);
  oval(0,0,r,r,hot>.65?'#ff9578':'#ec6856',false,(1.85+hot*.53)*px);
  if(inner){
   const moon=ctx.createRadialGradient(0,0,inner*.48,0,0,inner);
   moon.addColorStop(0,'#8fc5ff00');moon.addColorStop(.81,'#91c3f72e');moon.addColorStop(1,'#b0daff84');
   oval(0,0,inner,inner,moon,true);
   oval(0,0,inner,inner,'#061323',false,5*px);
   oval(0,0,inner,inner,'#c3e6ff',false,2.5*px);
   oval(0,0,inner-4,inner-4,'#77bbeb80',false,4)
  }
  ctx.restore();
  const {x,y}=h;
  if(h.type==='curse'){
   const seed=x*.073-y*.033,wind=prefs.motion?q:0;
   ctx.save();ctx.translate(x,y);
   ctx.globalCompositeOperation='screen';
   ctx.globalAlpha=.49+.48*q;
   const rise=r*(.64+.27*wind+.08*Math.sin(seed));
   ctx.rotate(.14*Math.sin(seed+wind*4));
   ctx.scale(Math.cos(seed)>0?1:-1,1);
   ctx.drawImage(vapour,-r*.41,-rise*.93,r*.82,rise);
   glow(0,0,r*.48,'#83a6ec',.5+hot*.35,.7,'screen');
   glow(0,-3,14+hot*9,'#c3defa',.81);
   ctx.restore()
  }
  if(!prefs.motion)return;
  // Flecks lift out of the moving seam, independent of the simulation RNG.
  for(let i=0;i<r*.14;i++){
   const u=(q*2.13+i*.379)%1,a=i*2.39996+.52;
   const d=front+(inner?1:-1)*u*24;
   if(d<inner+4||d>r-3)continue;
   const X=x+d*Math.cos(a),Y=y+d*Math.sin(a)*.79-u*10;
   glow(X,Y,6+(i%5),'#ff7548',.63*(1-u));
   oval(X,Y,.64+1.1*(1-u),.81,'#ffdeb3bd',true)
  }
 }
 function aftermath(e){
  const h=e.strike,{r,inner=0}=h,time=e.max-e.life;
  const first=h.type==='toll'&&!inner,flash=clamp(1-time/(first?.19:.37),0,1);
  ctx.save();
  const plate=place(h);
  stamp(plate.rock,r,first?.68*clamp(1-time/.81,0,1):Math.min(1,e.life*1.26));
  if(flash>0){
   stamp(plate.light,r,flash);
   if(prefs.motion){
    const step=1-flash**3,front=inner?r-(r-inner)*step:r*step;
    ctx.clip(band(inner,r));ctx.globalAlpha*=flash;
    oval(0,0,front,front,'#edbd8d55',false,13);
    oval(0,0,front,front,'#fff1d9d0',false,1.8)
   }
  }
  ctx.restore();
  if(!prefs.motion||time>.61||h.type==='claw'||h.type==='curse')return;
  // Slivers of stone leave their contact shadows, tumble and fall back.
  for(let i=0;i<r*.17;i++){
   const a=e.seed+i*2.4,f=.5+.5*Math.sin(i*17.37+e.seed),t=time/(.34+.27*f);
   if(t>=1)continue;
   const d=inner+(r-inner)*(.08+.79*f)+t*(24+29*f),w=1.5+3.5*f;
   const x=h.x+d*Math.cos(a),y=h.y+d*Math.sin(a)*.79,lift=(23+54*f)*4*t*(1-t);
   ctx.save();ctx.globalAlpha*=Math.min(1,(1-t)*4);
   oval(x,y,w*1.5,w*.56,'#060b15a0',true);
   ctx.translate(x,y-lift);ctx.rotate(a+t*6.8);
   poly([[-w,w*.2],[0,-w*.82],[w,-w*.29],[w*.52,w*.73]],'#111a22');
   poly([[-w,w*.2],[0,-w*.82],[w,-w*.29]],'#8494a3');
   seg(-w,w*.2,0,-w*.82,'#cfd4d9',.8);ctx.restore()
  }
 }
 return {prepare,warning,aftermath}
})();
