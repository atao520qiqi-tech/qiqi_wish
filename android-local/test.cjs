const {chromium}=require(process.argv[2] || 'playwright');
const fs=require('fs'),path=require('path'),assert=require('node:assert/strict');
const local='https://appassets.androidplatform.net';
const remote='https://wish.zhongtao.me';
const testing=process.argv[4]||'mock';
const root=path.resolve(process.argv[5]||'dist');
const orders=[], calls=[], errors=[], pages=[];
let failNext=false, total=0;
// 混合状态和乱序返回的数据，模拟删除旧记录后 id 从 2 跳到 17。
if(testing==='numbering'){
  total=40
  for(const [id,day,status] of [[17,3,'已完成'],[2,2,'待实现'],[1,1,'已完成'],[9,4,'已取消']]){
    const createdAt=new Date(Date.UTC(2025,8,day)).toISOString()
    const game=id===17
    const item={id:game?'game':'bbq',name:game?'陪玩一局游戏':'烧烤拼盘',qty:1,priceLabel:'一起过周末'}
    orders.push({id,status,createdAt,completedAt:status==='已完成'?createdAt:null,items:[item]})
  }
}
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
async function network(route,d) {
  const req=route.request(),u=new URL(req.url()),p=u.pathname,method=req.method();
  if (u.origin===local && (p==='/'||p==='/index.html'||p.startsWith('/static/'))) {
    const file=path.join(root,d,p==='/'?'index.html':p);
    if(!fs.existsSync(file)) {errors.push('missing '+p);return route.abort()}
    return route.fulfill({path:file,headers:{'cache-control':'no-store'}});
  }
  if(u.origin===remote && p.startsWith('/api/')){
    const headers={'access-control-allow-origin':'*','access-control-allow-methods':'GET, POST, PATCH, DELETE, OPTIONS','access-control-allow-headers':'Content-Type'};
    if(method==='OPTIONS')return route.fulfill({status:204,headers});
    if(testing==='live') {
      if(method!=='GET') {errors.push('unexpected write blocked'); return route.abort()}
      const response=await route.fetch({timeout:15000,maxRedirects:0});
      const data=await response.json();
      if(response.status()!==200 || (p==='/api/orders'&&!Array.isArray(data))) errors.push('invalid response '+p);
      calls.push([d,method,p,response.status()]);
      return route.fulfill({response});
    }
    calls.push([d,method,p]);
    let data=null,status=200;
    if (method==='GET' && p==='/api/orders') data=orders;
    if (method==='GET' && p==='/api/stats') data={devDay:103,totalWishes:total};
    if (method==='GET' && p==='/api/item-stats')data={bbq:1};
    if (method==='POST' && p==='/api/orders'){
      await sleep(340);
      if(failNext){failNext=false;return route.fulfill({status:503,headers,json:{error:'测试网络异常'}})}
      const o=req.postDataJSON();
      data={...o,id:++total,status:'待实现',createdAt:new Date().toISOString()};
      orders.unshift(data);
      status=201;
    }
    if (method==='PATCH'){
      const o=orders.find(x=>x.id===Number(p.split('/').pop()));
      await sleep(200);
      data=Object.assign(o,req.postDataJSON());
    }
    if(data===null){errors.push('unhandled '+method+' '+p);return route.abort()}
    return route.fulfill({status,headers,json:data});
  }
  if(p==='/favicon.ico')return route.fulfill({status:204});
  errors.push('other: '+u.origin+p);return route.abort();
}
async function start(browser,d,w=393,h=820){
  const pg=await browser.newPage({viewport:{width:w,height:h},isMobile:true,hasTouch:true,deviceScaleFactor:1,locale:'zh-CN',
    userAgent:'Mozilla/5.0 (Linux; Android 14; Mobile; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/129.0.0.0 Mobile Safari/537.36'});
  pg.setDefaultTimeout(12000);
  pages.push(pg);
  await pg.addInitScript(blockFirst => {
    const original=HTMLMediaElement.prototype.play;
    HTMLMediaElement.prototype.play=function(){
      window.mediaForCheck=this;
      if(blockFirst){
        blockFirst=false;
        return Promise.reject(new DOMException('Requires a tap','NotAllowedError'));
      }
      return original.apply(this,arguments)
    };
  },testing==='audio-blocked');
  pg.on('pageerror',e=>errors.push([d,e.message,e.stack?.split('\n').slice(0,2).join(' ')]));
  pg.on('console',msg=>{if(msg.type()==='error'&&testing!=='live'&&!/503/.test(msg.text()))errors.push(msg.text().slice(0,155))});
  await pg.route('**/*',r=>network(r,d).catch(e=>{errors.push(e.message.slice(0,150));return r.abort().catch(()=>{})}));
  await pg.goto(local+'/',{waitUntil:'domcontentloaded'});
  await pg.locator(d==='uniapp-qiqi'?'.mt-header':'.page-index').waitFor({timeout:40000});
  return pg;
}
const wait=async fn=>{for(let i=0;i<65;i++){if(await fn())return;await sleep(100)}throw Error('Timeout '+fn.toString())};
const tap=(p,s)=>p.locator(s).first().tap();
const contains=async(p,sel,t)=>wait(async()=>(await p.locator(sel).first().textContent({timeout:3000})).includes(t));
const resume=pg=>pg.evaluate(()=>window.dispatchEvent(new Event('wishresume')));
const back=pg=>pg.evaluate(()=>window.wishBack());
const snap=(pg,n)=>testing==='live'?null:pg.screenshot({path:n+'.png'});
(async()=>{
 const browser=await chromium.launch({executablePath:process.argv[3],headless:true,
   args:['--autoplay-policy=no-user-gesture-required']});
 try{
 const a=await start(browser,'uniapp-qiqi');
 const b=(testing==='mock'||testing==='numbering')?await start(browser,'boyfriend-app',360,740):null;
 await wait(()=>calls.length>=(b ? 5 : 3));await sleep(600);
 console.log('GET routes',calls.slice(0,5),'product views',await a.locator('.mt-item').count());
 await snap(a,'wish');if(b)await snap(b,'guard');
 if(testing==='live'){
   await tap(a,'.records')
   await wait(async()=>await a.locator('.o-card,.blank-title').count()>0)
   const labels=await a.locator('.o-footer').evaluateAll(rows=>rows.map(row=>row.firstElementChild.textContent.trim()))
   assert.deepEqual(labels,Array.from({length:labels.length},(_,i)=>'心愿 No.'+(labels.length-i)))
   assert.equal(errors.length,0)
   console.log('PASS read-only, consecutive wish numbers:',labels.length)
   return
 }
 if (testing==='audio' || testing==='audio-blocked') {
   const playing=()=>a.evaluate(()=>!!(window.mediaForCheck && !window.mediaForCheck.paused &&
     !window.mediaForCheck.muted && window.mediaForCheck.currentTime>0))
   const quiet=()=>a.evaluate(()=>!window.mediaForCheck || window.mediaForCheck.paused)
   const pause=()=>a.evaluate(()=>window.dispatchEvent(new Event('wishpause')))
   const reopen=async()=>{
     await a.reload({waitUntil:'domcontentloaded'})
     await a.locator('.mt-header').waitFor()
     await sleep(430)
   }
   if(testing==='audio-blocked'){
     assert(await quiet())
     await tap(a,'.bunny')
     await wait(playing)
     console.log('PASS rejected autoplay recovers on first gesture')
   } else {
     await wait(playing)
     const audio=await a.evaluate(()=>({
       volume:window.mediaForCheck.volume,
       loop:window.mediaForCheck.loop,
       duration:window.mediaForCheck.duration
     }))
     assert.deepEqual(audio,{volume:1,loop:true,duration:16})
     // Verify the packaged music as well as the playback setting. The bundled
     // generator writes 16-bit mono PCM with a standard 44-byte WAV header.
     const wav=fs.readFileSync(path.join(root,'uniapp-qiqi/static/audio/bgm.wav'))
     assert.equal(wav.toString('ascii',36,40),'data')
     assert.equal(wav.readUInt16LE(34),16)
     let peak=0, energy=0
     for(let i=44;i<wav.length;i+=2){
       const sample=wav.readInt16LE(i)/32768
       peak=Math.max(peak,Math.abs(sample))
       energy+=sample*sample
     }
     const rmsDb=10*Math.log10(energy/((wav.length-44)/2))
     assert(rmsDb>=-17 && rmsDb<=-12,'Check BGM level before releasing')
     assert(peak<0.90 && peak>0.80,'Check BGM headroom')
     console.log('PASS BGM peak/RMS in dBFS',(20*Math.log10(peak)).toFixed(2),rmsDb.toFixed(2))
     await pause()
     await wait(quiet)
     await resume(a)
     await wait(playing)
     await tap(a,'.mt-music-btn')
     await wait(quiet)
     await pause()
     await resume(a)
     await sleep(250)
     assert(await quiet())
     await reopen()
     assert(await quiet())
     await tap(a,'.bunny')
     assert(await quiet())
     await tap(a,'.mt-music-btn')
     await wait(playing)
     await reopen()
     await wait(playing)
     console.log('PASS cold start, loop, pause/resume, saved off/on',audio)
   }
   assert.deepEqual(errors,[])
   return
 }
 if(testing==='numbering') {
   await tap(a,'.mt-item .mt-add-btn')
   await tap(a,'.mt-cart-bar-btn')
   await tap(a,'.mt-checkout-btn')
   await contains(a,'.mt-sent-modal','第 5 号心愿')
   assert.equal(orders[0].id,41)
   await tap(a,'.mt-sent-modal')
   await tap(a,'.records')
   await wait(async()=>await a.locator('.o-card').count()===5)
   const labels=()=>a.locator('.o-footer').evaluateAll(rows=>rows.map(row=>row.firstElementChild.textContent.trim()))
   assert.deepEqual(await labels(),[5,4,3,2,1].map(n=>'心愿 No.'+n))
   await contains(a,'.o-card:nth-child(3)','陪玩一局游戏')
   await a.locator('.o-tab').filter({hasText:'已完成'}).tap()
   await wait(async()=>await a.locator('.o-card').count()===2)
   assert.deepEqual(await labels(),['心愿 No.3','心愿 No.1'])
   await tap(a,'.o-card')
   await contains(a,'.o-detail .panel-title','心愿 No.3')
   await back(a)
   await a.locator('.o-tab').filter({hasText:'全部'}).tap()
   await wait(async()=>await a.locator('.o-card').count()===5)
   await a.locator('.o-card').nth(2).scrollIntoViewIfNeeded()
   await sleep(600)
   await snap(a,'order-numbers')
   await b.reload({waitUntil:'domcontentloaded'})
   await contains(b,'.order-id','No.5')
   await tap(b,'.btn-accept')
   await wait(()=>orders[0].status==='已接单')
   assert(calls.some(([,method,p])=>method==='PATCH' && p==='/api/orders/41'))
   await resume(a)
   await contains(a,'.wish-toast','#5 被接收')
   await contains(b,'.accepted-card .order-id','No.5')
   await tap(b,'uni-tabbar .uni-tabbar__item:last-child')
   await contains(b,'.history-id','No.3')
   await a.locator('.o-tab').filter({hasText:'待实现'}).tap()
   await contains(a,'.o-card','心愿 No.2')
   await tap(a,'.o-action-btn.ghost')
   await tap(a,'.confirm-cancel')
   await wait(()=>orders.find(o=>o.id===2).status==='已取消')
   await a.locator('.o-tab').filter({hasText:'已取消'}).tap()
   await wait(async()=>await a.locator('.o-card').count()===2)
   assert.deepEqual(await labels(),['心愿 No.4','心愿 No.2'])
   assert.deepEqual(errors,[])
   console.log('PASS chronological labels, filters, receipt, detail, status toast, both clients and PATCH by original id')
   return
 }
 if (testing==='dates') {
   await tap(a,'.bunny')
   await wait(()=>a.locator('.rabbit-kiss').count())
   await tap(a,'#tab-dates')
   await contains(a,'.mt-item','交换画像')
   await sleep(720)
   await snap(a,'dates')
   for (const place of ['在家','出门']) {
     await a.locator('.place').filter({hasText:place}).first().tap()
     await wait(async()=>await a.locator('.mt-item').count()===10)
     await tap(a,'.date-draw')
     const seen=new Set()
     for(let i=0;i<10;i++){
       await contains(a,'.peek .stub',place)
       const name=await a.locator('.peek .panel-title').textContent()
       assert(!seen.has(name),'repeat before deck exhausted '+name)
       seen.add(name)
       assert((await a.locator('.play-tip').textContent()).length>10)
       if(!i){await sleep(1150);await snap(a,place==='在家'?'indoors':'outdoors')}
       if(i<9)await tap(a,'.peek .soft-button')
     }
     if(place==='在家')assert.equal(await back(a),true)
   }
   assert.equal(orders.length,0)
   await tap(a,'.peek .primary')
   await tap(a,'.basket')
   await wait(()=>a.locator('.draft-row .mini .sticker').isVisible())
   assert.equal(await back(a),true)
   await tap(a,'#tab-fresh')
   await contains(a,'.mt-item','华夫饼')
   await sleep(650)
   await snap(a,'fresh')
   await a.locator('.mt-search-input input').fill('兑换券')
   await wait(async()=>await a.locator('.ticket-title').count()===9)
   await sleep(730)
   await snap(a,'tickets')
   await tap(a,'.mt-item .mt-add-btn')
   await tap(a,'.mt-search-clear')
   await tap(a,'#tab-all')
   await tap(a,'.mt-item .mt-add-btn')
   await tap(a,'.basket')
   await wait(async()=>await a.locator('.draft-row .mini').count()===3)
   await sleep(550)
   await snap(a,'mixed')
   await tap(a,'.mt-checkout-btn')
   await wait(()=>orders.length===1)
   assert.equal(orders[0].items.length,3)
   assert.equal(orders[0].items[1].id,'sorrycoupon')
   assert.equal(orders[0].items[2].id,'bbq')
   await tap(a,'.mt-sent-modal')
   await tap(a,'.records')
   await wait(async()=>await a.locator('.o-card .mini').count()===3)
   assert.deepEqual(errors,[])
   console.log('PASS date decks, tickets, new items, mixed basket, order thumbnails')
   return
 }
 if(testing==='spring') {
   await a.evaluate(()=>document.fonts.ready)
   await sleep(500)
   await snap(a,'hero')
   await tap(a,'.mt-cart-bar-btn')
   await wait(()=>a.locator('.peek').isVisible())
   const random=await a.locator('.peek-copy .panel-title').textContent()
   await tap(a,'.peek .soft-button')
   await wait(async()=>await a.locator('.peek-copy .panel-title').textContent()!==random)
   assert.equal(await back(a),true)
   await tap(a,'.mt-item .favorite')
   await tap(a,'#tab-saved')
   await wait(async()=>await a.locator('.mt-item').count()===1)
   await tap(a,'.picture .catalog-art')
   await sleep(600);await snap(a,'preview');assert.equal(await back(a),true)
   await tap(a,'#tab-all')
   await tap(a,'.mt-item .mt-add-btn')
   await wait(()=>a.locator('.flight').isVisible())
   await a.reload({waitUntil:'domcontentloaded'})
   await a.locator('.mt-header').waitFor()
   await tap(a,'#tab-saved')
   await contains(a,'.mt-item','烧烤拼盘')
   await tap(a,'.effects')
   await wait(()=>a.locator('.shop.quiet').isVisible())
   await tap(a,'.mt-item .mt-add-btn')
   assert.equal(await a.locator('.flight').count(),0)
   await tap(a,'.effects')
   await tap(a,'#tab-all')
   await tap(a,'#tab-c1')
   await contains(a,'.mt-item','甜品')
   await tap(a,'#tab-all')
   const bottom=pg=>pg.evaluate(()=>{
     const el=Array.from(document.querySelectorAll('.shelf .uni-scroll-view')).find(e=>/auto|scroll/.test(getComputedStyle(e).overflowY))
     el.scrollTop=el.scrollHeight
   })
   const expected=210
   for(let i=0;i<Math.ceil(expected/12);i++){
     const start=await a.locator('.mt-item').count()
     if(start===expected)break
     await bottom(a)
     await wait(async()=>await a.locator('.mt-item').count()>start)
   }
   assert.equal(await a.locator('.mt-item').count(),expected)
   await wait(()=>a.evaluate(()=>[...document.querySelectorAll('.mt-item .catalog-art img')].filter(i=>i.complete && i.naturalWidth>0).length===210))
   assert.equal(await a.locator('.art-fallback').count(),0)
   await bottom(a)
   await sleep(370)
   assert(await a.locator('.mt-item').last().evaluate(el=>el.getBoundingClientRect().bottom <= document.querySelector('.dock').getBoundingClientRect().top+2))
   console.log('PASS shuffle, favorites, reduced motion, flight and all 210 items')
   await a.setViewportSize({width:320,height:610})
   await tap(a,'#tab-saved'); await sleep(450); await snap(a,'narrow')
   await tap(a,'.basket');await sleep(450);await snap(a,'drawer')
   await a.setViewportSize({width:320,height:335})
   await a.locator('textarea').fill('周末一起去吧')
   await sleep(470);await snap(a,'keyboard')
   assert(await a.locator('.mt-checkout-btn').evaluate(el=>el.getBoundingClientRect().bottom <= window.innerHeight+1))
   await a.setViewportSize({width:393,height:820})
   await tap(a,'.mt-checkout-btn');await wait(()=>orders.length===1)
   await sleep(800);await snap(a,'receipt')
   await tap(a,'.mt-sent-modal');await tap(a,'.records')
   await contains(a,'.o-card','待实现')
   await sleep(470);await snap(a,'book')
   await tap(a,'.o-action-btn.ghost');await back(a)
   await wait(async()=>!(await a.locator('.cancel-sheet').isVisible()))
   assert.equal(orders[0].status,'待实现')
   assert(await a.locator('.o-header .ink-title').evaluate(el=>{const r=el.getBoundingClientRect();return el.contains(document.elementFromPoint(r.left+20,r.top+20))}))
   console.log('PASS small screen, keyboard, receipt, cancel confirmation')
 } else if(testing==='long') {

 for(let i=0;i<36;i++)orders.unshift({id:i+1,status:'待实现',items:[{name:'甜品',id:'cake',priceLabel:'心愿',qty:1}],createdAt:new Date().toISOString(),note:'留言'+i});
 await resume(a);if(b)await resume(b);
 await tap(a,'.records');
 await contains(a,'.o-card','待实现');
 const scrollInfo=await a.evaluate(()=>{
   const s=Array.from(document.querySelectorAll('.o-list .uni-scroll-view')).find(x=>/auto|scroll/.test(getComputedStyle(x).overflowY));
   const out={height:s.clientHeight,content:s.scrollHeight,top:s.getBoundingClientRect().top,bottom:s.getBoundingClientRect().bottom};
   s.scrollTop=s.scrollHeight;return out;
 });
 console.log('scroll',scrollInfo);
 await sleep(380);
 console.log('last bottom',await a.locator('.o-card').last().evaluate(el=>el.getBoundingClientRect().bottom));
 await snap(a,'scroll');
 assert(scrollInfo.height < scrollInfo.content && scrollInfo.bottom <= 822);
 assert((await a.locator('.o-card').last().evaluate(el=>el.getBoundingClientRect().bottom))<=822);

 } else {
 const plus='.mt-item .mt-add-btn';
 await contains(a,'.mt-item','烧烤拼盘');
 assert.equal(await a.locator('.mt-item').count(),12);
 await wait(()=>a.evaluate(()=>[...document.querySelectorAll('.mt-item uni-image img')].some(i=>i.complete && i.naturalWidth>0)));
 await wait(()=>a.evaluate(()=>window.mediaForCheck && !window.mediaForCheck.paused && window.mediaForCheck.currentTime>0));
 await a.evaluate(()=>window.dispatchEvent(new Event('wishpause')));await wait(()=>a.evaluate(()=>window.mediaForCheck.paused));
 await resume(a);await wait(()=>a.evaluate(()=>!window.mediaForCheck.paused));
 await tap(a,'.mt-music-btn');
 await a.locator('.mt-search-input input').fill('烧烤拼盘');
 await wait(async()=>await a.locator('.mt-item').count()===1);
 await tap(a,plus);await tap(a,plus);
 await contains(a,'.mt-qty-num','2');
 await tap(a,'.mt-item .minus');await contains(a,'.mt-qty-num','1');
 await tap(a,'.mt-cart-bar-btn');
 await a.locator('.mt-drawer textarea').fill('芝麻多一点');
 await snap(a,'basket');
 failNext=true;
 await tap(a,'.mt-checkout-btn');
 await wait(()=>!failNext);await sleep(360);
 assert.equal(orders.length,0);assert.equal(await a.locator('.mt-drawer textarea').inputValue(),'芝麻多一点');
 await a.locator('.mt-checkout-btn').evaluate(el=>{el.click();el.click()});
 await wait(()=>orders.length===1);
 assert.equal(orders[0].items[0].qty,1);assert.equal(orders[0].note,'芝麻多一点');
 assert.equal(calls.filter(x=>x[1]==='POST').length,2);
 console.log('PASS image, audio, search, plus/minus, failed submission, retry and double click');
 await tap(a,'.mt-sent-modal');
 await tap(a,'.mt-search-clear');
 await tap(a,'.records');
 await contains(a,'.o-card','待实现');
 await tap(a,'.o-card');await contains(a,'.o-detail','芝麻多一点');
 await resume(b);await contains(b,'.order-card','芝麻多一点');
 await contains(b,'.order-item-label','吃完记得亲一口');
 await snap(b,'accept');
 await b.locator('.btn-accept').first().evaluate(el=>{el.click();el.click()});
 await wait(()=>orders[0].status==='已接单');await wait(()=>b.locator('.btn-release').isVisible());
 assert.equal(calls.filter(x=>x[1]==='PATCH').length,1);
 await resume(a);await contains(a,'.o-detail','已接单');
 await snap(a,'detail');
 assert.equal(await back(a),true);await wait(async()=>!(await a.locator('.o-detail').isVisible()));
 await tap(b,'.btn-release');await wait(()=>orders[0].status==='待实现');
 await tap(b,'.btn-accept');await wait(()=>orders[0].status==='已接单');
 await tap(b,'.btn-done');await wait(()=>orders[0].status==='已完成');
 await resume(a);await contains(a,'.o-card','已完成');
 await snap(a,'done');
 await tap(b,'uni-tabbar .uni-tabbar__item:last-child');await contains(b,'.history-card','芝麻多一点');
 await contains(b,'.history-card','吃完记得亲一口');await snap(b,'history');
 console.log('PASS accept, no duplicate PATCH, return, re-accept, finish, live detail, history');
 await back(a);await wait(()=>a.locator('.mt-header').isVisible());
 await tap(a,plus);await tap(a,'.mt-cart-bar-btn');await tap(a,'.mt-checkout-btn');
 await wait(()=>orders.length===2);await tap(a,'.mt-sent-modal');
 await tap(a,'.records');await tap(a,'.o-action-btn.ghost');await tap(a,'.confirm-cancel');
 await wait(()=>orders[0].status==='已取消');await contains(a,'.o-card','已取消');
 await snap(a,'cancelled');
 console.log('PASS back and cancel');

 }

 assert.deepEqual(errors,[]);
 console.log('PASS',testing,'requests',calls.length);
 }catch(e){
 console.error(String(e).slice(0,850),testing==='live'?'':e.stack?.split('\n').slice(-4).join('\n'));
 if(testing!=='live')for(const [i,p] of pages.entries())await snap(p,'error-'+i).catch(()=>{});
 process.exitCode=1;
 }finally{
 console.log('errors',JSON.stringify(errors.slice(0,5)).slice(0,800));
 await browser.close();
 }
})().catch(e=>{console.error(e.message);process.exitCode=1})
