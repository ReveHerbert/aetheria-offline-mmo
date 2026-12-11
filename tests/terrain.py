"""Check the painted inclines, actual right-click routing and the mage's gait."""
from preview import browser, root, sync_playwright
import sys

with sync_playwright() as pw:
    b=browser(pw)
    pg=b.new_page(viewport={'width':1366,'height':768},offline=True)
    errors=[]
    pg.on('pageerror',lambda e:errors.append(str(e)))
    pg.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    pg.wait_for_function('loaded',polling=100)
    pg.evaluate("()=>{window.requestAnimationFrame=()=>0}")
    pg.wait_for_timeout(180)
    results=pg.evaluate("""()=>{
      let seed=54496;
      Math.random=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
      window.walkScene=(wave,x=793,y=554)=>{
        startWave({wave,tier:1,school:0,kills:0,time:0,spent:false,relics:[]});
        p.x=x;p.y=y;bound(p);prefs.motion=true;
        ann=hints=0;dragon.x=x-144;dragon.y=y-83;camera()
      };
      window.streetFrames=n=>{for(let j=0;j<n;j++)tick(1/60);draw()};
      const near=(a,b,name)=>{if(Math.abs(a-b)>1e-6||!isFinite(a+b))throw Error(name+' '+a+' '+b)};
      let trials=0;
      // Each test starts exactly on a sloped edge, moving into the stone.
      for(const fps of [60,144])for(const [wave,x,m,b,key] of [
        [0,550,-.47,626,'KeyW'],[0,1100,-.64,1359,'KeyS'],
        [3,400,-.46,530,'KeyW'],[3,1240,-.54,1322,'KeyS'],
        [6,1180,.39,-181,'KeyW'],[6,312,.6,558,'KeyS']
      ]){
        walkScene(wave,x,m*x+b);keys.add(key);
        for(let j=0;j<fps/2;j++){
          const old={x:p.x,y:p.y};updateMage(1/fps);
          if(dist(old,p)>254/fps+1e-6)throw Error('Accelerated along wall');
          near(p.y,m*p.x+b,'Wall contact')
        }
        near(p.x-x,(key==='KeyW'?-127:127)*m/(1+m*m),'Tangent');
        if(!(p.walk>0))throw Error('Sliding with stationary feet');
        trials++
      }
      const runs=[];
      for(const fps of [60,90,144,240]){
        walkScene(0);keys.add('KeyD');use(4);keys.clear();
        while(p.dash>0)updateMage(1/fps);
        near(p.x-793,210.8,'Travel');near(p.y,554,'Dash drift');
        const count=effects.filter(e=>e.type==='echo').length;
        near(count,11,'Dash echo count');
        walkScene(3);keys.add('KeyD');use(4);
        for(let i=0;i<fps;i++)updateMage(1/fps);
        near(p.x-793,210.8+287*.83,'After dash');
        near(p.walk,.83*4.1,'Stride');
        near(effects.filter(e=>e.type==='step').length,3,'Contact count');
        runs.push([fps,+p.x.toFixed(2),count])
      }
      walkScene(0,1200,218);keys.add('KeyW');
      for(let i=0;i<90;i++)updateMage(1/60);
      if(p.walk||p.vx||p.vy||effects.length)throw Error('Footsteps into wall');
      use(4);for(let i=0;i<20;i++)updateMage(1/60);
      if(effects.some(e=>e.type==='echo'||e.type==='step'))throw Error('Wake on wall');
      walkScene(6);prefs.motion=false;keys.add('KeyD');use(4);
      for(let i=0;i<60;i++)updateMage(1/60);
      if(effects.some(e=>e.type==='echo'||e.type==='step'))throw Error('Reduced motion');
      walkScene(0);draw();
      return {trials,runs}
    }""")
    print('Wall slides and dash rates',results,flush=True)
    for wave in [0,3,6]:
        pg.evaluate("(wave)=>{walkScene(wave);draw()}",wave)
        pg.mouse.click(310,103,button='right')
        route=pg.evaluate("""()=>{
          if(!dest)throw Error('Missed click');
          const start={x:p.x,y:p.y},end={...dest},len=dist(start,end);
          if(end.y<218||end.y>814)throw Error('Off road');
          for(let i=0;i<200&&dest;i++){
            updateMage(1/60);
            if(Math.abs((p.x-start.x)*(end.y-start.y)-(p.y-start.y)*(end.x-start.x))/len>1e-5)
              throw Error('Curved approach')
          }
          updateMage(1/60);
          if(dest||dist(p,end)>1e-6||p.walk)throw Error('Stuck destination');
          return [p.x,p.y]
        }""")
        print('Click, arrival and idle',wave,route,flush=True)
    pg.evaluate("()=>{walkScene(0,512,390);streetFrames(1)}")
    pg.keyboard.down('w')
    pg.evaluate('streetFrames(49)')
    pg.keyboard.up('w')
    assert pg.evaluate('p.walk>0 && effects.some(e=>e.type==="step") && Math.abs(p.y-(626-.47*p.x))<1e-6')
    pg.wait_for_timeout(580)
    pg.screenshot(path=str(root/'Previews'/'38 Wet stone.jpg'),quality=95)
    pg.evaluate("()=>{walkScene(3,835,622);streetFrames(56)}")
    pg.mouse.click(237,376,button='right')
    pg.evaluate('streetFrames(40)')
    assert pg.evaluate('!!dest && effects.some(e=>e.type==="step")')
    pg.wait_for_timeout(580)
    pg.screenshot(path=str(root/'Previews'/'39 Black ice.jpg'),quality=95)
    pg.keyboard.down('d')
    pg.evaluate('streetFrames(1)')
    pg.keyboard.up('d')
    assert pg.evaluate('dest===null && p.vx>0'), 'Keyboard did not interrupt path'
    pg.evaluate("()=>{walkScene(6);streetFrames(1)}")
    pg.keyboard.down('d')
    pg.keyboard.press('Space')
    pg.keyboard.up('d')
    pg.evaluate('streetFrames(9)')
    pg.wait_for_timeout(580)
    pg.screenshot(path=str(root/'Previews'/'40 Frost wake.jpg'),quality=95)
    pg.evaluate('streetFrames(30)')
    assert pg.evaluate("effects.every(e=>e.type!=='echo'&&e.type!=='step')"), 'Stale marks'
    assert not errors,errors
    b.close()
    print('Mouse, keyboard, wall stop, reduced motion, footprints and frost wake passed')
