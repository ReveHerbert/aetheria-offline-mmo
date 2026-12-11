"""Verify the Frozen Mere's final pack and walk the opening in both directions."""
from preview import browser, root, sync_playwright
import sys

with sync_playwright() as pw:
    b=browser(pw)
    page=b.new_page(viewport={'width':1366,'height':768},offline=True)
    errors=[]
    page.on('pageerror',lambda err:errors.append(str(err)))
    page.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    page.wait_for_function('loaded',polling=100)
    page.evaluate("()=>{window.requestAnimationFrame=()=>0}")
    page.wait_for_timeout(120)
    result=page.evaluate("""()=>{
      let seed=16341;
      Math.random=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
      window.testMere=(x=793,y=554,late=false)=>{
        startWave({wave:5,tier:1,school:2,relics:[2,0],kills:61,time:71,spent:false});
        p.x=x;p.y=y;bound(p);dragon.cd=20;
        const bosses=queue.filter(q=>q.sovereign);
        if(bosses.length!==1||bosses[0].kind!==4||queue.filter(q=>q.kind===4&&!q.sovereign).length!==1)
          throw Error('Bad pack');
        queue=bosses;queue[0].t=0;tick(1/60);
        const king=foes[0];
        if(late)king.hp=king.max*.42;
        for(let i=0;i<180&&!hazards.length;i++)tick(1/60);
        const tide=hazards[0];
        if(tide?.type!=='tide'||!$('boss').classList.contains('sovereign')||!$('boss').textContent.includes('Gilded King'))
          throw Error('Missing king or tide');
        if(tide.dir!==(y>=H/2?1:-1)||Math.abs(tide.x-p.x)>229||Math.abs(tide.x-p.x)<=tide.gap)
          throw Error('Unreachable or trivial opening');
        return tide
      };
      window.mereSteps=n=>{for(let i=0;i<n;i++)tick(1/60);draw()};
      let trials=0;
      for(const x of [175,793,1390])for(const y of [218,814])for(const late of [false,true]){
        for(const mode of ['stand','edge','outside','walk']){
          const h=testMere(x,y,late),side=Math.sign(h.x-p.x);
          if(late&&!(h.travel<1.38&&h.gap<119))throw Error('Second phase missing');
          if(mode==='edge'||mode==='outside'){
            // Set up the desired exact x on walkable ice. At the north bank
            // the old y can put this point inside the wall and cause a slide.
            p.x=h.x-side*(h.gap+(mode==='outside'?1:0));
            p.y=clamp(p.y,530-.46*p.x,1322-.54*p.x);
            const position=p.x;
            bound(p);
            if(p.x!==position)throw Error('Shifted tide collision fixture');
          }
          if(mode==='walk')keys.add(side===1?'KeyD':'KeyA');
          for(let i=0;i<157;i++){if(i===48)keys.clear();tick(1/60)}
          const loss=mode==='walk'||mode==='edge'?0:33;
          if(p.max-p.hp!==loss||hazards.length)throw Error(JSON.stringify({x,y,late,mode,loss,hp:p.hp}));
          trials++
        }
      }
      const canceled=testMere();damage(canceled.owner,10000,gold);tick(1/60);
      if(hazards.length||!$('boss').hidden)throw Error('Stale tide');
      const h=testMere();
      for(let i=0;i<210;i++)tick(1/60);
      if(!shots.some(s=>s.kind==='orb'))throw Error('Missing alternating spell');
      startWave({...run,wave:8});mereSteps(120);
      if(!$('boss').textContent.includes('Vaelora')||$('boss').classList.contains('sovereign'))throw Error('Stale HUD');
      testMere();mereSteps(92);return trials
    }""")
    print('Tide collision trials',result,flush=True)
    page.wait_for_timeout(520)
    page.screenshot(path=str(root/'Previews'/'28 The Gilded King.jpg'),quality=92)
    page.evaluate("()=>{testMere();mereSteps(20)}")
    page.keyboard.down('a')
    page.evaluate('mereSteps(48)')
    page.keyboard.up('a')
    page.evaluate('mereSteps(43)')
    page.wait_for_timeout(510)
    page.screenshot(path=str(root/'Previews'/'29 Winter tide.jpg'),quality=92)
    page.evaluate('mereSteps(45)')
    assert page.evaluate('p.hp===p.max'), 'Walk through opening failed'
    page.set_viewport_size({'width':390,'height':844})
    page.evaluate("()=>{resize();prefs.motion=false;testMere(735,403,true);mereSteps(94)}")
    page.wait_for_timeout(530)
    page.screenshot(path=str(root/'work'/'mere-portrait.jpg'),quality=92)
    page.evaluate("()=>{testMere(735,403,true);mereSteps(58)}")
    page.keyboard.down('a')
    page.evaluate('mereSteps(47)')
    page.keyboard.up('a')
    page.evaluate('mereSteps(31)')
    assert page.evaluate('p.hp===p.max && !hazards.length'), 'Portrait return tide hit inside the safe path'
    assert not errors,errors
    print('Both shores, both phases, exact edges, cleanup, alternating spells, keyboard escape and HUD passed')
    b.close()
