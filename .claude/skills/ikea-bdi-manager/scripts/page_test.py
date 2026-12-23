"""The whole path of an order on the real pages, with a simulated database. It touches neither Supabase nor deploy/.

Run:  python page_test.py      it needs Google Chrome and `pip install websocket-client`. About one minute.
It copies deploy/ to a temporary folder, opens it in a hidden Chrome and does what a student and an admin do:
the sign-in, the details, the basket, the cap, the confirmation, the payment, several students, prices, the
catalogue, the marks and the closing. It ends with FAILS: 0.
It does NOT test the sending of the codes nor the access rules: those are the rehearsal and supabase/test_rules.sql.
"""
import functools, http.server, json, os, shutil, socket, subprocess, sys, tempfile, threading, time, urllib.request
import websocket
CHROME = next((p for p in (r'C:\Program Files\Google\Chrome\Application\chrome.exe', '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
                           shutil.which('google-chrome'), shutil.which('chrome')) if p and os.path.exists(p)), None) or sys.exit('Google Chrome was not found')
D = os.path.join(tempfile.mkdtemp(), 'deploy')
shutil.copytree(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'deploy'), D)
sys.stdout.reconfigure(encoding='utf-8')
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*a): pass
srv=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(H,directory=D)); threading.Thread(target=srv.serve_forever,daemon=True).start()
BASE=f'http://127.0.0.1:{srv.server_port}/'
s=socket.socket(); s.bind(('127.0.0.1',0)); port=s.getsockname()[1]; s.close()
ch=subprocess.Popen([CHROME,'--headless=new',f'--remote-debugging-port={port}',f'--user-data-dir={tempfile.mkdtemp()}','--no-first-run','--remote-allow-origins=*','about:blank'])
for _ in range(60):
    try: tabs=json.load(urllib.request.urlopen(f'http://127.0.0.1:{port}/json')); break
    except Exception: time.sleep(.25)
ws=websocket.create_connection([t for t in tabs if t['type']=='page'][0]['webSocketDebuggerUrl'],timeout=30); n=0
def cdp(m,**p):
    global n
    n+=1; ws.send(json.dumps({'id':n,'method':m,'params':p}))
    while True:
        r=json.loads(ws.recv())
        if r.get('id')==n: assert 'error' not in r,r; return r['result']
def js(e):
    r=cdp('Runtime.evaluate',expression=e,awaitPromise=True,returnByValue=True); assert 'exceptionDetails' not in r,(e[:80],r['exceptionDetails']); return r['result'].get('value')
STUB=r"""
(()=>{const L=localStorage,db=()=>JSON.parse(L.__db||'{"orders":[],"deadline":"2099-01-01T00:00:00Z"}'),put=d=>L.__db=JSON.stringify(d);
window.__db=db;window.__put=put;
const ok=d=>({data:d,error:null}),no=m=>({data:null,error:{message:m}});
const q=rows=>{let r=rows;const o={eq:(k,v)=>{r=r.filter(x=>String(x[k])===String(v));return o},order:()=>o,select:()=>o,limit:()=>o,maybeSingle:async()=>ok(r[0]||null),then:(a,b)=>Promise.resolve(ok(r)).then(a,b),catch:()=>o};return o};
const ses=()=>JSON.parse(L.__ses||'null');
const c={auth:{getSession:async()=>ok({session:ses()}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),
 signInWithOtp:async({email})=>{L.__mail=email;return ok({})},
 verifyOtp:async({email,token})=>{if(token!=='12345678')return no('Token has expired or is invalid');const s={user:{id:'u-'+email,email}};L.__ses=JSON.stringify(s);return ok({session:s,user:s.user})},
 signOut:async()=>{delete L.__ses;return ok()}},
 from:t=>({select:()=>{const d=db();return q(t==='orders'?d.orders:t==='settings'?[{deadline:d.deadline,max_per_person:300,delivery_fee_rate:.05}]:t==='products'?(d.products||[]):t==='orders_archive'?(d.archive||[]):[])},
  upsert:async v=>{const d=db();if(new Date()>=new Date(d.deadline))return no('new row violates row-level security policy');
   let r=d.orders.find(x=>x.user_id===v.user_id);if(!r){r={paid:false,order_confirmed:false,payment_method:null,Observations:null,collected_at:null,cash_in_safe_at:null,issue_ids:[],created_at:new Date().toISOString()};d.orders.push(r)}
   Object.assign(r,v,{updated_at:new Date().toISOString()});if(v.profile)Object.assign(r,{phone:v.profile.phone,room:v.profile.room,arrival_date:v.profile.arrival_date});put(d);return ok(null)}}),
 rpc:async(f,a)=>{const adm=(ses()||{user:{}}).user.email==='admin@example.com';if(f==='is_admin')return ok(adm);if(!adm)return no('not authorised');
  const d=db(),r=d.orders.find(x=>x.email===a.p_email);let k;
  if(f==='set_item_issue'){k='issue_ids';r[k]=a.p_flag?[...r[k],a.p_product_id]:r[k].filter(x=>x!==a.p_product_id)}
  else{k=f==='set_collected'?'collected_at':'cash_in_safe_at';r[k]=Object.entries(a).find(([x])=>!/email|cycle/.test(x))[1]?new Date().toISOString():null}
  put(d);return ok(r[k])}};
Object.defineProperty(window,'supabase',{get:()=>({createClient:()=>c}),set(){}})})();
"""
bad=0
def ck(name,v,want=True):
    global bad
    good=v==want; bad+=not good; print('OK  ' if good else 'FAIL',name,'' if good else f'-> {v!r}, expected {want!r}')
