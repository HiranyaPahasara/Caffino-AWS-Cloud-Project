const {test}=require('node:test'),assert=require('node:assert/strict');
const {spawn}=require('node:child_process'),fs=require('node:fs'),os=require('node:os'),path=require('node:path')
test('Order totals, ownership and staff boundary',async t=>{
 const cwd=fs.mkdtempSync(path.join(os.tmpdir(),'caffino-'))
 const child=spawn(process.execPath,[path.join(__dirname,'server.js')],{cwd})
t.after(async () => {
    if (child.exitCode === null && child.signalCode === null) {
        await new Promise(resolve => {
            child.once('exit', resolve);
            child.kill();
        });
    }

    fs.rmSync(cwd, {
        force: true,
        recursive: true,
        maxRetries: 5,
        retryDelay: 200
    });
});
 await new Promise((r,j)=>{child.stdout.once('data',r);child.on('exit',()=>j(Error('startup failed')))})
 const base='http://127.0.0.1:8080'
 const call=(route,cookie='',body)=>fetch(base+'/api/'+route,{headers:{origin:base,cookie,'content-type':'application/json'},method:body?'POST':'GET',body:body?JSON.stringify(body):undefined})
 const cookie=(await call('me')).headers.get('set-cookie').split(';')[0]
 const order={name:'Demo',pickup:'ASAP',items:[{i:0,s:[1,1,1,0]}],total:1}
 const result=await call('orders',cookie,order)
 assert.equal(result.status,201);assert.equal((await result.json()).total,970)
 assert.equal((await (await call('orders',cookie)).json()).length,1)
 assert.deepEqual(await (await call('orders')).json(),[])
 assert.equal((await call('staff',cookie)).status,403)
 assert.equal((await call('orders',cookie,{...order,items:[]})).status,400)
})
