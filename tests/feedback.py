"""Check impact totals and the screen-space placement of combat text in the offline game."""
from preview import browser, root, sync_playwright
import sys

with sync_playwright() as pw:
    b=browser(pw)
    page=b.new_page(viewport={'width':1366,'height':768},offline=True)
    errors=[]
    page.on('pageerror',lambda e:errors.append(str(e)))
    page.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    page.wait_for_function('loaded',polling=100)
    page.evaluate("()=>{window.requestAnimationFrame=()=>0}")
    page.wait_for_timeout(130)
    page.evaluate("""()=>{
      const fill=ctx.fillText.bind(ctx);
      window.rects=[];
      ctx.fillText=(value,x,y)=>{
        const m=ctx.measureText(value);
        rects.push({value,left:x-m.width/2-1,right:x+m.width/2+1,
            top:y-m.actualBoundingBoxAscent-1,bottom:y+m.actualBoundingBoxDescent+1});
        fill(value,x,y)
      };
      window.scenario=(motion)=>{
        startWave({wave:2,school:2,tier:1,relics:[2],kills:30,time:36,spent:false});
        queue=[];dragon.cd=100;
        prefs.motion=motion;prefs.damage=true;
        p.x=987;p.y=592;dragon.x=1130;
        window.bossFoe=spawn(3,793,482,true);
        bossFoe.spawn=0;bossFoe.cd=0;
        for(let i=0;i<15;i++)tick(1/60);
        const hp=bossFoe.hp;
        for(const n of [24,13,13])damage(bossFoe,n,white,false,'bolt');
        if(labels.length!==1||labels[0].text!==hp-bossFoe.hp)throw Error('Split bolt total');
        for(let i=0;i<18;i++)tick(1/60);
        damage(bossFoe,24,white,false,'bolt');
        const prev=bossFoe.hp;
        schoolSpell(bossFoe);
        if(labels.length!==3||labels[2].text!==prev-bossFoe.hp)throw Error('Thunderhead total or separate cast');
        for(let i=0;i<9;i++)tick(1/60);
        circle(bossFoe,184,.01,'star',101,'#ffc578');tick(1/60);
        if(!labels.some(l=>l.text==='Shatter 236')||labels.length!==4)throw Error('Shatter feedback missing');
        if(labels.reduce((n,l)=>n+Number(String(l.text).split(' ').at(-1)),0)!==hp-bossFoe.hp)throw Error('Combined damage changed');
        if(!effects.some(e=>e.type==='shatter'&&e.c===colors[run.school]))throw Error('Wrong school color');
        ann=-1;$('banner').style.opacity=0;updateHUD()
      };
      window.inspectFeedback=()=>{
        rects=[];draw();
        const overlaps=(a,b)=>a.left<b.right&&a.right>b.left&&a.top<b.bottom&&a.bottom>b.top;
        for(let i=0;i<rects.length;i++){
          const r=rects[i];
          if(r.left<0||r.right>view.w||r.top<0||r.bottom>view.h)throw Error('Out of bounds '+JSON.stringify(r));
          if(rects.slice(i+1).some(other=>overlaps(r,other)))throw Error('Overlapping text '+JSON.stringify(rects));
          for(const el of hudPieces){
            if(el.id==='banner'||!el.offsetWidth)continue;
            if(overlaps(r,el.getBoundingClientRect()))throw Error('Under '+el.id+JSON.stringify(r))
          }
        }
        if(rects.length!==labels.length)throw Error('Hidden hit '+rects.length+'/'+labels.length);
        return rects.map(r=>[r.value,Math.round(r.left),Math.round(r.top)])
      }
    }""")
    for w,h in [(1366,768),(1920,1080),(844,390),(390,844)]:
        page.set_viewport_size({'width':w,'height':h})
        page.evaluate("motion=>{resize();scenario(motion)}",h!=390)
        page.wait_for_timeout(530)
        print(w,h,page.evaluate("inspectFeedback()"),flush=True)
        if w==1366:
            page.screenshot(path=str(root/'Previews'/'26 Spell impact.jpg'),quality=92)
        page.evaluate("""()=>{
          const initial=inspectFeedback();
          for(let i=0;i<44;i++){
            tick(1/60);const coords=inspectFeedback();
            if(!prefs.motion&&i<13&&JSON.stringify(coords)!==JSON.stringify(initial))
              throw Error('Text moves with reduced motion')
          }
        }""")
    page.evaluate("""()=>{
      labels=[];prefs.damage=false;
      damage(bossFoe,10,gold,true);damage(bossFoe,10,gold,true,'shatter');wound(5);heal(5);
      if(labels.length!==3||labels[0].text!=='Shatter'||labels.some(l=>typeof l.text==='number'))throw Error('Damage preference');
      labels=[];prefs.damage=true;
      const other=spawn(3,860,507);
      damage(other,10,white,false,'bolt');damage(bossFoe,10,white,false,'bolt');
      if(labels.length!==2)throw Error('Different targets merged')
    }""")
    page.set_viewport_size({'width':1366,'height':768})
    page.evaluate("""()=>{
      resize();
      startWave({wave:5,school:0,tier:1,relics:[2,0],kills:52,time:64,spent:false});
      p.x=543;p.y=607;dragon.x=390;dragon.cd=5;queue=[];
      let seed=17772;Math.random=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
      for(const f of [spawn(4,875,565),spawn(3,986,480)]){f.speed=0;f.cd=5}
      for(let i=0;i<125;i++)tick(1/60)
    }""")
    page.keyboard.press('q')
    page.evaluate('()=>{for(let i=0;i<6;i++)tick(1/60)}')
    page.keyboard.press('e')
    page.evaluate('()=>{for(let i=0;i<43;i++)tick(1/60)}')
    page.wait_for_timeout(550)
    page.evaluate("""()=>{
      inspectFeedback();
      if(rects.filter(r=>r.value==='Shatter 288').length!==2)throw Error('Missing Frostbinder combo '+JSON.stringify(rects));
      for(const r of rects)for(const f of foes){
        const x=f.x*view.s+view.ox,y=(f.y-f.h*.77)*view.s+view.oy;
        if(r.left<x+22&&r.right>x-22&&r.top<y+22&&r.bottom>y-22)throw Error('Text over creature')
      }
    }""")
    page.screenshot(path=str(root/'Previews'/'27 Winter shatter.jpg'),quality=92)
    assert not errors,errors
    print('Combat feedback, sizes, motion and preferences passed without page errors',flush=True)
    b.close()
