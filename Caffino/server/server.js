const http=require('node:http'),fs=require('node:fs'),crypto=require('node:crypto'),{DatabaseSync}=require('node:sqlite'),{OAuth2Client}=require('google-auth-library')
const menu=require('./menu.json'),db=new DatabaseSync('orders.db'),client=process.env.GOOGLE_CLIENT_ID||'',google=new OAuth2Client(client),owner=(process.env.SHOP_EMAIL||'').trim().toLowerCase(),sessions=new Map()
db.exec('CREATE TABLE IF NOT EXISTS orders(id TEXT PRIMARY KEY, customer TEXT, value TEXT)')
const stages=['Received','Brewing','Ready','Collected']
function validate(v){
 if(!Number.isInteger(v.i)||!menu[v.i]||!Array.isArray(v.s)||v.s.length!==4||!v.s.every((a,k)=>Number.isInteger(a)&&a>=0&&a<=[2,2,2,3][k]))throw Error()
 const {i,s}=v;if(i===6&&(s[1]===2||s[2]!==0))throw Error()
 return menu[i][1]+((i<4||i===6)?100*(s[0]+s[2])+(s[1]===1?120:0):0)
}
http.createServer(async(req,res)=>{
 res.setHeader('Cache-Control','no-store');res.setHeader('X-Frame-Options','DENY')
 const send=(data,code=200)=>{res.writeHead(code,{'Content-Type':'application/json'});res.end(JSON.stringify(data))}
 try{
 if(!['localhost:8080','127.0.0.1:8080'].includes(req.headers.host))return send({},403)
 if(req.url==='/'){res.setHeader('Content-Type','text/html; charset=utf-8');return res.end(fs.readFileSync(__dirname+'/index.html'))}
 let sid=(req.headers.cookie||'').match(/(?:^|; )brew=([a-f0-9]{64})/)?.[1],sess=sessions.get(sid)
 function start(user){sessions.delete(sid);sid=crypto.randomBytes(32).toString('hex');sess={user,expires:Date.now()+28800000};sessions.set(sid,sess);res.setHeader('Set-Cookie','brew='+sid+'; HttpOnly; SameSite=Lax; Path=/; Max-Age=28800')}
 if(!sess||sess.expires<Date.now())start(null)
 const customer=sess.user?.sub||crypto.createHash('sha256').update(sid).digest('hex'),role=sess.user?.staff,post=req.method==='POST'
 if(req.method==='GET'){
 if(req.url==='/api/me')return send({client,user:sess.user})
 if(req.url==='/api/orders')return send(db.prepare('SELECT value FROM orders WHERE customer=? ORDER BY rowid DESC').all(customer).map(o=>JSON.parse(o.value)))
 if(req.url==='/api/staff'&&role)return send(db.prepare('SELECT value FROM orders ORDER BY rowid DESC').all().map(o=>JSON.parse(o.value)))
 return send({},403)}
 if(!post||req.headers.origin!=='http://'+req.headers.host||req.headers['content-type']!=='application/json')return send({},403)
 let raw='';req.setEncoding('utf8');for await(const chunk of req){raw+=chunk;if(raw.length>16384)return send({},413)}
 const b=JSON.parse(raw)
 if(req.url==='/api/logout'){start(null);return send({})}
 if(req.url==='/api/login'&&client){
 const p=(await google.verifyIdToken({idToken:b.token,audience:client})).getPayload()
 if(!p.email_verified||!p.email||!p.sub)return send({},403)
 const u={name:p.given_name||p.name||'Member',sub:p.sub,staff:!!owner&&p.email.toLowerCase()===owner&&(/@gmail\.com$/i.test(p.email)||!!p.hd)}
 if(!sess.user)db.prepare('UPDATE orders SET customer=? WHERE customer=?').run(u.sub,customer)
 start(u);return send(u)}
 if(req.url==='/api/orders'){
 if(typeof b.name!=='string'||!b.name.trim()||b.name.length>40||!['ASAP','In 20 minutes','In 40 minutes'].includes(b.pickup)||!Array.isArray(b.items)||!b.items.length||b.items.length>25)return send({},400)
 const o={id:crypto.randomBytes(5).toString('hex'),status:'Received',at:Date.now(),name:b.name.trim(),pickup:b.pickup,total:b.items.reduce((a,v)=>a+validate(v),0),items:b.items.map(({i,s})=>({i,s}))}
 db.prepare('INSERT INTO orders VALUES(?,?,?)').run(o.id,customer,JSON.stringify(o));return send(o,201)}
 if(req.url==='/api/staff'&&role){
 let o=JSON.parse(db.prepare('SELECT value FROM orders WHERE id=?').get(b.id).value)
 if(o.status!==b.status||o.status==='Collected')return send({},409)
 o.status=stages[stages.indexOf(o.status)+1];db.prepare('UPDATE orders SET value=? WHERE id=?').run(JSON.stringify(o),o.id);return send(o)}
 send({},403)
 }catch{send({},400)}
}).listen(8080,'127.0.0.1',()=>console.log('Caffino http://localhost:8080'))
