// Cut the illustrated seals and landscapes into separate atlas entries. Small
// nine-slices give surfaces a handmade edge without scaling the corner marks.
const sharp=require('../.tools/node_modules/sharp')
const fs=require('fs')
const root='assets/bindings'
fs.mkdirSync(root,{recursive:true})
let seed=16959
const rnd=()=>{ seed=seed*48271%2147483647;return seed/2147483647 }
const records={}
const rgb=c=>c.match(/../g).map(x=>parseInt(x,16))
const mix=(a,b,t)=>a.map((n,i)=>Math.round(n*(1-t)+b[i]*t))
function svg(w,h,pieces) {
  return sharp(Buffer.from('<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'">'+pieces+'</svg>'))
}
async function emit(id,src){
  const info=await src.png({compressionLevel:9}).toFile(root+'/'+id+'.png')
  records[id]=[info.width,info.height]
}
async function pictures(){
  const source='art/source/'
  await emit('sign_pilgrims',sharp(source+'woodmark.png').extract({left:0,top:97,width:2172,height:556}).resize(1000))
  const order=['play','new','options','guide','saves','back','oak','pine','wax']
  const img=sharp(source+'bindings.png')
  for(let i=0;i<9;i++){
    const x=[209,625,1038][i%3],y=[210,616,1031][Math.floor(i/3)]
    const d=400
    await emit('seal_'+order[i],img.clone().extract({left:x-d/2,top:y-d/2,width:d,height:d}).resize(i===0?276:154))
  }
  for(let i=0;i<4;i++){
    const left=Math.round(i*1774/4)+2
    await emit('climate_'+(i+1),sharp(source+'climates.png').extract({left,top:0,width:438,height:887}).resize(316,630,{fit:'cover'}))
    await emit('landscape_'+(i+1),sharp(source+'climates.png').extract({left,top:152,width:438,height:380}).resize(420))
  }
  const toolNames=['road','stores','council','trade','map','build','save','help','sign']
  const centers=[[206,220],[626,224],[1043,216],[214,608],[618,613],[1041,610],[215,1007],[619,1007],[1033,1007]]
  for(let i=0;i<toolNames.length;i++){
    const [x,y]=centers[i]
    const art=sharp(source+'tools.png').extract({left:x-160,top:y-160,width:320,height:320})
    await emit('tool_'+toolNames[i],art.resize(156))
  }
  await emit('vignette',svg(512,256,'<defs><radialGradient id="g" r="66%"><stop offset="35%" stop-color="#120705" stop-opacity="0"/><stop offset="71%" stop-color="#170904" stop-opacity=".25"/><stop offset="94%" stop-color="#1A0905" stop-opacity=".69"/><stop offset="100%" stop-color="#110501" stop-opacity=".86"/></radialGradient></defs><rect width="512" height="256" fill="url(#g)"/>'))
  await emit('card_fade',svg(96,194,'<defs><linearGradient id="g" x2="0" y2="1"><stop stop-color="#1F130D" stop-opacity="0"/><stop offset="55%" stop-color="#1F130D" stop-opacity=".74"/><stop offset="100%" stop-color="#1F130D"/></linearGradient></defs><rect width="96" height="194" fill="url(#g)"/>'))
}
function grain(w,h,start,end,amp,timber){
  const buff=Buffer.alloc(w*h*3)
  const a=rgb(start),b=rgb(end)
  for(let y=0;y<h;y++){
    const row=rnd()-.5
    for(let x=0;x<w;x++){
      const d=(x/w-.5)**2+(y/h-.5)**2
      const u=1-Math.min(1,Math.pow(d*2,.91)*.58+y/h*.44)
      const f=timber?.42*Math.sin(y*1.38+Math.sin(x*.032+y*.12))+.55*row:.13*Math.sin(x*.1+y*.3)
      const tone=amp*(rnd()-.5+f+.21*Math.sin(x*.21+y*.06)+.16*Math.cos(y*.19-x*.094))
      const c=mix(a,b,u)
      for(let k=0;k<3;k++)buff[(x+y*w)*3+k]=Math.min(255,Math.max(0,c[k]+tone))
    }
  }
  return sharp(buff,{raw:{width:w,height:h,channels:3}})
}
// Chipped corners, a burnished metal core and a narrow cream top glint.
async function plate(id,start,end,edge,kind,frame=false,w=214,h=114){
  const timber=kind==='wood'
  const paper=kind==='paper'
  const t=frame?16:9
  const lines=[]
  function path(d,k){
    const r=t-d*.66
    if(k===1)return 'M'+(d+r)+','+d+'H'+(w-d-r)+'L'+(w-d)+','+(d+r)+'V'+(h-d-r)+'L'+(w-d-r)+','+(h-d)+'H'+(d+r)+'L'+d+','+(h-d-r)+'V'+(d+r)+'Z'
    return 'M'+(d+r)+','+d+'H'+(w-d-r)+'Q'+(w-d-r)+','+(d+r)+' '+(w-d)+','+(d+r)+'V'+(h-d-r)+'Q'+(w-d-r)+','+(h-d-r)+' '+(w-d-r)+','+(h-d)+'H'+(d+r)+'Q'+(d+r)+','+(h-d-r)+' '+d+','+(h-d-r)+'V'+(d+r)+'Q'+(d+r)+','+(d+r)+' '+(d+r)+','+d+'Z'
  }
  const kth=paper?0:1
  function border(d,color,thick,alpha,k=kth) {
    lines.push('<path d="'+path(d,k)+'" fill="none" stroke="#'+color+'" stroke-width="'+thick+'" opacity="'+alpha+'"/>')
  }
  border(2,'331D12',4,paper?.66:1)
  border(3.2,edge,2.4,1)
  border(4.5,paper?'956434':'281008',1.25,.91)
  border(5.5,paper?'FFF1C8':'FFDEA0',1.15,.54)
  if(frame){
    border(8.9,paper?'9A6438':'DA9744',1.1,.86)
    border(11,paper?'B68D50':'D79A50',.82,.73)
  }
  lines.push('<path d="M'+t+' 2.6 H'+(w-t)+'" fill="none" stroke="#FFF6C1" stroke-width="1.8" opacity=".72"/>')
  if(timber||frame){
    const r=frame?14:9
    for (let i of [r,w-r]) for(let j of [r,h-r]){
      if (frame)lines.push('<path d="M'+(i-4)+' '+j+' l4 -4 4 4 -4 4 Z" fill="#A2702E" stroke="#FBDE9A" stroke-width=".83"/>')
      else lines.push('<circle cx="'+i+'" cy="'+j+'" r="2.32" fill="#49240D"/><circle cx="'+i+'" cy="'+(j-.66)+'" r="1.66" fill="#E4AD56"/>')
    }
  }
  const source=grain(w,h,start,end,paper?10:timber?14:11,timber)
  const shape=await svg(w,h,'<path d="'+path(1,kth)+'" fill="#FFF"/>').png().toBuffer()
  const art=await svg(w,h,lines.join('')).png().toBuffer()
  await emit(id,source.ensureAlpha().composite([{input:shape,blend:'dest-in'},{input:art}]))
}
async function skins(){
  await plate('panel_page','CDA563','FFF0C9','EABD69','paper',true,394,282)
  await plate('panel_oak','321A0E','704327','D99E48','wood',true,274,162)
  await plate('panel_russet','631910','973B25','D39045','leather',true,248,134)
  await plate('band','331A11','63412A','E0AC62','wood')
  await plate('leaf_page','D3AC6B','FFEEC6','FDE2AA','paper')
  await plate('key_amber','BA5C18','FFC858','FFDA75','leather')
  await plate('key_pine','233A20','51733C','D0B064','leather')
  await plate('key_wax','68150E','AD3624','DA9B4F','leather')
  await plate('key_oak','492414','865A38','C78C4F','wood')
  await plate('key_light','C29352','F0CD87','E3C084','paper')
  await plate('key_faint','BEA278','E6D3AB','B0966C','paper')
}
async function main(){
  await pictures()
  await skins()
  const ids=Object.keys(records).sort()
  fs.writeFileSync('assets/bindings.atlas','extrude_borders: 2\ninner_padding: 0\nmargin: 0\n'+ids.map(id=>'images { image: "/'+root+'/'+id+'.png" }\n').join(''))
  fs.writeFileSync('view/bindings.lua','-- Generated by tools/bindery.cjs\nreturn {\n'+ids.map(id=>'    '+id+'={'+records[id].join(',')+'},\n').join('')+'}\n')
}
main().catch(e=>{console.error(e);process.exitCode=1})
