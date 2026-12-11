"""Validate the two bells at the end of Sunfall Priory in an offline browser."""
from preview import browser, root, sync_playwright
import sys

with sync_playwright() as pw:
    b = (pw.chromium.launch(channel='chrome', headless=True, args=['--disable-gpu'])
         if '--cpu' in sys.argv else browser(pw))
    page = b.new_page(viewport={'width': 1366, 'height': 768}, offline=True)
    errors = []
    page.on('pageerror', lambda e: errors.append(str(e)))
    page.on('pageerror',lambda e: print('Page error',str(e)[:160],flush=True))
    page.on('console',lambda m: print(m.text[:180],flush=True) if m.type=='error' else None)
    page.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    print('Opened arena',flush=True)
    page.wait_for_function('loaded',polling=150,timeout=20000)
    print('Art decoded',flush=True)
    page.evaluate('() => {window.requestAnimationFrame=()=>0}')
    page.wait_for_timeout(120)
    page.evaluate("""()=>{
      window.beginOrun=()=>{
        startWave({wave:2,school:0,tier:1,relics:[2],kills:29,time:32,spent:false});
        const pack=queue.filter(q=>q.keeper);
        if(pack.length!==1||pack[0].kind!==3||queue.filter(q=>q.kind===3&&!q.keeper).length!==1)
          throw Error('Incorrect assignment to Sunfall pack');
        queue=pack;queue[0].t=0;
        for(let i=0;i<180&&!hazards.length;i++)tick(1/60);
        if(hazards[0]?.type!=='toll'||$('boss').hidden||!$('boss').textContent.includes('Orun'))
          throw Error('Missing toll or boss bar');
        return foes[0]
      };
      window.advanceTime=n=>{for(let i=0;i<n;i++)tick(1/60);draw()};
      for(const [first,second,loss] of [[110,110,31],[250,220,26],[330,135,0],[500,490,0],[130,220,57]]){
        const f=beginOrun();
        p.x=f.x+first;p.y=f.y;advanceTime(76);
        if(hazards[0]?.inner!==bell.core)throw Error('Second ring missing');
        p.x=f.x+second;advanceTime(73);
        if(p.max-p.hp!==loss||hazards.length)throw Error('Ring collision '+[first,second,p.max-p.hp,loss]);
      }
      const f=beginOrun();
      advanceTime(76);damage(f,99999,gold);advanceTime(1);
      if(hazards.length||!$('boss').hidden)throw Error('Orun left an active warning');
      startWave({...run,wave:8});advanceTime(115);
      if(!$('boss').textContent.includes('Vaelora')||$('boss').classList.contains('keeper'))
        throw Error('Dragon health bar did not reset');
      const z=beginOrun();p.x=z.x+222;p.y=z.y+100;
      advanceTime(47)
    }""")
    page.wait_for_timeout(700)
    page.screenshot(path=str(root/'Previews'/'23 Orun.jpg'),quality=92)
    page.evaluate('advanceTime(62)')
    page.screenshot(path=str(root/'Previews'/'24 Second bell.jpg'),quality=92)
    page.keyboard.down('a')
    page.evaluate('advanceTime(32)')
    page.keyboard.up('a')
    page.evaluate('advanceTime(14)')
    assert page.evaluate('p.hp===p.max && !hazards.length'), 'Could not walk into the safe center'
    assert not errors, errors
    print('Pack, both hit areas, safe center, keyboard escape, defeat cleanup and Vaelora HUD passed',flush=True)
    b.close()