def go(p,w=1.3): cdp('Page.navigate',url=BASE+p+f'?{n}'); time.sleep(w)
def click(sel): js(f"document.querySelector({json.dumps(sel)}).click()"); time.sleep(.35)
def row(): return js("__db().orders[0]")
cat=json.load(open(os.path.join(D,'catalog.json'),encoding='utf8')); P=[p for p in cat['products'] if not p.get('notice')]
ROWS=[{'id':p['id'],'category':p['cat'],'real_price':p['ikea_price'],'charged_price':max(1,int(p['ikea_price']*2+.5)/2),'corrected_price':None,'ikea_url':p['url'],'active':True} for p in P]
CATF=os.path.join(D,'catalog.json')
def savecat(c): open(CATF,'w',encoding='utf8').write(json.dumps(c,ensure_ascii=False))
def dbset(code): js('(()=>{const d=__db();'+code+';__put(d)})()')
def user(mail,first,items,profile=True):
    go('index.html',.2); js('delete localStorage.__ses;localStorage.removeItem("x")'); go('index.html')
    js("setLang('en');closeWelcome();Object.keys(cart).forEach(k=>delete cart[k]);refresh()")
    for i,q in items.items(): js(f"changeQty('{i}',{q})")
    js(f"openCart();authState='email';renderFoot();document.getElementById('otp-email').value='{mail}';updateEmailBtn();sendCode()"); time.sleep(.3)
    js("document.getElementById('otp-code').value='12345678';verifyCode()"); time.sleep(.5)
    if profile: js("for(const [k,v] of Object.entries({first:'"+first+"',last:'Test',cc:'+33',phone:'600000000',room:'R1',arrival:'2027-02-01'}))document.getElementById('pf-'+k).value=v;saveProfile()"); time.sleep(.4)
