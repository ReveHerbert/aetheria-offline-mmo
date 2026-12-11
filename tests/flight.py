"""Exercise Dragonsong across the field and capture the pass in the offline build."""
from preview import browser, root, sync_playwright
import sys

with sync_playwright() as pw:
    b = browser(pw)
    page = b.new_page(viewport={'width': 1366, 'height': 768}, offline=True)
    errors = []
    page.on('pageerror', lambda err: errors.append(str(err)))
    page.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    page.wait_for_function('loaded')
    page.evaluate("() => {window.requestAnimationFrame=()=>0}")
    page.wait_for_timeout(120)
    results = page.evaluate("""() => {
      const runs=[];
      for(const wave of [0,3,6])for(const fps of [60,144])for(const y of [218,814])for(const x of [262,1324]){
        startWave({wave,school:0,tier:1,relics:[],kills:0,time:0,spent:false});
        queue=[];prefs.motion=fps===60;
        p.x=x;p.y=y;bound(p);p.charge=100;
        const dir=p.x<W/2?1:-1;
        Object.assign(dragon,{x:p.x+dir*149,y:Math.max(248,p.y-76),follow:-dir});
        const enemies=[spawn(3,201,380),spawn(3,793,610),spawn(3,1385,470)];
        for(const f of enemies){f.freeze=10;f.spawn=0}
        const path=new Set(),hits=[];
        use(3,true);
        let fastest=0,bounds=Infinity,loss=null;
        for(let j=0;j<3*fps+2;j++){
          if(j===Math.round(fps*2.4)){
            keys.add(dir===1?'KeyD':'KeyA');use(4,true)
          }
          const old={...dragon};tick(1/fps);
          fastest=Math.max(fastest,dist(old,dragon)*fps);
          for(const f of enemies)if(f.hp<f.max&&!hits.includes(f.id))hits.push(f.id);
          const a=dragon.flight;
          if(a)path.add(a.stage);
          // Snapshot the pass before Aurel resumes ordinary attacks at close range.
          if(a?.stage==='return'&&!loss)loss=enemies.map(f=>f.max-f.hp);
          if(a?.stage==='pass'&&dragon.x>190&&dragon.x<W-190){
            camera();
            const top=(dragon.y-440)*view.s+view.oy;
            const bottom=innerHeight-(dragon.y+12)*view.s-view.oy;
            bounds=Math.min(bounds,top,bottom)
          }
          if(j%20===0)draw()
        }
        if([...path].join()!=='launch,pass,return'||fastest>5400||bounds<16)
          throw Error(JSON.stringify({path:[...path],fastest,bounds}));
        const expected=[258,324,390][wave/3];
        if(!loss||loss.some(n=>Math.abs(n-expected)>1e-6)||hits.length!==3||hits[0]!==enemies[dir===1?0:2].id)
          throw Error('Incorrect damage or sweep order '+JSON.stringify({wave,fps,x,y,hits,loss}));
        if(dragon.flight||p.cd[3]>0||dist(p,dragon)>235||dragon.cast<=0)
          throw Error('Aurel did not resume following and casting');
        runs.push({wave,fps,x,y,clearance:Math.round(bounds)})
      }
      return runs
    }""")
    print(len(results),'flight cases, minimum clearance',min(row['clearance'] for row in results),flush=True)
    page.evaluate("""() => {
        let seed=21923;
        Math.random=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
        startWave({wave:6,school:1,tier:1,relics:[1,2,3],kills:73,time:86,spent:false});
        queue=[];prefs.motion=true;
        p.x=487;p.y=713;p.charge=100;
        spawn(3,314,530);spawn(4,1030,706);spawn(1,1300,415);spawn(2,959,406);
        for(let i=0;i<95;i++)tick(1/60);
        draw()
    }""")
    page.keyboard.press('r')
    page.evaluate("""() => {
        if(!dragon.flight)throw Error('R did not start Dragonsong');
        for(let i=0;i<77;i++)tick(1/60);
        draw()
    }""")
    page.wait_for_function("""['hint','banner'].every(id=>Number(getComputedStyle($(id)).opacity)===0)""")
    page.screenshot(path=str(root/'Previews'/'22 Dragonsong.jpg'), quality=92)
    assert not errors, errors
    print('Launch, sweep, damage, moving return and resumed casting passed without page errors')
    b.close()
