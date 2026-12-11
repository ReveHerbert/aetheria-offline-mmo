// Vaelora fixes a path on the ground at the start of her inhalation.
// The warning, the single instant of damage and the frost all use that path.
const dragonBreath=(()=>{
 const start=-25,radius=90,charge=1.14,recovery=.48,thaw=1.62;
 const reach=Math.ceil(Math.hypot(W,H)),span=reach-start;
 const bed=texture(span,radius*2),veins=texture(span,radius*2),jet=texture(508,508);
 const drift=texture(508,508),mist=texture(span,radius*2);
 let reflected;
 function begin(f,t){
  f.cast=charge;
  const ux=Math.cos(t),uy=Math.sin(t);
  hazards.push({type:'breath',enemy:true,caster:f.id,x:f.x,y:f.y,t,ux,uy,
   dir:Math.abs(ux)<.01?f.face:Math.sign(ux),r:radius,length:reach,
   life:charge,max:charge,n:35});
  sfx('inhale')
 }
 function contains(h,a){
  const dx=a.x-h.x,dy=a.y-h.y;
  // The far end is beyond every corner. Points on the edges are safe.
  return dx*h.ux+dy*h.uy>start+1e-8&&Math.abs(dy*h.ux-dx*h.uy)<h.r-1e-8
 }
 function release(h){
  // A star can end the encounter earlier in the very same spell update.
  if(!foes.some(f=>f.id===h.caster&&!f.dead))return;
  if(contains(h,p))wound(h.n);
  effects.push({...h,type:'hoarfrost',enemy:false,life:thaw,max:thaw});
  shake(6);sfx('exhale')
 }
 function prepare(){
  // The same painted fire has a different spectrum under the Ashen Crown.
  const fire=jet.getContext('2d');
  fire.filter='hue-rotate(190deg) saturate(.7) brightness(1.09)';
  fire.drawImage(sprites.flame,0,0);
  // Draw reflected light on the raised scales, strongest under the jaw.
  const {a}=sprites.dragons[4],w=a.width,h=a.height;
  reflected=texture(w,h);
  const bounce=reflected.getContext('2d');
  bounce.filter='grayscale(1) brightness(1.7)';bounce.drawImage(a,0,0);bounce.filter='none';
  bounce.globalCompositeOperation='multiply';bounce.fillStyle='#73b8ff';bounce.fillRect(0,0,w,h);
  bounce.globalCompositeOperation='destination-in';bounce.drawImage(a,0,0);
  const falloff=bounce.createRadialGradient(w*.81,h*.44,0,w*.81,h*.44,w*.58);
  falloff.addColorStop(0,'#ffff');falloff.addColorStop(.42,'#ffffffae');falloff.addColorStop(1,'#fff0');
  bounce.fillStyle=falloff;bounce.fillRect(0,0,w,h);
  const blown=drift.getContext('2d');blown.drawImage(jet,0,0);
  const feather=blown.createLinearGradient(0,0,155,0);
  feather.addColorStop(0,'#0000');feather.addColorStop(1,'#000');
  blown.globalCompositeOperation='destination-in';blown.fillStyle=feather;blown.fillRect(0,0,508,508);
  const rock=bed.getContext('2d'),ice=veins.getContext('2d');
  let seed=92317;
  const rnd=()=>(seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296;
  function stroke(c,path,color,w){
   c.strokeStyle=color;c.lineWidth=w;c.stroke(path)
  }
  for(const c of [rock,ice]){
   c.translate(-start,radius);
   c.lineJoin='round';c.lineCap='round'
  }
  const shade=rock.createLinearGradient(0,-radius,0,radius);
  for(const [u,c] of [[0,'#75314290'],[.1,'#1c0c2072'],[.41,'#0812224b'],[.5,'#45679364'],
   [.59,'#08122253'],[.9,'#190f2574'],[1,'#72213788']])shade.addColorStop(u,c);
  rock.fillStyle=shade;rock.fillRect(start,-radius,span,radius*2);
  // Long ice striations, fragmented slate and frost ferns follow the wind.
  for(let i=0;i<460;i++){
   const x=start+rnd()*span,y=(rnd()-.5)*radius*2,l=9+142*rnd()**2;
   const path=new Path2D();path.moveTo(x,y);
   path.bezierCurveTo(x+l*.38,y-6+rnd()*12,x+l*.61,y+8-rnd()*16,x+l,y+rnd()*10-5);
   stroke(rock,path,'#030b194a',.6+rnd()*3);
   stroke(ice,path,i%4?'#7ca8d437':'#deeefe97',.34+rnd()*.83)
  }
  for(let i=0;i<135;i++){
   const side=i%2?1:-1,x=start+rnd()*span,y=side*(.15+rnd()*.85)*radius;
   const w=4+rnd()*39,dir=y>0?-1:1,path=new Path2D();
   path.moveTo(x,y);
   for(let j=1;j<8;j++){
    const u=j/7,X=x+w*u,Y=y+dir*(u*w*.79+rnd()*5);
    path.lineTo(X,Y);
    if(j<6){
     const scale=w*(1-u)*rnd()*.55;
     path.lineTo(X+scale,Y-dir*scale*.04);path.moveTo(X,Y);
     path.lineTo(X+scale*.21,Y+dir*scale*.75);path.moveTo(X,Y)
    }
   }
   stroke(rock,path,'#000814b5',1.9);
   stroke(rock,path,'#8ba3bb83',.62);
   stroke(ice,path,'#659bd849',3.4);
   stroke(ice,path,'#d1e8ffca',.6+rnd()*.67)
  }
  for(let i=0;i<2300;i++){
   const x=start+rnd()*span,y=(rnd()-.5)*2*radius;
   ice.fillStyle=i%4?'#b4d9f885':'#e0f5ffa2';
   ice.fillRect(x,y,.37+rnd()**3*5,.4+rnd()*1.04)
  }
  for(const side of [-1,1]){
   for(let j=0;j<355;j++){
    const x=start+rnd()*span,y=side*(radius-1-rnd()*2);
    const flake=new Path2D();flake.moveTo(x,y);
    flake.lineTo(x+2+rnd()*17,y-side*(2+rnd()**3*14));
    flake.lineTo(x+7+rnd()*23,y-side*(1+rnd()*3));
    stroke(rock,flake,'#140812b9',2.1);stroke(rock,flake,'#e8998999',.8);
   }
  }
  const haze=mist.getContext('2d');
  const wash=haze.createLinearGradient(0,0,0,2*radius);
  wash.addColorStop(0,'#4378bd00');wash.addColorStop(.28,'#5995d790');
  wash.addColorStop(.5,'#c4eaffba');wash.addColorStop(.78,'#5d8cd8a7');wash.addColorStop(1,'#457ec300');
  haze.fillStyle=wash;haze.fillRect(0,0,span,radius*2);
  const onset=haze.createLinearGradient(0,0,154,0);
  onset.addColorStop(0,'#0000');onset.addColorStop(1,'#000');
  haze.globalCompositeOperation='destination-in';haze.fillStyle=onset;haze.fillRect(0,0,span,radius*2)
 }
 function place(h){
  ctx.translate(h.x,h.y);ctx.rotate(h.t)
 }
 function warning(h,q){
  place(h);
  const {r}=h,width=q*r,px=Math.max(1,1.12/view.s);
  ctx.drawImage(bed,start,-r);
  ctx.save();ctx.beginPath();ctx.rect(start,-width,span,width*2);ctx.clip();
  ctx.fillStyle='#72274138';ctx.fillRect(start,-r,span,r*2);
  ctx.globalAlpha*=.44+q*.45;ctx.drawImage(veins,start,-r);
  ctx.restore();
  // Both banks are exact world-space offsets perpendicular to the cast.
  // The pale lines move across the width, even when ambient motion is off.
  for(const side of [-1,1]){
   const y=side*width;
   seg(start,y,reach,y,'#9abadd40',8*px);
   seg(start,y,reach,y,'#09121f9d',3.1*px);
   seg(start,y,reach,y,'#e4f1fff0',1.48*px);
   seg(start,side*r,reach,side*r,'#160e17cb',3.5*px);
   seg(start,side*r,reach,side*r,q>.86?'#ff907d':'#f27264',1.88*px)
  }
  seg(start,-r,start,r,'#1a0813dc',4.1*px);
  seg(start,-r,start,r,'#f27264',2*px);
  if(!prefs.motion)return;
  // Thin flecks of rime draw back towards her with the intake of air.
  for(let i=0;i<72;i++){
   const u=(i*.618+q*.72)%1,x=42+i*19-141*u,y=(r-7)*Math.sin(i*5.7);
   if(x<start+3)continue;
   ctx.save();ctx.globalAlpha*=Math.sin(u*Math.PI)*(.48+.46*q);
   seg(x,y,x+2+q*9,y+.7,'#c9e6ff',i%3?.93:1.54);
   if(i%3===0)glow(x,y,16,'#92beff',.91,.58,'screen');
   ctx.restore()
  }
 }
 function pose(f){
  const h=hazards.find(a=>a.type==='breath'&&a.caster===f.id)||
   effects.find(a=>a.type==='hoarfrost'&&a.caster===f.id&&a.max-a.life<recovery);
  if(!h)return null;
  const drawing=h.type==='breath',time=h.max-h.life,progress=drawing?time/h.max:time/recovery;
  const draw=prefs.motion?(drawing?Math.sin(progress*1.57):Math.max(0,1-progress*5)):0;
  const lunge=prefs.motion&&!drawing?Math.sin(progress*Math.PI):0;
  const tilt=-.038*draw+.084*lunge,height=282+7*draw-12*lunge;
  // Match the jaw in the raised dragon painting, including scale and mirroring.
  const s=sprites.dragons[4],u=(893-s.x-s.w*.55)*height/s.h,v=(697-s.y-s.h)*height/s.h;
  const x=f.x+h.dir*(u*Math.cos(tilt)-v*Math.sin(tilt)),y=f.y+12+u*Math.sin(tilt)+v*Math.cos(tilt);
  return {h,x,y,baseX:f.x,baseY:f.y+12,dir:h.dir,tilt,height,drawing,progress}
 }
 function plume(state,alpha){
  const {h,x,y,dir,drawing,progress:q}=state;
  const power=drawing?.2+.8*q:clamp((1-q)*2,0,1);
  ctx.save();ctx.globalAlpha*=alpha;
  const s=sprites.dragons[4],w=state.height*s.w/s.h;
  ctx.save();ctx.translate(state.baseX,state.baseY);ctx.scale(dir,1);ctx.rotate(state.tilt);
  ctx.globalAlpha*=power*(drawing?.63:.93);
  ctx.globalCompositeOperation='screen';ctx.drawImage(reflected,-w*.55,-state.height,w,state.height);ctx.restore();
  glow(x-dir*21,y+5,112,'#8abeef',.41*power,.89,'screen');
  glow(x,y,28+46*power,'#69aeff',power);
  glow(x,y,10+14*power,'#e0faff',.85*power);
  if(drawing&&prefs.motion){
   for(let j=0;j<19;j++){
    const u=1-(j*.416+q*1.77)%1,a=j*2.41+1.3*u;
    const X=x+dir*(9+Math.cos(a)*55+40)*u,Y=y+Math.sin(a)*57*u;
    seg(X,Y,X+(X-x)*.09,Y+(Y-y)*.09,'#c4eaffae',1.14);
    glow(X,Y,7,'#8fc9ff',.73*(1-u))
   }
  }
  if(!drawing){
   // The aim stays planted while the rearing pose recoils above it.
   const d=211+Math.max(0,-h.uy)*128;
   const dx=h.x+h.ux*d-x,dy=h.y+h.uy*d-y,length=Math.hypot(dx,dy);
   const t=prefs.motion?q:0,scale=1+Math.sin(t*17)*.035;
   const projection=clamp(((p.x-x)*dx+(p.y-58-y)*dy)/(length*length),0,1);
   const proximity=Math.hypot(p.x-x-projection*dx,p.y-58-y-projection*dy);
   const clear=clamp((proximity-18)/66,0,1);
   ctx.translate(x,y);ctx.rotate(Math.atan2(dy,dx));ctx.globalCompositeOperation='screen';
   ctx.globalAlpha*=power*(.23+.66*clear);
   const width=Math.min(220,52+length*.56)*scale;
   ctx.drawImage(jet,-4,-width*.5,length*1.42,width);
   ctx.scale(1,-1);ctx.rotate(Math.sin(t*23)*.028);
   ctx.globalAlpha*=.69;ctx.drawImage(jet,0,-width*.31,length*1.15,width*.62)
  }
  ctx.restore()
 }
 function frost(e){
  const time=e.max-e.life,{r}=e,flash=clamp(1-time/.72,0,1);
  place(e);
  ctx.drawImage(veins,start,-r);
  if(!flash)return;
  ctx.globalCompositeOperation='screen';ctx.globalAlpha*=flash;
  const t=prefs.motion?time:0;
  // A white crest rolls out over the ice. The stain is harmless after impact.
  ctx.drawImage(mist,start,-r);
  for(let i=0;i<7;i++){
   const x=58+201*i+t*249,w=232+31*Math.sin(4*i+6*t);
   ctx.save();ctx.translate(x,12*Math.sin(i*11));ctx.scale(1,i%2?1:-1);
   ctx.globalAlpha*=.51;ctx.drawImage(drift,-58,-w*.5,435,w);ctx.restore()
  }
  for(let j=0;j<19;j++){
   const side=j%2?1:-1,seed=j*2.39;
   const x=155+j*63+23*Math.sin(seed),y=side*(52+13*Math.cos(seed*3));
   const size=(61+24*Math.sin(seed*5))*(1+t*.82);
   magic(0,x,y,size*1.4,size,.32+.23*Math.cos(seed*4),Math.PI/2+side*.68)
  }
  if(!prefs.motion)return;
  for(let i=0;i<93;i++){
   const x=13*i+time*(240+76*Math.cos(i*3.7)),y=Math.sin(i*15)*r*(.42+.69*time);
   seg(x,y,x-3-12*Math.cos(i)**2,y*.98,'#eafaffde',1.2);
   if(i%3===1)glow(x,y,13,'#a0ceff',.8,.61,'screen')
  }
 }
 return {prepare,begin,contains,release,warning,pose,plume,frost,start}
})();