def rows(): return {r['email']:r for r in js("__db().orders")}
try:
    cdp('Page.enable'); cdp('Network.enable'); cdp('Network.setBlockedURLs',urls=['*cdn.jsdelivr.net*'])
    cdp('Page.addScriptToEvaluateOnNewDocument',source=STUB)
    go('index.html'); js("(()=>{const d=__db();d.products="+json.dumps(ROWS)+";__put(d)})()"); go('index.html'); js("setLang('en');closeWelcome()")
    ck('every product of the JSON is on the page',js("PRODUCTS.filter(p=>!p.notice).length"),len(P))
    ck('every photo loads',js("(async()=>{const u=[...new Set([...document.querySelectorAll('.card img')].map(i=>i.src))];const r=await Promise.all(u.map(x=>fetch(x).then(r=>r.ok)));return r.filter(x=>!x).length})()"),0)
    ck('Admin button',js("document.querySelector('a.admin').getAttribute('href')"),'admin.html')
    js("cardClick('pillow-sandgrasmal');cardClick('hangers-spruttig');changeQty('hangers-spruttig',1)")
    js("openCart();authState='email';renderFoot();document.getElementById('otp-email').value='not-an-email';updateEmailBtn()")
    ck('a wrong address keeps the button off',js("[...document.querySelectorAll('#auth-area button')].some(b=>b.disabled)"))
    js("document.getElementById('otp-email').value='ana.test@example.com';updateEmailBtn();sendCode()"); time.sleep(.5)
    js("document.getElementById('otp-code').value='00000000';verifyCode()"); time.sleep(.3)
    ck('a wrong code does not enter',js("authState"),'code')
    js("document.getElementById('otp-code').value='12345678';verifyCode()"); time.sleep(.5)
    ck('the right code asks for the details',js("authState"),'profile')
    js("saveProfile()"); time.sleep(.2); ck('empty details are refused',js("authState"),'profile')
    js("for(const [k,v] of Object.entries({first:'Ana',last:'Test',cc:'+33',phone:'600000000',room:'R1',arrival:'2027-02-01'}))document.getElementById('pf-'+k).value=v;saveProfile()"); time.sleep(.5)
    ck('details saved',js("authState"),'in')
    go('index.html'); ck('the basket survives a reload',js("cart"),{'pillow-sandgrasmal':1,'hangers-spruttig':2})
    it=row()['items']; ck('subtotal, fee, total',[it['subtotal_charged'],it['delivery_fee'],it['total_charged']],[11.5,0.57 if it['delivery_fee']==0.57 else 0.58,round(11.5+it['delivery_fee'],2)])
    js("setLang('en');for(let i=0;i<200;i++)changeQty('pillow-sandgrasmal',1)")
    ck('never over 300 EUR',js("grandTotal(cartSubtotal())<=300 && grandTotal(cartSubtotal())>290"))
    js("while(cart['pillow-sandgrasmal']>1)changeQty('pillow-sandgrasmal',-1)"); time.sleep(1.1)
    ck('the autosave wrote the basket back',row()['items']['total_charged'],it['total_charged'])
    js("openCart()"); click('#confirm-check'); ck('the warning opens',js("document.getElementById('confirmwin').classList.contains('open')"))
    js("doConfirmOrder()"); time.sleep(.6); ck('confirmed in the database',row()['order_confirmed'])
    t=js("document.getElementById('paywin').innerText"); ck('payment window: IBAN',js("PAY_IBAN") in t); ck('payment window: reference',js("payRef()") in t)
    ck('payment window: amount',js("cartTotalTxt()") in t); print('     reference:',js("payRef()"),'| amount:',js("cartTotalTxt()"))
    ib=js("PAY_IBAN").replace(' ',''); ck('the IBAN has a valid checksum',int(''.join(str(int(c,36)) for c in ib[4:]+ib[:4]))%97,1)
    js("closePaywin()"); before=js("cart")
    js("cardClick('knives-snitta');changeQty('hangers-spruttig',1)"); ck('locked: card and stepper',js("cart"),before)
    vis=js("[...document.querySelectorAll('.citem__x')].filter(x=>x.offsetParent&&getComputedStyle(x).visibility!=='hidden'&&getComputedStyle(x).pointerEvents!=='none'&&!x.disabled).length")
    js("removeItem('hangers-spruttig')"); time.sleep(1.1); ck(f'locked: the red x ({vis} of them can be clicked)',js("cart"),before)
    ck('locked: the database keeps the order',len(row()['items']['articles']),2)
    js("(()=>{const d=__db();d.orders[0].paid=true;d.orders[0].payment_method='cash';__put(d)})()"); go('index.html'); js("setLang('en');openCart()")
    ck('payment received on the page',js("!!document.querySelector('.pay--ok')"))
    go('admin.html'); js("otpEmail='ana.test@example.com';document.getElementById('g-code').value='12345678';verifyCode()"); time.sleep(.6)
    ck('a student cannot enter the admin page',js("[document.getElementById('app').hidden,document.getElementById('g-step-denied').hidden]"),[True,False])
    js("otpEmail='admin@example.com';document.getElementById('g-code').value='12345678';verifyCode()"); time.sleep(1)
    ck('an admin sees the order',js("[document.getElementById('app').hidden,document.querySelectorAll('.oc').length]"),[False,1])
    click('.oc .expand') if js("!!document.querySelector('.oc .expand')") else None
    for a,k in (('pickup','collected_at'),('cash','cash_in_safe_at'),('issue','issue_ids')):
        click(f'[data-act="{a}"]'); ck(f'mark {a} is saved',bool(row()[k]))
        go('admin.html',1.6); 
        ck(f'mark {a} is there after a reload',js("O.length&&"+{'pickup':"!!O[0].collected",'cash':"!!O[0].in_safe",'issue':"O[0].issues.size===1"}[a]))
        js("document.querySelector('.oc .expand')&&document.querySelector('.oc .expand').click()"); time.sleep(.3)
    js("(()=>{const d=__db();d.orders=[];d.deadline='2020-01-01T00:00:00Z';__put(d);delete localStorage.__ses})()"); go('index.html'); js("closeWelcome();cardClick('pillow-sandgrasmal')")
    ck('closed: nothing can be added',js("[CLOSED,cartCount()]"),[True,0])
    js("(()=>{const d=__db();d.deadline='2099-01-01T00:00:00Z';__put(d)})()"); go('index.html'); js("closeWelcome();cardClick('pillow-sandgrasmal')")
    ck('reopened: it can be added',js("[CLOSED,cartCount()]"),[False,1])
    # ---- several students
    dbset('d.orders=[]'); A,B,C='a@example.com','b@example.com','c@example.com'
    user(A,'Ann',{'pillow-sandgrasmal':2}); user(B,'Bob',{'pillow-sandgrasmal':1,'mug-fargklar':3}); user(C,'Cid',{'knives-snitta':1})
    R=rows(); ck('three students, three rows',sorted(R),[A,B,C])
    ck('each one with their own basket',[[a['id']+str(a['quantity']) for a in R[m]['items']['articles']] for m in (A,B,C)],[['pillow-sandgrasmal2'],['pillow-sandgrasmal1','mug-fargklar3'],['knives-snitta1']])
    ck('the version of the catalogue is saved',R[A]['items'].get('version')==cat['version'] or R[A]['items'].get('catalog_version')==cat['version'])
    js("delete localStorage.__ses"); go('index.html'); js("closeWelcome();cardClick('spoons-x')||0"); js("Object.keys(cart).forEach(k=>delete cart[k]);refresh();authState='email';renderFoot();openCart();document.getElementById('otp-email').value='b@example.com';updateEmailBtn();sendCode()"); time.sleep(.3)
    js("document.getElementById('otp-code').value='12345678';verifyCode()"); time.sleep(.5)
    ck('B comes back and finds the basket',js("cart"),{'pillow-sandgrasmal':1,'mug-fargklar':3}); ck('B still has three rows around',len(rows()),3)
    js("authState='profile';renderFoot();document.getElementById('pf-room').value='R9';saveProfile()"); time.sleep(.4)
    ck('details changed, basket kept',[rows()[B]['room'],len(rows()[B]['items']['articles'])],['R9',2])
    # ---- prices
    P0=js("chargedOf(PRODUCTS.find(p=>p.id==='pillow-sandgrasmal'))"); ck('price of the table',P0,4.5)
    dbset("d.products.find(p=>p.id==='pillow-sandgrasmal').charged_price=6"); go('index.html')
    ck('a price changed in the table is what is charged',js("chargedOf(PRODUCTS.find(p=>p.id==='pillow-sandgrasmal'))"),6)
    ck('the saved order keeps the old price until it changes',rows()[A]['items']['articles'][0]['price_charged'],4.5)
    dbset("d.products.find(p=>p.id==='pillow-sandgrasmal').charged_price=4.5;d.products.find(p=>p.id==='pillow-sandgrasmal').corrected_price=5.5;const o=d.orders.find(x=>x.email==='b@example.com');o.paid=true;o.order_confirmed=true"); go('index.html'); js("setLang('en');openCart()")
    ck('corrected price: old one struck, new one in red',js("(()=>{const c=[...document.querySelectorAll('.card')].find(x=>/SANDGR/i.test(x.textContent));return [c.querySelector('.card__price--old').textContent.trim(),c.querySelector('.card__price--new').textContent.trim()]})()"),['4.50 €','5.50 €'] if '.' in js("fmtPrice(4.5)") else ['4,50 €','5,50 €'])
    ck('who has paid is asked for the difference',js("[!!document.querySelector('.pdelta--up'),priceDelta().total]"),[True,1])
    dbset("d.products.find(p=>p.id==='pillow-sandgrasmal').corrected_price=3.5"); go('index.html'); js("setLang('en');openCart()")
    ck('a lower price announces a refund',js("[!!document.querySelector('.pdelta--down'),priceDelta().total]"),[True,-1])
    dbset("d.products.find(p=>p.id==='pillow-sandgrasmal').corrected_price=null"); go('index.html'); js("openCart()"); ck('no correction, no notice',js("!!document.querySelector('.pdelta')"),False)
    # ---- the catalogue
    dbset("localStorage.__ses=JSON.stringify({user:{id:'u-a@example.com',email:'a@example.com'}});d.products.find(p=>p.id==='pillow-sandgrasmal').active=false"); go('index.html')
    ck('a hidden product leaves the page, the basket and the kits',js("[[...document.querySelectorAll('.card')].filter(x=>/SANDGR/i.test(x.textContent)&&/65/.test(x.textContent)).length,cartCount(),KITS.some(k=>kitItems(k).some(i=>(i.id||i)==='pillow-sandgrasmal'))]"),[0,0,False])
    dbset("d.products.find(p=>p.id==='pillow-sandgrasmal').active=true"); go('index.html'); ck('shown again, the basket is still there',js("cart"),{'pillow-sandgrasmal':2})
    new=json.loads(json.dumps(cat)); q=json.loads(json.dumps(P[0])); q.update(id='test-lamp-prueba',sw='PRUEBA',ikea_price=9.99,name={'fr':'Lampe test','en':'Test lamp'}); new['products'].append(q); new['version']='test-2'
    new['products']=[p for p in new['products'] if p['id']!='knives-snitta']
    for k in new['kits']:
        for f,v in list(k.items()):
            if isinstance(v,list): k[f]=[i for i in v if i!='knives-snitta']
    savecat(new); go('index.html'); js("setLang('en')")
    ck('a new product is on the page, rounded to 10',js("[PRODUCTS.filter(p=>!p.notice).length,chargedOf(PRODUCTS.find(p=>p.id==='test-lamp-prueba')),/Test lamp/.test(document.body.innerText)]"),[len(P),10,True])
    js("cardClick('test-lamp-prueba')"); time.sleep(1.1); o=rows()[A]['items']; ck('it can be ordered, with the new version',[a['id'] for a in o['articles']]+[o.get('catalog_version')],['pillow-sandgrasmal','test-lamp-prueba','test-2'])
    dbset("localStorage.__ses=JSON.stringify({user:{id:'u-c@example.com',email:'c@example.com'}})"); go('index.html')
    ck('a removed product leaves the open basket',js("cartCount()"),0); ck('and the saved order still names it',rows()[C]['items']['articles'][0]['id'],'knives-snitta')
    ck('kits add their products',js("(()=>{toggleKit(KITS[0].id||0);return cartCount()>0})()"))
    open(CATF,'w').write('{broken'); n0=json.dumps(rows()[C]); go('index.html'); time.sleep(1.2)
    ck('a broken catalogue: no sign-in, no order emptied',[js("sb===null"),json.dumps(rows()[C])==n0],[True,True]); savecat(cat)
    # ---- the admin page with several people
    dbset("localStorage.__ses=JSON.stringify({user:{id:'adm',email:'admin@example.com'}});d.archive=[Object.assign({},d.orders[0],{cycle:'2026-27'})]"); go('admin.html',1.8)
    ck('the admin sees the three orders and the closed cycle',js("[O.length,CYCLES]"),[3,['2026-27']])
    ck('units by product add up',js("B.reduce((s,b)=>s+(b.units||0),0)"),sum(a['quantity'] for r in rows().values() for a in r['items']['articles']))
finally:
    try: cdp('Browser.close')
    except Exception: ch.kill()
    srv.shutdown()
print('FAILS:',bad)
sys.exit(bool(bad))
