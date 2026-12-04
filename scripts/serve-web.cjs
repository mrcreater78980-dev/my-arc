// Нийтлэхтэй ижил /my-arc/ болон /my-arc/example/ замаар локал build үзүүлнэ.
const http=require('node:http');
const fs=require('node:fs');
const path=require('node:path');
const root=path.resolve(__dirname,'../my_arc/build/web');
const types={'.html':'text/html; charset=utf-8','.js':'text/javascript; charset=utf-8','.json':'application/json','.wasm':'application/wasm','.png':'image/png','.svg':'image/svg+xml','.ttf':'font/ttf','.otf':'font/otf'};
http.createServer((req,res)=>{
  let route;
  try{route=decodeURIComponent(new URL(req.url,'http://localhost').pathname);}catch(_){res.writeHead(400).end();return;}
  if(route==='/'){res.writeHead(302,{Location:'/my-arc/example/'}).end();return;}
  if(!route.startsWith('/my-arc/')){res.writeHead(404).end();return;}
  const relative=route.slice('/my-arc/'.length);
  let file=path.resolve(root,relative);
  if(file!==root&&!file.startsWith(root+path.sep)){res.writeHead(403).end();return;}
  try{
    if(fs.statSync(file).isDirectory())file=path.join(file,'index.html');
    res.writeHead(200,{'Content-Type':types[path.extname(file)]||'application/octet-stream','Cache-Control':'no-store'});
    fs.createReadStream(file).pipe(res);
  }catch(_){res.writeHead(404,{'Content-Type':'text/plain; charset=utf-8'}).end('Build олдсонгүй. CHANGES.md зааврыг үзнэ үү.');}
}).listen(3302,'127.0.0.1',()=>process.stdout.write('Шинэ жишээ: http://127.0.0.1:3302/my-arc/example/\nҮндсэн апп: http://127.0.0.1:3302/my-arc/\n'));
