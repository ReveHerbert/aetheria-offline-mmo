
const canvas=$('field'),ctx=canvas.getContext('2d',{alpha:true});
const view={w:0,h:0,ratio:1,s:1,ox:0,oy:0};
const sprites={},lights=new Map();
const TA=TAU;
let now=0;
function resize(){
 const w=innerWidth,h=innerHeight,r=Math.min(devicePixelRatio,2,Math.sqrt(3600000/(w*h)));
 Object.assign(view,{w,h,ratio:r});canvas.width=Math.round(w*r);canvas.height=Math.round(h*r);
 ctx.setTransform(r,0,0,r,0,0);ctx.imageSmoothingQuality='medium';
}
function texture(w,h){
 const a=document.createElement('canvas');a.width=w;a.height=h;return a
}
function atlas(key,rects){
 sprites[key]=rects.map(([x,y,w,h],frame)=>{
  // Keep the original resolution for the codex and scale only the combat textures.
  const guardian=(frame===3||frame===4)&&(key==='legion'||key==='beasts');
  const f=key==='dragons'&&frame===2?1:Math.min(1,(key==='dragons'||guardian?415:252)/Math.max(w,h));
  const sw=Math.round(w*f),sh=Math.round(h*f);
  const a=texture(sw,sh),c=a.getContext('2d',{willReadFrequently:true});c.imageSmoothingQuality='high';
  c.drawImage(images[key],x,y,w,h,0,0,sw,sh);
  // Cold ambient light falls on the upper planes, with a darker bounce from the wet ground.
  c.save();c.globalCompositeOperation='source-atop';
  const moon=c.createLinearGradient(0,0,sw*.32,sh);
  moon.addColorStop(0,'#8cb9ee30');moon.addColorStop(.56,'#2449731c');moon.addColorStop(1,'#07182e46');
  c.fillStyle=moon;c.fillRect(0,0,sw,sh);c.restore();
  const tint=(col,size)=>{
   const mask=texture(Math.ceil(sw*size),Math.ceil(sh*size)),m=mask.getContext('2d',{willReadFrequently:true});
   m.drawImage(a,0,0,mask.width,mask.height);m.globalCompositeOperation='source-in';m.fillStyle=col;m.fillRect(0,0,mask.width,mask.height);return mask
  };
  const mask=tint('#070808',.35),shine=tint('#ffecc2',.65);
  const frost=key==='sorcerer'&&(frame===1||frame===4)?tint('#82b5ef',.7):null;
  return{a,mask,shine,frost,w,h,x,y,key}
 })
}
function makeSprites(){
 atlas('runners',Array.from({length:6},(_,i)=>[i%3*512,Math.floor(i/3)*512,512,512]));
 atlas('beasts',[[8,70,504,300],[519,64,495,272],[1020,115,515,255],[22,383,476,620],[503,426,505,580],[1010,406,526,606]]);
 atlas('sorcerer',[[79,3,308,504],[521,29,424,464],[1050,0,461,505],[78,513,306,509],[527,531,437,485],[1043,547,459,475]]);
 atlas('legion',[[0,0,503,512],[518,0,490,512],[1019,70,517,330],[0,512,506,512],[512,512,501,512],[1017,512,519,512]]);
 atlas('dragons',[[0,0,472,511],[506,122,466,390],[978,23,558,487],[0,609,475,380],[475,543,518,446],[994,561,542,360]]);
 const cells=Array.from({length:6},(_,i)=>[i%3*512,Math.floor(i/3)*512,512,512]);
 atlas('abyss',cells);atlas('wizards',cells);
 makeBank();
 // Feather the far end of the fire so it disperses over the floor.
 const jet=sprites.flame=texture(508,508),c=jet.getContext('2d');
 c.drawImage(images.magic,1026,514,508,508,0,0,508,508);
 const fade=c.createLinearGradient(0,0,508,0);
 fade.addColorStop(0,'#000');fade.addColorStop(.62,'#000');fade.addColorStop(1,'#0000');
 c.globalCompositeOperation='destination-in';c.fillStyle=fade;c.fillRect(0,0,508,508);
 dragonBreath.prepare();emanations.prepare()
}
function magic(i,x,y,w,h,alpha=1,rot=0){
 ctx.save();ctx.translate(x,y);ctx.rotate(rot);ctx.globalAlpha*=clamp(alpha,0,1);
 ctx.globalCompositeOperation='screen';ctx.drawImage(images.magic,512*(i%3)+2,Math.floor(i/3)*512+2,508,508,-w/2,-h/2,w,h);
 ctx.restore()
}
function glow(x,y,r,c,a=.65,sy=1,blend='lighter'){
 let img=lights.get(c);
 if(!img){
  img=texture(128,128);const b=img.getContext('2d'),g=b.createRadialGradient(64,64,0,64,64,64);
  for(const [p,alpha] of [[0,'ff'],[.11,'c0'],[.34,'60'],[.66,'19'],[1,'00']])g.addColorStop(p,c+alpha);
  b.fillStyle=g;b.fillRect(0,0,128,128);lights.set(c,img)
 }
 ctx.save();ctx.globalAlpha*=clamp(a,0,1);ctx.globalCompositeOperation=blend;ctx.drawImage(img,x-r,y-r*sy,r*2,r*2*sy);ctx.restore()
}
function seg(x,y,X,Y,c,w=1){
 ctx.beginPath();ctx.moveTo(x,y);ctx.lineTo(X,Y);ctx.lineWidth=w;ctx.strokeStyle=c;ctx.stroke()
}
function oval(x,y,w,h,c,fill=false,line=1){
 ctx.beginPath();ctx.ellipse(x,y,Math.max(0,w),Math.max(0,h),0,0,TA);
 if(fill){ctx.fillStyle=c;ctx.fill()}else{ctx.strokeStyle=c;ctx.lineWidth=line;ctx.stroke()}
}
function poly(points,c){
 ctx.beginPath();ctx.moveTo(...points[0]);for(let i=1;i<points.length;i++)ctx.lineTo(...points[i]);ctx.closePath();ctx.fillStyle=c;ctx.fill()
}
const flecks=Array.from({length:135},()=>[Math.random(),Math.random(),rand(.15,1),rand(0,TA)]);
function titleSky(){
 const w=view.w,h=view.h;
 if((screenName==='home'&&!modal)||screenName==='win'){
  ctx.save();
  for(let i=0;i<93;i++){
   const [u,v,z,b]=flecks[i],t=prefs.motion?now:0;
   const x=(u*w+Math.sin(b+t*.35)*17+t*11*z)%w,y=(v*h+t*12*z)%h;
   const opacity=.18+.49*(.5+.5*Math.sin(b+t*(1+z)));
   ctx.globalAlpha=opacity*.72;glow(x,y,7*z,'#99cff4',.45);
   oval(x,y,z*1.33,z*.95,'#d9ecfc',true)
  }
  ctx.restore();
  if(prefs.motion&&screenName==='home')glow(w*.52,h*.15,w*.19,'#73baf6',.075+.035*Math.sin(now*.55));
 }
}
function camera(){
 let s=Math.max(view.w/W,view.h/H);
 if(view.w/view.h>1&&view.w/view.h<2)s*=region()===0?1.042:run.realm?1.035:run.wave===8?1.06:1.12;
 if(view.w/view.h>2)s=Math.max(view.h/765,view.w/W);
 const cx=clamp(W*.5+(p.x-W*.5)*.84,view.w/(2*s),W-view.w/(2*s));
 // At the priory, hold the broken arches and distant city above the near bank.
 // Follow downhill as the mage approaches the parapet to keep clear of the belt.
 const flank=run.realm&&run.town?89:region()===0||run.realm?clamp(view.h/s*.18-54,16,95)*clamp((798-p.y)/220,0,1):0;
 const cy=clamp(H*.5+(p.y-H*.5)*(run.wave===8?.46:.80)-flank,view.h/(2*s),H-view.h/(2*s));
 view.ox=view.w/2-cx*s;view.oy=view.h/2-cy*s;view.s=s;
}
let floorCache=null;
function scenery(){
 const k=run.map??region();
 const fw=Math.round(W*view.ratio*view.s),fh=Math.round(H*view.ratio*view.s);
 if(!floorCache||floorCache.k!==k||floorCache.fw!==fw){
  const a=texture(Math.min(fw,2220),Math.min(fh,1388)),c=a.getContext('2d',{alpha:false});
  c.imageSmoothingQuality='high';c.drawImage(images[realm.maps[k]],0,0,a.width,a.height);
  // Apply the moonlight once per scene, before real-time fire and spell light.
  c.globalCompositeOperation='color';c.fillStyle=['#46647f18','#48668c62','#46668054','#4a668522','#354f7842','#404a7017'][k];c.fillRect(0,0,a.width,a.height);
  c.globalCompositeOperation='multiply';c.fillStyle=['#e8effa','#d7ecff','#cfdef5','#ebf2ff','#daedff','#eef0ff'][k];c.fillRect(0,0,a.width,a.height);
  floorCache={a,k,fw}
 }
 ctx.drawImage(floorCache.a,0,0,W,H);
 const braziers=[[[296,293],[170,505],[277,452],[320,419],[593,194],[856,92]],[[191,283]],[[198,517],[246,80],[609,53],[119,586],[181,688],[1458,363],[1498,460]],[[118,210],[367,206],[572,163],[831,203],[1091,263],[1243,290],[1404,323],[1500,405]],[],[[388,47],[183,582],[1421,339]]][k];
 for(const [x,y] of braziers){
  const r=x*.4+(prefs.motion?age*10:0);glow(x,y,81+8*Math.sin(r),'#ef965d',.28+.07*Math.sin(r*2));
  for(let j=0;j<4;j++){
   const b=((prefs.motion?age:0)*.7+j/4+x*.03)%1;
   glow(x+Math.cos(b*5+j)*9,y-b*58,3.8,'#ffbb58',1-b)
  }
 }
 emanations.fog(k===4?1:k===5?2:k);
}
function weather(){
 ctx.save();
 for(let i=0;i<flecks.length;i++){
  const [u,v,z,b]=flecks[i],winter=region()===1;
  const t=prefs.motion?age:0;
  let x=(u*W+Math.sin(t*.72+b)*28+t*z*17)%W,y=(v*H+t*z*(winter?83:43))%H;
  ctx.globalAlpha=(.28+.5*Math.sin(t*.52+b)**2)*z;
  if(winter)oval(x,y,2.4*z,2.3*z,'#ddf8ff',true);
  else if(i%3===0){
   ctx.save();ctx.translate(x,y);ctx.rotate(b+t*1.35);oval(0,0,z*3,z*1.4,'#c2d7e5',true);ctx.restore()
  }else if(i%2===0)glow(x,y,4.5,'#c4ddff',.6)
 }
 ctx.restore()
}
function seal(x,y,r,c,t,alpha=1,spikes=12){
 ctx.save();ctx.globalAlpha*=clamp(alpha,0,1);ctx.translate(x,y);ctx.scale(1,.79);ctx.rotate(t);
 ctx.strokeStyle=c;ctx.lineWidth=1.6;
 oval(0,0,r,r,c,false,1.8);oval(0,0,r*.91,r*.91,c,false,.9);
 oval(0,0,r*.69,r*.69,c,false,1);
 for(let i=0;i<spikes;i++){
  ctx.rotate(TA/spikes);
  const b=.019*r;
  poly([[-b,-r*.95],[0,-r*1.06],[b,-r*.95],[0,-r*.85]],c);
  if(i%2===0)seg(0,-r*.92,Math.sin(TA*4/spikes)*r*.92,-Math.cos(TA*4/spikes)*r*.92,c,.9);
  for(let j=0;j<4;j++){ctx.save();ctx.rotate(j*.08);seg(0,-r*.74,0,-r*(.8+.036*Math.cos(i*j)),c,1);ctx.restore()}
 }
 ctx.restore()
}
function shadow(x,y,r,air=0){
 glow(x,y,r*1.75,'#020305',air?.69:.96,.39,'source-over');
 if(!air)glow(x,y,r*.88,'#010308',.87,.23,'source-over')
}
function sprite(s,x,y,height,dir,foot=.5,alpha=1,flash=0,castShadow=true,tilt=0,ground=y){
 const w=height*s.w/s.h;
 ctx.save();ctx.translate(x,y);
 if(castShadow){
  const pad=Math.max(0,y-ground);
  ctx.save();ctx.globalAlpha*=.35*alpha;ctx.transform(dir,0,.51,-.31,.51*pad,-1.31*pad);ctx.drawImage(s.mask,-foot*w,-height,w,height);ctx.restore();
  ctx.save();ctx.globalAlpha*=(region()===1 ? .19 : .08)*alpha;
  ctx.transform(dir,0,0,-.62,0,-1.62*pad);ctx.drawImage(s.a,-foot*w,-height,w,height);ctx.restore()
 }
 ctx.scale(dir,1);ctx.rotate(tilt);ctx.globalAlpha*=clamp(alpha,0,1);
 ctx.drawImage(s.a,-foot*w,-height,w,height);
 if(flash>0){ctx.globalAlpha*=clamp(flash,0,.78);ctx.drawImage(s.shine,-foot*w,-height,w,height)}
 ctx.restore()
}
function mage(){
 const walking=p.walk>0,casting=p.cast>(walking?.09:0);
 const running=walking&&!casting,phase=p.walk*Math.PI;
 const idx=(p.back?3:0)+(casting?2:walking?1:0),frame=[0,1,2,1][Math.floor(p.walk*2+.38)%4]+(p.back?3:0);
 const z=running?sprites.runners[frame]:sprites.sorcerer[idx];
 const step=!prefs.motion?0:walking?Math.sin(phase)**2*4:Math.sin(age*2.7)*1.3;
 const h=idx===1||idx===4?125:123;
 const c=colors[run.school],a=p.hp<=0?1-deathTimer:p.dash>0?.48:1;
 shadow(p.x,p.y,51);
 glow(p.x,p.y-50,106,c,casting?.27:.13);
 // Register the heel and the light at the staff head to the individual paintings.
 const heel=running?[8,8,15,11,6,16][frame]:0;
 const tilt=running&&prefs.motion?Math.sin(phase)*.021:0;
 sprite(z,p.x,p.y-step+heel,h,p.face,[.57,.61,.54,.56,.58,.52][idx],a,p.hurt*2.1,true,tilt,p.y);
 const hand=p.x+p.face*(casting?42:walking?[30,25,31,35,35,33][frame]+tilt*100:21);
 const top=p.y-step-(casting?p.back?110:92:walking?[94,95,88,98,98,91][frame]:110);
 glow(hand,top,casting?48:23,c,casting?.96:.61);
 glow(hand,top,casting?14:7,'#eaffff',.95);
 if(p.immune>0&&p.hurt<=0)seal(p.x,p.y,45,'#adceef',age,.52*clamp(p.immune*7,0,1))
}
function prioryHalo(x,y,r,alpha){
 ctx.save();ctx.globalAlpha*=alpha;ctx.translate(x,y);
 glow(0,0,r*1.85,'#ffb556',.35);
 oval(0,0,r,r,'#e3ac59cd',false,2.4);
 oval(0,0,r*.87,r*.87,'#fde3a8ad',false,1.4);
 ctx.rotate(prefs.motion?age*.12:0);
 for(let j=0;j<48;j++){
  ctx.rotate(TA/48);
  const long=j%4===0;
  seg(0,-r*.9,0,-r*(long?1.2:.97),'#ffdd91',long?1.9:1);
  if(long)poly([[0,-r*1.25],[4,-r*1.07],[0,-r*.96],[-4,-r*1.07]],'#ffdf9b')
 }
 ctx.restore()
}
function iceCrown(x,y,cast,alpha){
 ctx.save();ctx.translate(x,y);ctx.globalAlpha*=alpha;
 glow(0,0,185,'#4cb3ff',cast ? .54 : .3,1,'screen');
 // A fan of spires behind the crown. Keep the center dark against the polished armor.
 ctx.beginPath();ctx.arc(0,0,86,Math.PI*1.06,Math.PI*1.94);
 ctx.strokeStyle='#ffe8a9c7';ctx.lineWidth=1.45;ctx.stroke();
 for(let i=-5;i<=5;i++){
  const angle=i*.26,length=(i%2?25:42)-Math.abs(i)*2;
  ctx.save();ctx.rotate(angle);
  shard(0,-65,9,length+(cast?15:0),0,.8);
  seg(-1,-87,0,-91-length,'#deffff9c',.95);
  ctx.restore()
 }
 ctx.restore()
}
function drawFoe(f,fade=1){
 const {x,y,h,seed,kind:k}=f,t=age+seed,alpha=clamp(1-f.spawn*1.76,.04,1)*fade;
 const breath=k===5&&!f.dead?dragonBreath.pose(f):null;
 const air=[0,1,4].includes(k),cast=f.cast>0||!!breath;
 let frame=k===0&&Math.sin(t*9)<0?5:k;
 let s=k===5?sprites.dragons[cast?4:3]:sprites.legion[frame];
 const raised=cast&&k===3&&f.cast>(f.keeper?bell.second+.4:.16);
 if(raised||cast&&k===4)s=sprites.beasts[k];
 if(k===1&&cast)s=sprites.beasts[5];
 if(k===2){
  const gait=[0,1,-1,0][Math.floor(t*13)%4];
  if(f.leap>.26||(!f.leap&&dist(f,p)<145))s=sprites.beasts[2];
  else if(gait!==-1&&!f.leap)s=sprites.beasts[gait]
 }
 const lift=air?17+Math.sin(4*t)*6:f.leap>0?Math.sin(Math.PI*f.leap/.68)*33:!cast&&f.freeze<=0?Math.abs(Math.sin(t*(k===2?11:5)))*(k===2?10:4):0;
 const height=k===5?(breath?.height??(cast?282:242)):raised?(f.keeper?292:192):k===2?123*s.h/s.w:h;
 const stride=f.keeper&&!cast&&prefs.motion&&f.freeze<=0?Math.sin(f.stride):0;
 const dy=y-(f.keeper?Math.abs(stride)*8-7:lift)-(frame===5&&k===0?-14:0)+(k===5?(cast?12:20):0);
 const overlap=(f.keeper||f.sovereign)&&p.y<y&&y-p.y<height&&Math.abs(x-p.x)<106;
 const cover=k===5&&p.y<y?clamp((height-19-(y-p.y))/61,0,1)*clamp((148-Math.abs(x-p.x))/66,0,1):0;
 shadow(x,y,f.r*1.56,air);
 if(f.keeper)prioryHalo(x+f.face*(raised?5:46),dy-height*.78,raised?86:78,alpha*(overlap ? .34 : .9));
 if(f.sovereign)iceCrown(x+f.face*12,dy-height*.69,cast,alpha*(overlap ? .38 : 1));
 if(cast&&!f.sovereign&&!breath||f.burn>0)glow(x,dy-h*.4,109,'#ff5526',.32);
 if(f.freeze>0)glow(x,dy-h*.42,112,'#93dfff',.52);
 const flash=f.hurt*(isBoss(f)?2.25:4.5);
 const tilt=breath?.tilt??(k===2?Math.sin(t*11)*.064:air?Math.sin(t*3)*.035:stride*.04);
 sprite(s,x,dy,height,breath?.dir??f.face,k===0?.55:k===5?.55:.54,alpha*(overlap ? .5 : 1-cover*.49),flash,!air,tilt,y);
 if(f.sovereign&&cast){
  for(const side of [-1,1]){
   const hand=x+f.face*(side*82+6),tip=dy-height*.845;
   glow(hand,tip,64,'#79caff',.85);
   glow(hand,tip,16,'#efffff',.97);
   for(let j=0;j<8;j++){
    const u=(j/8+(prefs.motion?age*.91:0))%1;
    glow(hand+Math.sin(j*2.8)*22*u,tip-63*u,5,'#b0eaff',1-u)
   }
  }
 }
 if(f.keeper&&cast)glow(x+f.face*10,dy-height*(raised?.63:.6),75,'#ff8028',.4*alpha);
 if(f.mark>0){
  const c=colors[run.school];emanations.mark(f,c);
  if(f.burn>0)for(let i=0;i<4;i++)glow(x+Math.cos(t*7+i*2)*22,y-20-(age*90+i*14)%60,18,'#ff7429',.45)
 }
 if(f.freeze>0)magic(0,x,y-31,92,80,.72);
 if(f.shield){
  seal(x,y,142,gold,age*.47,.88);
  oval(x,y-106,159,145,'#ffb74719',true);oval(x,y-106,159,145,'#ffe9ae97',false,2);
  glow(x,y-95,165,gold,.19)
 }
 if(f.boundTo)seal(x,y,55,'#ffdc8d',age,.81);
 if(breath)dragonBreath.plume(breath,alpha*(1-cover*.49));
 else if(k===5&&cast)glow(x+f.face*90,dy-183,51,'#ff421c',.97);
 if(!isBoss(f)&&fade===1&&f.hp<f.max&&f.hp>0){
  const width=k>=3?76:51,yy=y-h-(air?25:10)-Math.max(0,lift-23);
  const left=x-width*.5,fill=width*f.hp/f.max;
  ctx.save();ctx.globalAlpha=alpha;
  seg(left-1,yy,left+width+1,yy,'#05070bec',5);
  seg(left,yy,left+fill,yy,'#912b35',2.8);
  seg(left,yy-1,left+fill,yy-1,'#daa392',.9);ctx.restore()
 }
}
function makeBank(){
 const s=sprites.dragons[2],{w,h}=s;
 const a=texture(w,h),c=a.getContext('2d');
 c.drawImage(s.a,0,0);
 // Moonlight on the wing membranes and fire reflected under the jaw.
 const moon=c.createLinearGradient(w*.25,h,w*.68,0);
 moon.addColorStop(0,'#719cd2');moon.addColorStop(.45,'#627a96');moon.addColorStop(1,'#80a5d3');
 c.globalCompositeOperation='overlay';c.fillStyle=moon;c.fillRect(0,0,w,h);
 const amber=c.createRadialGradient(.88*w,.51*h,0,.88*w,.51*h,w*.32);
 amber.addColorStop(0,'#ffb65cc4');amber.addColorStop(.33,'#e98c4956');amber.addColorStop(1,'#fb873200');
 c.globalCompositeOperation='screen';c.fillStyle=amber;c.fillRect(0,0,w,h);
 c.globalCompositeOperation='destination-in';c.drawImage(s.a,0,0);
 sprites.bank={...s,a};
 sprites.crossing={...s,a:texture(w,h)};
 const mask=sprites.cover=texture(192,192),m=mask.getContext('2d');
 const shade=m.createRadialGradient(96,96,0,96,96,96);
 shade.addColorStop(0,'#000e');shade.addColorStop(.46,'#000c');
 shade.addColorStop(.77,'#0005');shade.addColorStop(1,'#0000');
 m.fillStyle=shade;m.fillRect(0,0,192,192)
}
// Soften only the part of a wing directly between the mage and the viewer.
function visibleWing(x,y,size,dir,tilt){
 const s=sprites.bank,dx=(p.x-x)*dir,dy=p.y-60-y;
 if(Math.abs(dx)>.66*size+77||dy>132||dy<-size*1.08-124)return s;
 const c=sprites.crossing.a.getContext('2d'),ratio=s.h/size;
 c.save();c.globalCompositeOperation='copy';c.drawImage(s.a,0,0);
 c.globalCompositeOperation='destination-out';
 c.translate(s.w*.52,s.h);c.scale(ratio,ratio);c.rotate(-tilt);
 c.drawImage(sprites.cover,dx-85,dy-124,170,248);c.restore();
 return sprites.crossing
}
// Frame the bank against the visible court even as the mage changes shores.
// Only the painting moves in depth. The sweep still uses world coordinates.
function passFrame(d,tilt,naturalY){
 const height=view.h/view.s,top=-view.oy/view.s;
 const size=Math.min(410,height*.535);
 // Reserve sky under the boss bar and space above the resource belt.
 const high=top+height*.104+size*1.054,low=top+height*.80-size*.054;
 const arc=Math.min(84,(low-high)*.72),room=(low-high-arc)*.5;
 const center=high+room+arc*Math.sin(d.flight.progress*Math.PI);
 const y=center+room*Math.tanh((naturalY-center)/room);
 // Keep the open jaw directly over the hit front through the entire roll.
 const x=songFront(d)-d.face*size*(.408*Math.cos(tilt)+.515*Math.sin(tilt));
 const jawY=y+size*(.408*Math.sin(tilt)-.515*Math.cos(tilt));
 return {x,y,size,jawY}
}
function drawDragon(){
 const d=dragon,a=d.flight,pass=a?.stage==='pass',launch=a?.stage==='launch';
 const t=prefs.motion?age*5.9:0,u=a?.progress||0;
 const i=pass||d.cast>0?2:launch?0:a&&u<.65?2:Math.sin(t)>=0?0:1;
 const base=[178,138,153][i];
 const naturalY=d.y-24+(prefs.motion?Math.sin(t-.9)*10:0)+[2,16,6][i];
 const tilt=!prefs.motion?0:pass ? .13*Math.cos(Math.PI*u):a?(launch?-.18:.16)*Math.sin(Math.PI*u):Math.cos(t)*.04;
 const {x,y,size,jawY}=pass?passFrame(d,tilt,naturalY):
  {x:d.x,y:naturalY,size:base+(launch?90*u:a?140*(1-u)**2:0)};
 // Leave the mage visible while Aurel crosses the foreground.
 const distance=Math.hypot(x-p.x,y-size*.5-p.y+62);
 const alpha=a&&!pass ? .48+.5*clamp((distance-size*.2)/(size*.46),0,1):1;
 shadow(x,pass?y+31:d.y+13,size*.49,1);
 glow(x,y-size*.4,102,'#ffd583',.21);
 sprite(pass?visibleWing(x,y,size,d.face,tilt):sprites.dragons[i],x,y,size,d.face,.52,alpha,0,false,tilt);
 if(!pass&&d.cast<=0)return;
 // Use the exact transform of the painted open-jaw pose, including mirroring.
 ctx.save();ctx.translate(x,y);ctx.scale(d.face,1);ctx.rotate(tilt);
 ctx.translate(size*.408,-size*.515);
 if(pass){
  const heat=clamp(Math.min(u,1-u)*12,0,1);
  const floor=(view.h-view.oy)/view.s-jawY;
  const length=Math.min(floor,436+Math.sin(t*2)*24)*heat,width=(220+Math.cos(t*2.7)*18)*size/410;
  ctx.rotate(Math.PI/2-tilt+Math.sin(t*1.6)*.037);
  ctx.globalCompositeOperation='screen';ctx.globalAlpha*=.93*heat;
  const near=clamp((150-Math.abs(p.x-songFront(d)))/90,0,1);
  ctx.globalAlpha*=1-.76*near*clamp((p.y-jawY+96)/148,0,1);
  glow(-2,0,35,'#ffd494',.89,.78,'screen');
  ctx.drawImage(sprites.flame,-9,-width*.51,length,width);
  glow(length*.77,0,148,'#ff9a34',.58,.85)
 }
 glow(pass?12:0,0,pass?62:48,'#ff9b32',.65);ctx.restore()
}


