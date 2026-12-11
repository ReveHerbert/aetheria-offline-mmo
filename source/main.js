
let loaded=false,queuedStart=null,castPointer=null;
function dispatch(a){
 if(!loaded&&a&&/^(continue|mage-|enter|dress)/.test(a)){queuedStart=a;return}
 if(realm.action(a))return;
 interact(a)
}
document.addEventListener('click',e=>{
 const b=e.target.closest('[data-act]');if(b)dispatch(b.dataset.act)
});
document.addEventListener('pointerover',e=>{
 const b=e.target.closest('button');if(b&&!b.contains(e.relatedTarget))sfx('hover')
});
document.addEventListener('input',e=>{
 const a=e.target;if(!a.dataset.opt)return;
 prefs[a.dataset.opt]=a.type==='range'?Number(a.value):a.checked;
 refreshPrefs();write('preferences',prefs)
});
document.addEventListener('fullscreenchange',refreshPrefs);
document.addEventListener('visibilitychange',()=>{
 if(document.hidden&&screenName==='play')pause();music.levels()
});
window.addEventListener('blur',()=>{release();if(screenName==='play')pause()});
window.addEventListener('resize',resize);
document.addEventListener('keydown',e=>{
 if(e.ctrlKey||e.altKey||e.metaKey)return;
 const key=e.code;
 if(e.target.tagName==='INPUT'&&e.target.type==='text'&&key!=='Escape')return;
 if(run?.realm&&realm.key(e))return;
 if(key==='Escape'||(key==='KeyP'&&['play','pause'].includes(screenName))){
  if(!e.repeat)back();return
 }
 if(modal==='bestiary'&&['ArrowLeft','ArrowRight'].includes(key)){
  e.preventDefault();dispatch(key==='ArrowLeft'?'prev':'next');return
 }
 if(screenName!=='play'){
  if(e.target.tagName==='INPUT')return;
  if(e.repeat)return;
  const root=!$('overlay').hidden?$('overlay'):!$('selection').hidden?$('selection'):$('home');
  const items=Array.from(root.querySelectorAll('button')),idx=items.indexOf(document.activeElement);
  if(['ArrowLeft','ArrowUp','ArrowDown','ArrowRight'].includes(key)){
   e.preventDefault();items[idx===-1?0:(idx+(['ArrowLeft','ArrowUp'].includes(key)?-1:1)+items.length)%items.length]?.focus()
  }
  if(key==='Enter'&&document.activeElement===document.body){e.preventDefault();items[0]?.click()}
  return
 }
 if(key==='Tab'){e.preventDefault();pause();return}
 if(e.repeat){if(['KeyW','KeyA','KeyS','KeyD','ArrowUp','ArrowDown','ArrowLeft','ArrowRight','KeyF'].includes(key))keys.add(key);return}
 music.unlock();keys.add(key);
 const n={KeyQ:1,KeyE:2,KeyR:3,Space:4,Digit1:5}[key];
 if(n){e.preventDefault();use(n,keys.has('KeyF')||!pointer.active)}
 if(key==='KeyF')use(0,true);
});
document.addEventListener('keyup',e=>keys.delete(e.code));
canvas.addEventListener('contextmenu',e=>e.preventDefault());
function track(e){
 pointer.x=e.clientX;pointer.y=e.clientY;pointer.active=true
}
function moveStick(e){
 const dx=e.clientX-stick.ox,dy=e.clientY-stick.oy,d=Math.max(42,Math.hypot(dx,dy));
 stick.x=dx/d;stick.y=dy/d;
 $('joystick').firstElementChild.style.transform=`translate(${stick.x*40}px,${stick.y*40}px)`
}
canvas.addEventListener('pointerdown',e=>{
 if(screenName!=='play')return;
 music.unlock();canvas.setPointerCapture(e.pointerId);
 if(e.pointerType==='touch'&&e.clientX<innerWidth*.45){
  stick.id=e.pointerId;stick.ox=e.clientX;stick.oy=e.clientY;
  Object.assign($('joystick').style,{display:'block',left:e.clientX-55+'px',top:e.clientY-55+'px'});moveStick(e);return
 }
 track(e);
 if(run.town&&e.button===0&&realm.inspect())return;
 if(e.button===2||run.town&&e.button===0){moveToGround();return}
 if(e.button===0){castPointer=e.pointerId;attackMode='aim';use(0)}
});
canvas.addEventListener('pointermove',e=>{
 if(screenName!=='play')return;
 if(stick.id===e.pointerId){moveStick(e);return}
 track(e);
 if(e.buttons===2)moveToGround()
});
function moveToGround(){
 dest=cursorPoint();
 if(!run.realm)dest.y-=37;
 bound(dest,p)
}
canvas.addEventListener('wheel',e=>{
 if(!run?.realm||screenName!=='play'||e.ctrlKey)return;
 e.preventDefault();realm3d.zoom(e.deltaY);
},{passive:false});
function up(e){
 if(stick.id===e.pointerId){stick.id=null;stick.x=stick.y=0;$('joystick').style.display='none';return}
 if(castPointer===e.pointerId){castPointer=null;attackMode=''}
}
document.addEventListener('pointerup',up);document.addEventListener('pointercancel',up);
$('bar').addEventListener('pointerdown',e=>{
 const b=e.target.closest('[data-skill]');
 if(!b||screenName!=='play')return;
 e.preventDefault();e.stopPropagation();music.unlock();
 const id=Number(b.dataset.skill);if(!id){castPointer=e.pointerId;b.setPointerCapture(e.pointerId);attackMode='auto'}use(id,true)
});
let last=performance.now(),pausedFrame=false;
function frame(stamp){
 const delta=Math.min(.09,Math.max(0,(stamp-last)/1000));last=stamp;now=stamp/1000;
 if(screenName==='play'){
  let left=delta*(slowTime>0?.46:1);slowTime-=delta;
  while(left>.00001&&screenName==='play'){const dt=Math.min(1/60,left);tick(dt);left-=dt}
 }
 const staticScreen=screenName==='pause'||screenName==='reward'||screenName==='defeat';
 if(!pausedFrame||!staticScreen)draw();
 pausedFrame=staticScreen;requestAnimationFrame(frame)
}
window.addEventListener('resize',()=>pausedFrame=false);
resize();home();requestAnimationFrame(frame);
// Decode menu art on demand. The 3D realm never draws the old combat atlases.
Promise.all([images.pilgrim.decode(),images.incised.decode(),realm3d.load()]).then(()=>{
 loaded=true;
 if(queuedStart&&!modal&&(['home','choose'].includes(screenName)))dispatch(queuedStart)
}).catch(err=>{console.error(err);panel('Artwork unavailable','<p>Reopen the complete game file in a current desktop browser.</p>')});

