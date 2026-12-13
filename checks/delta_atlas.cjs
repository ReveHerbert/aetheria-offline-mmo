// Pass the staged guide and the independent Godot export to Node with Playwright.
const {chromium}=require('playwright');
const {readFileSync}=require('node:fs');
const {pathToFileURL}=require('node:url');
const assert=require('node:assert/strict');

async function check(browser,guide,file){
 const url=pathToFileURL(guide).href;
 const expected=JSON.parse(readFileSync(file,'utf8'));
 const issues=[];
 const ctx=await browser.newContext({offline:true,viewport:{width:1100,height:950}});
 const page=await ctx.newPage();
 page.setDefaultTimeout(4500);
 page.on('pageerror',e=>issues.push(e.message));
 page.on('request',req=>{if(/^https?:/.test(req.url()))issues.push(req.url())});
 page.on('console',e=>{if(e.type()==='error')issues.push(e.text())});
 await page.goto(url);
 await page.locator('nav a[href="#delta"]').click();
 assert.equal(page.url(),url+'#delta');
 const chart=page.locator('#atlas');
 await chart.waitFor();
 const count=await page.evaluate(({pins,routes})=>{
  const get=id=>document.getElementById('delta-'+id);
  const from=get('from'),to=get('to'),out=get('course');
  const bridges=['Même rive','Pont nord','Passerelle nord','Pont central','Passerelle sud','Pont sud'];
  function choose(node,i){node.selectedIndex=i;node.dispatchEvent(new Event('change'))}
  function verify(a,b){
   const [points,distance,bridge]=routes[a+'-'+b];
   const fail=reason=>{throw Error(a+' → '+b+' '+reason)};
   if(from.selectedIndex!==a||to.selectedIndex!==b)fail('selection');
   if(out.innerText.replace(/\s+/g,' ').trim()!==bridges[bridge+1]+' · '+distance+' m')fail('label');
   const lines=document.querySelectorAll('#atlas polyline');
   if(lines.length!==2||Array.from(lines).some(line=>line.getAttribute('points')!==points))fail('route');
   for(const [marker,i] of [['origin',a],['destination',b]]){
    const t=get(marker).transform.baseVal.consolidate().matrix;
    if(Math.hypot(t.e-pins[i][0],t.f-pins[i][1])>.01)fail('location');
   }
  }
  verify(0,4);
  let checked=0;
  for(let a=0;a<18;a++){
   choose(from,a);
   for(let b=0;b<18;b++)if(a!==b){
    choose(to,b);verify(a,b);
    get('swap').click();verify(b,a);
    choose(from,a);verify(a,b);
    choose(to,a);verify(b,a);
    get('swap').click();verify(a,b);
    checked++;
   }
  }
  choose(from,0);choose(to,4);
  return checked;
 },expected);
 assert.equal(count,306);
 const get=id=>page.locator('#delta-'+id);
 const pins=page.locator('#atlas .landmark');
 for(const width of [1100,680,380,320]){
  await page.setViewportSize({width,height:960});
  await page.goto(url+'?width='+width+'#delta');
  await page.evaluate(async()=>{await document.fonts.ready;await document.querySelector('#atlas img').decode()});
  const fit=await chart.evaluate(root=>{
   const img=root.querySelector('img').getBoundingClientRect();
   const svg=root.querySelector('svg').getBoundingClientRect();
   return getComputedStyle(root.querySelector('#delta-help')).float==='none'&&
     img.width===svg.width&&Math.abs(img.height-svg.height)<1&&
     root.getBoundingClientRect().right<=innerWidth&&root.scrollWidth<=root.clientWidth;
  });
  assert(fit,'Map layout at '+width);
  if(process.env.ATLAS_PROOFS)await chart.screenshot({path:process.env.ATLAS_PROOFS+'/map-'+width+'.png'});
  for(let i=0;i<18;i++){
   await pins.nth(i).click();
   assert.equal(await get('to').evaluate(el=>el.selectedIndex),i);
  }
  await get('swap').focus();
  await page.keyboard.press('Enter');
  assert.equal(await get('from').evaluate(el=>el.selectedIndex),17);
 }
 await ctx.close();
 const fallback=await browser.newContext({javaScriptEnabled:false,offline:true});
 const plain=await fallback.newPage();
 await plain.goto(url+'#delta');
 assert.equal(await plain.locator('#atlas img').evaluate(img=>img.naturalWidth),1280);
 assert(await plain.locator('#delta-tools').isHidden());
 assert(await plain.locator('#atlas svg').isHidden());
 await fallback.close();
 assert.deepEqual(issues,[]);
 console.log('Offline atlas OK',count,'routes, 72 clicks, 4 layouts, keyboard and static fallback');
}
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.ATLAS_CHROME,headless:true,
   args:['--disable-gpu','--disable-background-networking','--mute-audio','--disable-extensions','--renderer-process-limit=2']});
 try{await check(browser,process.argv[2],process.argv[3])}
 finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
