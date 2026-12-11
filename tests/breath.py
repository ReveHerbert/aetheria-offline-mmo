"""Verify Vaelora's ground warning, single strike, anchored plume and recovery."""
from preview import browser, root, sync_playwright
import sys

with sync_playwright() as pw:
    b=browser(pw)
    pg=b.new_page(viewport={'width':1366,'height':768},offline=True)
    errors=[]
    pg.on('pageerror',lambda err:errors.append(str(err)))
    pg.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    pg.wait_for_function('loaded',polling=120)
    pg.evaluate("()=>{window.requestAnimationFrame=()=>0}")
    pg.wait_for_timeout(170)
    def shot(label):
        pg.wait_for_function("['hint','banner'].every(id=>Number(getComputedStyle($(id)).opacity)===0)",polling=85)
        pg.wait_for_timeout(190)
        pg.screenshot(path=str(root/'Previews'/(label+'.jpg')),quality=95)
    checks=pg.evaluate("""()=>{
      let seed=69981;
      Math.random=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
      window.prepareCast=(x=793,y=539,t=0,d=245,motion=true)=>{
        startWave({wave:8,school:0,kills:96,spent:false,time:125,relics:[],tier:1});
        queue=[];ann=hints=-1;prefs.motion=motion;
        const f=spawn(5,x,y);f.spawn=0;f.cycle=2;f.speed=0;
        Object.assign(p,at(f,t,d));bound(p);face(f,p);
        dragon.x=p.x-146;dragon.y=p.y-89;dragon.cd=12;
        particles=[];effects=[];enemyAttack(f);camera();
        if(hazards.length!==1||hazards[0].type!=='breath')throw Error('Bad cycle');
        return hazards[0]
      };
      window.strides=n=>{for(let j=0;j<n;j++)tick(1/60);draw()};
      let hits=0,pixels=0;
      for(let i=0;i<16;i++){
        const theta=i*TA/16;
        const h=prepareCast(793,539,theta);
        if(Math.abs(h.ux-Math.cos(theta))>1e-7||Math.abs(h.uy-Math.sin(theta))>1e-7)
          throw Error('Bad angle');
        const local=(a,b)=>({x:h.x+h.ux*a-h.uy*b,y:h.y+h.uy*a+h.ux*b});
        for(const [a,b,expected] of [
          [-26,0,false],[-25,0,false],[-24,0,true],[0,0,true],[213,0,true],
          [213,89,true],[213,90,false],[213,91,false],[213,-89,true],[213,-90,false],
          [213,-91,false],[1180,-89,true],[1180,-91,false]
        ]){
          const z=local(a,b);
          if(dragonBreath.contains(h,z)!==expected)throw Error('Boundary '+[i,a,b]);
          if(a>300)continue;
          Object.assign(p,z,{immune:0,hp:p.max});hazards=[{...h}];effects=[];
          updateSpells(1.139);
          if(p.hp!==p.max||!hazards.length)throw Error('Early strike');
          updateSpells(.002);
          if(p.max-p.hp!==(expected?48:0)||hazards.length)throw Error('Damage '+[i,a,b,p.max-p.hp]);
          if(effects.filter(e=>e.type==='hoarfrost').length!==1||effects.some(e=>e.type==='nova'))
            throw Error('Missing or repeated crest');
          p.immune=0;updateSpells(.08);
          if(p.max-p.hp!==(expected?48:0))throw Error('Lingering damage');
          hits++
        }
        for(const motion of [true,false]){
          prefs.motion=motion;
          const q=motion?.36:.79;
          ctx.save();ctx.resetTransform();ctx.fillStyle='#203250';ctx.fillRect(0,0,1366,768);
          drawHazard({...h,life:h.max*(1-q)});ctx.restore();
          const data=ctx.getImageData(480,226,626,626).data;
          function expect(a,b,match,range=2){
            const point=local(a,b),x=Math.floor(point.x)-480,y=Math.floor(point.y)-226;
            for(let Y=y-range;Y<=y+range;Y++)for(let X=x-range;X<=x+range;X++){
              const n=(Y*626+X)*4;
              if(match(data[n],data[n+1],data[n+2])){pixels++;return}
            }
            throw Error('Rendered boundary '+[i,motion,a,b])
          }
          const edge=(r,g,b)=>r>=132&&r-b>45;
          const clear=(r,g,b)=>r===32&&g===50&&b===80;
          for(const side of [-1,1]){
            expect(187,side*90,edge);expect(187,side*100,clear,0);
            expect(187,side*q*90,(r,g,b)=>b>147&&g>139&&r>110)
          }
          expect(-25,0,edge);expect(-35,0,clear,0)
        }
      }
      for(const fps of [60,144]){
        const h=prepareCast(),boss=foes[0];p.immune=1.45;
        for(let j=0;j<fps*1.19;j++)tick(1/fps);
        if(p.hp!==p.max||hazards.length||dragonBreath.pose(boss)?.drawing!==false)
          throw Error('Invulnerability or exhale '+fps);
        for(let j=0;j<fps*1.69;j++)tick(1/fps);
        if(effects.some(e=>e.type==='hoarfrost')||dragonBreath.pose(boss))throw Error('Stale plume')
      }
      const h=prepareCast(),boss=foes[0];boss.phase=2;boss.hp=1;
      circle(boss,140,.001,'star',20,gold);
      hazards.reverse();h.life=.001;updateSpells(.002);
      if(!boss.dead||p.hp!==p.max||hazards.length||effects.some(e=>e.type==='hoarfrost'))
        throw Error('Stale cast on victory');
      return {hits,pixels}
    }""")
    print('Breath checks',checks,flush=True)
    pg.evaluate('()=>{prepareCast(1006,474,Math.PI-.43,276);strides(36)}')
    shot('45 Inhalation')
    pg.keyboard.down('w')
    pg.evaluate('strides(30)')
    pg.keyboard.up('w')
    pg.evaluate('strides(11)')
    assert pg.evaluate("p.hp===p.max && !hazards.length && effects.some(e=>e.type==='hoarfrost')")
    shot('46 White fire')
    pg.evaluate('strides(31)')
    shot('47 After the storm')
    pg.evaluate('()=>{prepareCast(490,512,.18,280);strides(79)}')
    assert pg.evaluate("p.hp===p.max-48 && dragonBreath.pose(foes[0]).dir===1")
    shot('48 Crown of winter')
    pg.evaluate('()=>{prepareCast(789,711,-1.72,268);strides(78)}')
    shot('49 North wind')
    pg.set_viewport_size({'width':390,'height':844})
    pg.evaluate('()=>{resize();prepareCast(806,409,1.62,259,false);strides(43)}')
    shot('50 Winter crossing')
    pg.keyboard.down('d')
    pg.evaluate('strides(33)')
    pg.keyboard.up('d')
    assert pg.evaluate("p.hp===p.max && !hazards.length && kick===0")
    assert not errors,errors
    print('Damage, immunity, cleanup, victory, desktop and portrait keyboard escapes passed')
    b.close()
