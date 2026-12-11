"""Match the rendered warning limits to the combat floor in the offline build."""
from preview import browser, root, sync_playwright
import sys

with sync_playwright() as pw:
    b=browser(pw)
    pg=b.new_page(viewport={'width':1366,'height':768},offline=True)
    errors=[]
    pg.on('pageerror',lambda e:errors.append(str(e)))
    pg.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    pg.wait_for_function('loaded',polling=120)
    pg.evaluate("()=>{window.requestAnimationFrame=()=>0}")
    pg.wait_for_timeout(180)
    def capture(label):
        pg.wait_for_timeout(540)
        pg.screenshot(path=str(root/'Previews'/(label+'.jpg')),quality=95)
    result=pg.evaluate("""()=>{
      let seed=22931;
      Math.random=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
      window.arena=(wave=0,x=790,y=554)=>{
        startWave({wave,school:0,kills:12,tier:1,time:26,spent:false,relics:[]});
        queue=[];p.x=x;p.y=y;bound(p);prefs.motion=true;
        ann=hints=-1;dragon.cd=100;dragon.x=x-167;dragon.y=y-94;camera()
      };
      window.advanceFloor=n=>{for(let j=0;j<n;j++)tick(1/60);draw()};
      window.waiting=(kind,x,y)=>{
        const f=spawn(kind,x,y);f.cd=8;f.spawn=0;f.speed=0;
        particles=[];effects=[];return f
      };
      const cases=[['claw',57],['claw',86],['slam',158],['curse',99],['curse',105],['curse',128],
                   ['toll',190],['toll',438,190]];
      let trials=0,edges=0;
      for(const [type,r,inner=0] of cases){
        const z={x:790,y:550,r,inner,type,enemy:true,n:20,life:1,max:1};
        const probes=[[r-1,0,1],[r,0,0],[r+1,0,0],[0,(r-1)*.79,1],[0,(r+1)*.79,0]];
        if(inner)probes.push([inner-1,0,0],[inner,0,1],[inner+1,0,1]);
        for(const [dx,dy,hit] of probes){
          arena();p.x=z.x+dx;p.y=z.y+dy;
          hazards=[{...z,owner:{dead:false}}];
          updateSpells(.999);
          if(p.hp!==p.max||effects.some(e=>e.type==='imprint'))throw Error('Early strike');
          updateSpells(.002);
          const impression=effects.find(e=>e.type==='imprint');
          if(p.hp!==p.max-hit*20||!impression||impression.strike.r!==r||impression.strike.inner!==inner)
            throw Error('Impact '+[type,r,inner,dx,dy,p.max-p.hp]);
          if(type==='toll'&&!inner){
            if(hazards[0]?.inner!==190||hazards[0]?.r!==438)throw Error('Missing return');
          }else if(hazards.length)throw Error('Spent hazard');
          trials++
        }
        // Sample actual canvas pixels on sixteen rays. Check both moving fronts,
        // the static outer limit, the inner refuge and a margin beyond the hit.
        for(const motion of [false,true])for(const q of [.26,.63,.88]){
          arena();prefs.motion=motion;
          const cx=500,cy=380;
          ctx.save();ctx.setTransform(1,0,0,1,0,0);ctx.fillStyle='#293c52';
          ctx.fillRect(0,0,1000,760);drawHazard({...z,x:cx,y:cy,life:1-q});ctx.restore();
          const px=ctx.getImageData(0,0,1000,760).data;
          for(let i=0;i<16;i++){
            const a=i*TA/16;
            function sample(d,test,name,width=2){
              const x=Math.floor(cx+d*Math.cos(a)),y=Math.floor(cy+d*Math.sin(a)*.79);
              for(let j=y-width;j<=y+width;j++)for(let k=x-width;k<=x+width;k++){
                const o=(j*1000+k)*4;
                if(test(px[o],px[o+1],px[o+2])){edges++;return}
              }
              throw Error('Pixel '+[type,r,inner,motion,q,i,name])
            }
            sample(r,(R,G,B)=>R>=132&&R-B>45,'red limit');
            sample(r+9,(R,G,B)=>R===41&&G===60&&B===82,'clear ground',0);
            sample(inner?r-(r-inner)*q:r*q,(R,G,B)=>R>143&&G>113&&B>95,'timing');
            if(inner)sample(inner,(R,G,B)=>B>170&&B>R+10,'refuge')
          }
        }
      }
      return {trials,edges}
    }""")
    print('Direct impacts and pixel samples',result,flush=True)
    pg.evaluate("""()=>{
      arena(0,760,598);
      const wolf=waiting(2,464,580),raven=waiting(0,1001,491);
      enemyAttack(wolf);
      keys.add('KeyD');advanceFloor(17);keys.clear();
      enemyAttack(raven);advanceFloor(12)
    }""")
    capture('41 Talons')
    pg.evaluate("""()=>{
      arena(8,633,596);
      const queen=waiting(5,1040,495);
      queen.phase=2;queen.hp=queen.max*.28;enemyAttack(queen);
      advanceFloor(46);
      if(hazards.filter(h=>h.type==='curse').length!==5)throw Error('Curse cluster')
    }""")
    capture('42 Five curses')
    pg.evaluate("""()=>{
      arena(3,884,568);const walker=waiting(3,784,507);
      enemyAttack(walker);advanceFloor(14)
    }""")
    pg.keyboard.down('d')
    pg.evaluate('advanceFloor(26)')
    pg.keyboard.up('d')
    pg.evaluate('advanceFloor(31)')
    assert pg.evaluate("p.hp===p.max&&!hazards.length&&effects.some(e=>e.type==='imprint')")
    capture('43 Fractured ice')
    pg.evaluate('advanceFloor(72)')
    assert pg.evaluate("!effects.some(e=>e.type==='imprint')")
    pg.set_viewport_size({'width':390,'height':844})
    pg.evaluate("""()=>{
      resize();arena(2,1018,540);prefs.motion=false;
      const f=spawn(3,793,482,true);f.spawn=0;particles=[];effects=[];
      startToll(f);advanceFloor(99)
    }""")
    capture('44 Pale refuge')
    pg.keyboard.down('a')
    pg.evaluate('advanceFloor(34)')
    pg.keyboard.up('a')
    pg.evaluate('advanceFloor(17)')
    assert pg.evaluate('!hazards.length&&p.hp===p.max')
    assert not errors,errors
    print('Interrupted ground, cleanup, keyboard escape and portrait refuge passed',flush=True)
    b.close()