function shard(x,y,w,h,t,a){
 ctx.save();ctx.translate(x,y);ctx.rotate(t);ctx.globalAlpha*=clamp(a,0,1);
 poly([[-w*.57,0],[-w*.7,-h*.46],[w*.06,-h],[w*.46,-h*.31],[w*.31,0]],'#88dafa');
 poly([[-w*.56,0],[w*.05,-h],[w*.12,-h*.32]],'#e6ffff');
 poly([[w*.04,-h],[w*.46,-h*.31],[w*.31,0],[0,-h*.18]],'#3a80ad');
 seg(0,-h,w*.46,-h*.31,'#defaff',1.8);ctx.restore()
}
function drawTide(h){
 const {x,y,dir,gap,r}=h;
 const charge=clamp((h.max-h.life)/(h.max-h.travel),0,1);
 const left=x-gap,right=x+gap,front=y+dir*r;
 // The gold edges are the exact limits of the opening used by the hit test.
 const light=ctx.createLinearGradient(left,0,right,0);
 light.addColorStop(0,'#ffd18d45');light.addColorStop(.28,'#ffe4a00b');
 light.addColorStop(.72,'#ffe4a00b');light.addColorStop(1,'#ffd18d45');
 ctx.fillStyle=light;ctx.fillRect(left,100,gap*2,H-200);
 for(const side of [-1,1]){
  const edge=x+side*gap,end=side<0?0:W;
  const path=ctx.createLinearGradient(0,front-dir*162,0,front);
  path.addColorStop(0,'#18385b00');path.addColorStop(.66,'#3dadf05e');path.addColorStop(1,'#c7fcff88');
  ctx.fillStyle=path;ctx.fillRect(edge,front-dir*162,end-edge,dir*162);
  ctx.fillStyle='#a0182948';ctx.fillRect(edge,y-r,end-edge,2*r);
  seg(edge,y-dir*r,end,y-dir*r,'#ff8878ae',1.8);
  seg(edge,front,end,front,'#861221',6);
  seg(edge,front,end,front,'#ff9c78',2.7);
  const count=Math.ceil(Math.abs(end-edge)/92),step=(end-edge)/count;
  ctx.save();ctx.beginPath();ctx.rect(edge,0,end-edge,H);ctx.clip();
  for(let i=0;i<count;i++){
   const seed=i*2.37+side;
   const tip=edge+(i+.5+.12*Math.sin(seed*3))*step;
   const height=(114+Math.sin(seed)*33)*(.38+charge*.62);
   const drift=prefs.motion?Math.sin(age*5+seed):0;
   ctx.save();ctx.translate(tip,y+dir*(13-height*.33)+drift*4);
   ctx.scale(Math.sin(seed*4)>0?1:-1,1);
   magic(0,0,0,137+Math.cos(seed)*23,height,.84,Math.cos(seed)*.28);
   ctx.restore();
   glow(tip,y,66,'#54c6ff',.43,.63,'screen');
   for(let j=0;j<4;j++){
    const u=(j*.25+(prefs.motion?age*1.1:0))%1;
    glow(tip+34*Math.sin(j*4+seed),y-dir*132*u,5.8,'#b7f7ff',1-u)
   }
  }
  ctx.restore();
  seg(edge,100,edge,H-100,'#2b190aab',7);
  seg(edge,100,edge,H-100,'#ffcb68',3.5);
  seg(edge-side*6,100,edge-side*6,H-100,'#ffefbbab',1.25);
  for(let j=0;j<6;j++){
   const v=165+j*132;
   glow(edge,v,32,'#ffa935',.65);
   poly([[edge,v-12],[edge+side*6,v],[edge,v+12],[edge-side*6,v]],'#fff7d1');
   if(j%2===1){
    const xx=edge+side*60;
    seg(xx,v-11,xx-side*14,v,'#ffedb0',2.5);
    seg(xx,v+11,xx-side*14,v,'#ffedb0',2.5)
   }
  }
 }
 // A narrow portrait view can crop both rails. Point toward the opening from the mage.
 if(right*view.s+view.ox<18||left*view.s+view.ox>view.w-18){
  const side=Math.sign(x-p.x),atX=p.x+side*66,atY=p.y-32;
  glow(atX,atY,39,'#ec9727',.77);
  for(const dx of [0,12]){
   const edge=atX+side*dx;
   seg(edge,atY-10,edge+side*10,atY,'#fff2ac',3);
   seg(edge,atY+10,edge+side*10,atY,'#fff2ac',3)
  }
 }
}
function drawHazard(h){
 const {x,y,c,r}=h,q=clamp(1-h.life/h.max,0,1);
 ctx.save();
 if(h.type==='tide'){
  drawTide(h)
 }else if(h.type==='breath'){
  dragonBreath.warning(h,q)
 }else if(h.enemy){
  fractures.warning(h,q)
 }else if(h.type==='star'){
  emanations.stain(x,y,r*1.15,c,x,.42+q*.53);glow(x,y,190,c,q*.46,.77);
  const a=x-(1-q)*300,b=y-(1-q)*731;
  magic(3,a-77,b-174,378,378,.97,.37);glow(a,b,103,c,.66);glow(a,b,36,'#fffeee',.8);
  for(let j=0;j<20;j++){
   let u=Math.cos(j*2.7)*j*1.2;seg(a+u,b,a-128+u,b-300,c+'64',2.4)
  }
 }else{
  emanations.stain(x,y,r*1.2,c,x,.68);magic(1,x,y-35,r*2,r*1.35,.48+.17*Math.sin(age*12));glow(x,y,r*1.2,c,.51,.76);
  for(let i=0;i<32;i++){
   const j=i*2.37,rad=Math.sin(i*56)*r;
   glow(x+Math.cos(j)*rad,y+Math.sin(j)*rad*.76,26+Math.sin(i+age*7)*9,'#fe6a20',.63,1.31)
  }
 }
 ctx.restore()
}
function footfall(e,q){
 const k=region(),{x,y,u,v,side,seed}=e;
 ctx.translate(x,y);
 if(k===0){
  // Broken arcs catch the light on wet flags.
  const r=5+25*q**.72;
  for(let j=0;j<3;j++){
   const start=seed+j*2.09;
   ctx.beginPath();ctx.ellipse(0,0,r,r*.38,0,start,start+1.1+.45*Math.sin(j+seed));
   ctx.strokeStyle='#091421ad';ctx.lineWidth=2.4;ctx.stroke();
   ctx.translate(0,-.7);ctx.strokeStyle='#c3def2a6';ctx.lineWidth=1;ctx.stroke();ctx.translate(0,.7)
  }
 }else if(k===1){
  // A short scuff of powdered ice beneath the boot.
  for(let j=-1;j<=1;j++){
   const d=6+j*side;
   seg(-u*d-v*j*2,-v*d*.7+u*j*1.6,u*d-v*j*2,v*d*.7+u*j*1.6,'#bddeff5a',1.6)
  }
  glow(-u*q*13,-v*q*8,21,'#a3c4e7',.35,.38,'screen')
 }else glow(-u*q*19,-v*q*9-7*q,14+20*q,'#afc4d6',.32,.49,'screen');
 const t=Math.min(1,q*(k===1?2.5:1.6));
 ctx.globalAlpha*=1-t;
 for(let i=0;i<8;i++){
  const a=seed+i*2.4,d=5+t*(12+8*Math.sin(i*7));
  const X=Math.cos(a)*d-u*t*15,Y=Math.sin(a)*d*.46-v*t*9-t*(1-t)*(20+5*(i%4));
  seg(X,Y,X+Math.cos(a)*1.7,Y+1-2*t,k===2?'#bacdddac':'#d9effffc',i%2?1.6:.95)
 }
}
function drawEffect(e){
 const {x,y,c,type,size:r}=e,q=1-e.life/e.max;
 ctx.save();ctx.globalAlpha=clamp(1-q,0,1);
 if(type==='hoarfrost')dragonBreath.frost(e);
 else if(type==='step')footfall(e,q);
 else if(type==='arc'){
  ctx.beginPath();e.points.forEach((v,i)=>i?ctx.lineTo(v.x,v.y):ctx.moveTo(v.x,v.y));
  ctx.lineJoin='round';ctx.globalCompositeOperation='lighter';
  for(let [color,w] of [[c+'29',16],[c+'95',6],['#fffaff',1]]){
   ctx.strokeStyle=color;ctx.lineWidth=e.width*w;ctx.stroke()
  }
  const last=e.points[e.points.length-1];glow(last.x,last.y,108,c,.82);
 }else if(type==='fallen'){ctx.translate(0,q*16);if(e.f.species)realm.creature(e.f,1-q);else drawFoe(e.f,1-q)}
 else if(type==='echo'){
  const z=sprites.sorcerer[e.back?4:1],width=117*z.w/z.h;
  ctx.translate(x,y);ctx.globalCompositeOperation='screen';
  ctx.save();ctx.scale(e.face,1);ctx.globalAlpha*=.16;
  ctx.drawImage(z.frost,-width*.59,-117,width,117);ctx.restore();
  const h=-47+25*Math.sin(e.seed);
  glow(-e.u*8,h,49,'#699fda',.22,.66,'screen');
  ctx.translate(0,h);ctx.rotate(Math.atan2(e.v,e.u));
  ctx.beginPath();ctx.moveTo(14,0);ctx.quadraticCurveTo(-9,-3,-48,q*17-7);
  ctx.quadraticCurveTo(-12,-6,14,0);ctx.fillStyle='#a8d9ff91';ctx.fill()
 }
 else if(type==='seal')emanations.surge(x,y,r,c,q,e.seed);
 else if(type==='starfall'||type==='shatter'){
  const broken=type==='shatter';
  glow(x,y,r*1.35,c,.48,.73,'screen');
  magic(1,x,y-r*.19,r*1.93,r*1.84,broken?.50:.79,e.seed+q*.18);
  emanations.surge(x,y,r,c,q,e.seed);
  if(broken)emanations.stain(x,y,r*1.27,c,e.seed+.87,.97)
 }
 else if(type==='sunfire'){
  glow(x,y,r*1.3,'#ffaa64',.49,.69,'screen');
  magic(1,x,y-r*.31,r*2.2,r*2,.83,e.seed+q*.18);
  emanations.surge(x,y,r,c,q,e.seed)
 }
 else if(type==='plasma'){
  magic(2,x,y-42,r*(1.15+q),r*(1+q),.94,q*1.6)
 }else if(type==='vortex'){
  ctx.translate(x,y-38);
  glow(0,0,r*.75,c,.63,1.36,'screen');
  if(prefs.motion){
   ctx.scale(1,.53);ctx.rotate(e.seed+q*1.4);
   for(let i=0;i<9;i++){
    const d=r*(.18+.52*q+.08*Math.sin(i*5));
    ctx.rotate(2.4);ctx.beginPath();ctx.moveTo(-d,0);
    ctx.quadraticCurveTo(-d,-d*.84,d*.51,-d);
    ctx.quadraticCurveTo(-d+7,-d*.69,-d,0);
    ctx.fillStyle=i%2?'#cce6ff91':'#a0c3e963';ctx.fill()
   }
  }
 }
 else if(type==='ice'){
  emanations.surge(x,y,r,c,q,e.seed);
  glow(x,y,r*1.4,c,.47,.71,'screen');
  for(let i=0;i<11;i++){
   const t=e.seed+i*2.41,d=r*(.38+.51*Math.sin(i*7.33)**2);
   const k=clamp((q-d/r*.17)*9,0,1),h=(55+79*Math.cos(7.6*i+e.seed)**2)*k;
   magic(0,x+Math.cos(t)*d,y+Math.sin(t)*d*.76-h*.32,h*1.18,h,.72,Math.cos(t)*.73)
  }
  magic(0,x,y-51,192,162,.83)
 
 }else{
  let radius=(1-(1-q)**3)*r;
  glow(x,y,r*1.6,c,type==='nova'?.87:.42,.79);
  emanations.stain(x,y,radius*1.24,c,e.seed);
  if(type==='nova'){
   magic(1,x,y-r*.35,r*2.4,r*2.3,.98);glow(x,y-20,r*1.14,c,.47);glow(x,y-20,r*.82,'#fff5b0',.45);
   for(let j=0;j<16;j++){let t=j*2.4+e.seed;glow(x+Math.cos(t)*radius*.76,y+Math.sin(t)*radius*.56-25,r*.35,c,.6,.87+Math.sin(t*5)*.51)}
  }
 }
 ctx.restore()
}
function drawShot(s){
 const x=s.x,y=s.y-40,e=s.owner!==1;
 ctx.save();ctx.translate(x,y);ctx.rotate(Math.atan2(s.vy,s.vx));
 const r=e?11:s.r*.61,l=e?49:86;
 if(e)oval(0,0,r,r,'#640d0fcc',true);
 const g=ctx.createLinearGradient(-l,0,0,0);
 g.addColorStop(0,s.c+'00');g.addColorStop(.69,s.c+'9b');g.addColorStop(1,s.c+'ef');
 ctx.globalCompositeOperation='screen';
 for(let j=0;j<4;j++){
  ctx.beginPath();ctx.moveTo(0,0);
  const bend=Math.sin(j*2.1+age*12)*r;
  ctx.bezierCurveTo(-l*.22,bend,-l*.51,-bend*1.8,-l,bend);
  ctx.lineWidth=j===0?r*.72:1.5;ctx.strokeStyle=g;ctx.stroke()
 }
 glow(0,0,42,s.c,.7);glow(0,0,r*1.6,s.c,.93);
 if(e)oval(0,0,r,r,'#ff7f68ce',false,1.25);
 oval(0,0,r*.65,r*.48,'#f3faff',true);ctx.restore()
}
function indicators(){
 const {w,h,s,ox,oy}=view;
 const x=p.x*s+ox,y=(p.y-60)*s+oy,edge=Math.max(14,Math.min(w,h)*.03);
 for(const f of foes){
  const u=f.x*s+ox,v=(f.y-f.h*.5)*s+oy;
  if(u>0&&u<w&&v>0&&v<h)continue;
  const a=Math.atan2(v-y,u-x),dx=Math.cos(a),dy=Math.sin(a);
  const t=Math.min((dx<0?edge-x:w-edge-x)/dx,(dy<0?edge-y:h-edge-y)/dy);
  ctx.save();ctx.translate(x+t*dx,y+t*dy);ctx.rotate(a);
  const c=f.boundTo||f.kind===5?'#ffcd72':'#ff9672';
  glow(0,0,23,'#040608',1,1,'source-over');poly([[7,0],[-6,-7],[-2,0],[-6,7]],c);
  if(f.kind>=3)poly([[-1,0],[-13,-7],[-10,0],[-13,7]],c);
  ctx.restore()
 }
}
// Collect HUD geometry after layout. Combat text should never force a layout per hit.
const hudPieces=['status','quest','boss','pause','belt','hint','banner','company'].map($);
const hudRects=new Map();
const watchHUD=new ResizeObserver(()=>{
 for(const el of hudPieces)hudRects.set(el.id,el.getBoundingClientRect())
});
for(const el of [$('hud'),...hudPieces])watchHUD.observe(el);

