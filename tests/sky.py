"""Track actual painted wing pixels with the mage moving throughout Dragonsong."""
from preview import browser, root, sync_playwright
import sys

with sync_playwright() as pw:
    b=browser(pw)
    pg=b.new_page(viewport={'width':1366,'height':768},offline=True)
    errors=[]
    pg.on('pageerror',lambda e:errors.append(str(e)))
    pg.goto((root/(sys.argv[1] if len(sys.argv)>1 else 'Aetheria.html')).as_uri())
    pg.wait_for_function('loaded',polling=100)
    pg.evaluate("()=>{window.originalFrame=window.requestAnimationFrame;window.requestAnimationFrame=()=>0}")
    pg.wait_for_timeout(180)
    pg.evaluate("""()=>{
      const asset=sprites.bank.a,w=asset.width,h=asset.height;
      const pixels=asset.getContext('2d').getImageData(0,0,w,h).data;
      const extent=[];
      for(let x=0;x<w;x++){
        let top=h,base=-1;
        for(let y=0;y<h;y++)if(pixels[4*(y*w+x)+3]>48){top=Math.min(y,top);base=y}
        if(base>=0)extent.push([x/w,top/h,(base+1)/h]);
      }
      window.startCross=(wave,down,motion=true)=>{
        startWave({wave,tier:1,school:0,kills:0,time:0,spent:false,relics:[]});
        queue=[];ann=hints=-1;prefs.motion=motion;
        p.x=wave===0?859:wave===6?842:747;p.y=down?218:814;bound(p);p.charge=100;
        dragon.x=p.x-147;dragon.y=p.y-74;
        const f=spawn(wave===8?5:3,930,497);f.spawn=0;f.freeze=9;
        particles=[];effects=[];
        return f
      };
      window.crossCases=()=>{
        resize();
        const old=ctx.drawImage;
        let top=Infinity,bottom=Infinity,draws=0,fire=0;
        // Only measure the transformed silhouette that actually crosses the screen.
        ctx.drawImage=function(img,x,y,W,H){
          if(img===sprites.flame&&dragon.flight?.stage==='pass'){
            const expected=((dragon.x+dragon.face*165)*view.s+view.ox)*view.ratio;
            if(Math.abs(ctx.getTransform().e-expected)>.01)throw Error('Jaw left the hit front');
            fire++
          }
          if(img!==asset&&img!==sprites.crossing.a)return;
          const m=ctx.getTransform();
          for(const [u,hi,lo] of extent){
            const X=x+W*u,Y=y+H*hi,Z=y+H*lo;
            const a=m.a*X+m.e,b=m.b*X+m.f;
            if(a+m.c*Y>=0&&a+m.c*Y<canvas.width){
              top=Math.min(top,(b+m.d*Y)/view.ratio);draws++
            }
            if(a+m.c*Z>=0&&a+m.c*Z<canvas.width)
              bottom=Math.min(bottom,(canvas.height-b-m.d*Z)/view.ratio)
          }
        };
        let runs=0,failures=0,worst=Infinity,which='';
        try{
          for(const wave of [0,3,6,8])for(const down of [false,true])for(const dodge of [false,true])for(const fps of [60,144]){
            const f=startCross(wave,down,fps===60),startY=p.y;
            use(3,true);keys.add(down?'KeyS':'KeyW');
            top=bottom=Infinity;draws=fire=0;
            for(let j=0;j<3*fps+1;j++){
              if(dodge&&j===Math.floor(fps*.73))use(4,true);
              tick(1/fps);
              if(dragon.flight?.stage==='pass'){
                camera();ctx.save();ctx.translate(view.ox,view.oy);ctx.scale(view.s,view.s);
                drawDragon();ctx.restore()
              }
            }
            if(!draws||fire<fps||!Number.isFinite(top+bottom)||Math.abs(startY-p.y)<520||dragon.flight)
              throw Error('Incomplete crossing '+[wave,fps,down,draws,startY,p.y]);
            if(Math.abs(f.max-f.hp-Math.round((wave===8?485:258)*(1+wave*.085)))>1e-6)
              throw Error('Damage changed');
            const edge=Math.min(top,bottom);
            if(edge<worst){worst=edge;which=[wave,down?'down':'up',dodge?'dash':'walk',fps]}
            if(edge<12)failures++;
            runs++
          }
        }finally{ctx.drawImage=old}
        return {runs,failures,worst:Math.round(worst),which}
      };
    }""")
    bad=0
    for w,h in [(1366,768),(1920,1080),(844,390),(2560,1080),(390,844),(1024,768)]:
        pg.set_viewport_size({'width':w,'height':h})
        result=pg.evaluate("crossCases()")
        print(w,h,result,flush=True)
        bad+=result['failures']
    for w,h,wave,key,end,label in [
        (1366,768,3,'s',94,'51 Low bank'),
        (844,390,8,'w',70,'52 The high pass'),
        (2560,1080,6,'s',98,'53 The long court')
    ]:
        pg.set_viewport_size({'width':w,'height':h})
        pg.evaluate("([wave,down])=>{resize();startCross(wave,down);window.widthSteps=n=>{for(let j=0;j<n;j++)tick(1/60);draw()}}",[wave,key=='s'])
        pg.keyboard.press('r')
        pg.keyboard.down(key)
        pg.evaluate('widthSteps(46)')
        pg.keyboard.press('Space')
        pg.evaluate('n=>widthSteps(n-46)',end)
        pg.keyboard.up(key)
        assert pg.evaluate("dragon.flight?.stage==='pass'&&p.cd[4]>0")
        pg.wait_for_function("['hint','banner'].every(id=>Number(getComputedStyle($(id)).opacity)===0)",polling=100)
        if w==844:
            opacity=pg.evaluate("""()=>{
              const source=sprites.bank.a,layer=sprites.crossing.a;
              const data=source.getContext('2d').getImageData(0,0,source.width,source.height).data;
              const faded=layer.getContext('2d').getImageData(0,0,layer.width,layer.height).data;
              let reveal=0,intact=0;
              for(let i=3;i<data.length;i+=4){
                if(data[i]>225&&faded[i]<100)reveal++;
                if(data[i]>225&&faded[i]===data[i])intact++
              }
              return {reveal,intact}
            }""")
            assert opacity['reveal']>350 and opacity['intact']>12000,opacity
        pg.screenshot(path=str(root/'Previews'/(label+'.jpg')),quality=94)
    # Resume the real animation loop, then use the keyboard for a moving run.
    pg.set_viewport_size({'width':1366,'height':768})
    pg.evaluate("""()=>{
      resize();window.liveFoe=startCross(3,true);
      window.requestAnimationFrame=window.originalFrame;last=performance.now();
      window.liveTimes=[];let prev=0;
      function sample(stamp){
        if(dragon.flight?.stage==='pass'){
          if(prev)liveTimes.push(stamp-prev);
          prev=stamp
        }
        if(age<5)requestAnimationFrame(sample)
      }
      requestAnimationFrame(frame);requestAnimationFrame(sample)
    }""")
    pg.keyboard.down('s')
    pg.keyboard.press('r')
    pg.wait_for_function('dragon.flight?.time>.58',polling=50)
    pg.keyboard.press('Space')
    pg.wait_for_function('!dragon.flight&&p.y>780',polling=50)
    pg.keyboard.up('s')
    live=pg.evaluate("""()=>{
      const vals=liveTimes.sort((a,b)=>a-b);
      return {loss:Math.round(liveFoe.max-liveFoe.hp),frames:vals.length,
        median:vals[Math.floor(vals.length*.5)],p95:vals[Math.floor(vals.length*.95)],max:vals.at(-1)}
    }""")
    assert live['loss']==324 and live['frames']>0,live
    print('Live crossing',live,flush=True)
    assert not errors,errors
    assert bad==0,bad
    b.close()