const textSlots=[[0,0],[0,-1],[0,1],[0,-2],[0,2],[1,0],[-1,0],[1,-1],[-1,-1],
 [1,1],[-1,1],[1,-2],[-1,-2],[1,2],[-1,2],[0,3],[0,-3]];
function drawLabels(){
 if(!labels.length)return;
 const {w,h,s,ox,oy}=view;
 const occupied=[];
 for(const [id,b] of hudRects){
  if(!b.width||id==='hint'&&hints<-.4||id==='banner'&&ann<-.4)continue;
  occupied.push(b)
 }
 // Keep an adjacent enemy's face and health bar clear when several targets shatter.
 for(const f of foes){
  const x=f.x*s+ox,y=f.y*s+oy,boss=isBoss(f);
  const r=(boss?115:Math.max(36,f.r))*s;
  const head=f.h+([0,1,4].includes(f.kind)?32:17);
  occupied.push({left:x-r,right:x+r,top:y-(boss?285:head)*s,bottom:y-(f.h*.55)*s})
 }
 const step=Math.ceil(clamp(20*s,16,31)*1.32);
 ctx.save();ctx.textAlign='center';ctx.textBaseline='middle';ctx.lineJoin='round';
 for(const l of labels){
  const anchor=l.x*s+ox,feet=l.y*s+oy;
  if(anchor<-20||anchor>w+20||feet<0||feet-l.lift*s>h)continue;
  const size=Math.round(l.heavy?clamp(20*s,16,31):clamp(16*s,14,25));
  ctx.font=`${l.heavy?600:500} ${size}px Cinzel, Georgia, serif`;
  if(l.font!==ctx.font){
   l.font=ctx.font;l.rx=Math.ceil(ctx.measureText(l.text).width/2)+5;l.ry=Math.ceil(size*.46)+2
  }
  const {rx,ry}=l,side=l.side||1;
  const rise=prefs.motion?(labelLife-l.life)*step*1.35:0;
  const origin=clamp(feet-l.lift*s,ry+8,h-ry-8)-rise;
  // Keep each number in its chosen lane as older hits fade away.
  let placed=false;
  for(let i=-1;i<textSlots.length;i++){
   const slot=i<0?l.slot:i;
   if(slot==null||i===l.slot)continue;
   const [col,row]=textSlots[slot];
   const offset=l.side?(col===-1?-1:1)*(132*s+rx+(col===1?rx*2+6:0)):col*(rx+step);
   const x=clamp(anchor+side*offset,rx+6,w-rx-6),y=origin+row*step;
   if(y-ry<4||y+ry>h-4)continue;
   if(occupied.some(b=>x-rx<b.right&&x+rx>b.left&&y-ry<b.bottom&&y+ry>b.top))continue;
   l.slot=slot;
   occupied.push({left:x-rx,right:x+rx,top:y-ry,bottom:y+ry});
   ctx.globalAlpha=clamp(l.life*3,0,1);
   ctx.lineWidth=Math.max(2,size*.12);ctx.strokeStyle='#03070dda';
   ctx.shadowColor='#020510';ctx.shadowBlur=4;ctx.strokeText(l.text,x,y);
   ctx.shadowBlur=0;ctx.fillStyle=l.c===gold?'#ecdfc3':l.c;ctx.fillText(l.text,x,y);placed=true;break
  }
  if(!placed)l.slot=null
 }
 ctx.restore()
}
const impacts=new Set(['starfall','shatter','hoarfrost']);
const groundEffects=new Set(['echo','fallen','ring','seal','sunfire','imprint','step','ice','nova']);
function destination(x,y){
 ctx.save();ctx.translate(x,y);ctx.scale(1,.54);
 ctx.globalAlpha=clamp(dist(dest,p)/58,0,1);
 glow(0,0,32,'#c0e2fa',.4);
 for(const sign of [-1,1]){
  ctx.beginPath();ctx.arc(0,0,18,sign*Math.PI/2-1.14,sign*Math.PI/2+1.14);
  ctx.lineWidth=3;ctx.strokeStyle='#081321';ctx.stroke();
  ctx.lineWidth=1.2;ctx.strokeStyle='#c0d7e7';ctx.stroke()
 }
 poly([[-4,0],[0,-8],[4,0],[0,8]],'#e0eff5');
 ctx.restore()
}
function drawGame(){
 camera();
 const {s,ox,oy,w,h}=view;
 ctx.save();ctx.translate(ox+rand(-kick,kick),oy+rand(-kick,kick));ctx.scale(s,s);
 scenery();
 for(const e of effects)if(e.type==='imprint'){
  ctx.save();fractures.aftermath(e);ctx.restore()
 }
 if(dest)destination(dest.x,dest.y);
 for(const d of drops){
  const y=d.y-17+Math.sin(age*3+d.x)*5;
  glow(d.x,d.y,47,'#ff3725',.84,.6);glow(d.x,y,29,'#ff3725',.88);
  seg(d.x,y,d.x,y-52,'#ffa69666',1.5);
  poly([[d.x,y-15],[d.x+8,y],[d.x,y+12],[d.x-8,y]],'#ca1b24');
  poly([[d.x,y-14],[d.x+6,y],[d.x-4,y]],'#ff8975');glow(d.x,y-3,8,'#ffccc8')
 }
 for(const e of effects)if(impacts.has(e.type))drawEffect(e);
 // Keep enemy timing and hit edges over friendly patches and dying spells.
 for(const h of hazards)if(!h.enemy)drawHazard(h);
 for(const e of effects)if(e.type!=='imprint'&&groundEffects.has(e.type))drawEffect(e);
 for(const h of hazards)if(h.enemy)drawHazard(h);
 for(const ward of foes)if(ward.boundTo){
   const b=foes.find(v=>v.id===ward.boundTo);if(!b)continue;
   
   seg(b.x,b.y-95,ward.x,ward.y-56,'#ffa94262',7);
   seg(b.x,b.y-95,ward.x,ward.y-56,'#ffe4a3ec',1.45);
   for(let j=0;j<10;j++){let v=(age*.57+j/10)%1;glow(b.x+(ward.x-b.x)*v,b.y-95+(ward.y-b.y+39)*v,12,gold,.95)}
 }
 if(!run.town&&pointer.active&&!onTouch()&&!keys.has('KeyF')){
  const aim=target();
  if(aim.id)emanations.focus(aim)
 }
 // Let the mage pass in front of Aurel when their paths cross on the ground.
 const order=run.realm?[p,...realm.party(),...foes]:[p,...foes];order.sort((a,b)=>a.y-b.y);
 for(const f of order){
  if(run.realm){realm.paint(f);continue}
  if(f!==p){drawFoe(f);continue}
  if(!dragon.flight)drawDragon();
  mage()
 }
 const soaring=dragon.flight?.stage==='pass';
 if(dragon.flight&&!soaring)drawDragon();
 for(const e of effects)if(!groundEffects.has(e.type)&&!impacts.has(e.type))drawEffect(e);
 ctx.save();ctx.globalCompositeOperation='lighter';
 for(const a of particles){
  ctx.globalAlpha=Math.min(1,a.life*3);seg(a.x,a.y,a.x-a.vx*.035,a.y-a.vy*.035,a.c,a.r);glow(a.x,a.y,a.r*5,a.c,.44)
 }
 ctx.restore();
 // Ground impacts stay below Aurel. Incoming spells must remain visible above her.
 if(soaring)drawDragon();
 shots.forEach(drawShot);weather();if(run.realm)realm.names();
 ctx.restore();
 const gradient=ctx.createRadialGradient(w/2,h/2,.27*h,w/2,h/2,Math.hypot(w/2,h/2));
 gradient.addColorStop(0,'#02030500');gradient.addColorStop(1,p.hurt>0||p.hp<p.max*.23?'#860a0799':'#04090b72');
 ctx.fillStyle=gradient;ctx.fillRect(0,0,w,h);drawLabels();indicators();
 if(p.hp<=0){ctx.fillStyle=`rgba(7,8,11,${deathTimer*.68})`;ctx.fillRect(0,0,w,h)}
}
function draw(){
 ctx.clearRect(0,0,view.w,view.h);
 if(run?.realm){realm3d.render();return}
 realm3d.hide();
 if(!run||screenName==='win'||screenName==='choose')titleSky();else drawGame()
}

