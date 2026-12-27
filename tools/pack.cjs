// Build the Defold atlas from Blender renders and isolated inventory sprite sheets.
// A fixed model origin survives trimming. No image-specific offsets in the game.
const sharp=require('../.tools/node_modules/sharp')
const fs=require('fs')
const dir='assets/sprites'
fs.mkdirSync(dir,{recursive:true})
const sprites={}
const masks={}
// One character represents six horizontal samples. The same trimmed silhouette
// that Defold draws decides whether a touch hits this roof or a sprite behind it.
function silhouette(data,w,x,y,width,height) {
    let bits=''
    for(let row=0;row<32;row++){
        const j=y+Math.floor(height*(row+.5)/32)
        for(let part=0;part<4;part++){
            let group=0
            for(let bit=0;bit<6;bit++){
                const i=x+Math.floor(width*(part*6+bit+.5)/24)
                if(data[(j*w+i)*4+3]>=64)group+=1<<bit
            }
            bits+=String.fromCharCode(48+group)
        }
    }
    return bits
}
async function emit(name,src,metrics){
    await src.png({compressionLevel:9}).toFile(dir+'/'+name+'.png')
    sprites[name]=metrics
}
async function trim(file,name) {
    const src=sharp(file)
    const {data,info:{width:w,height:h}}=await src.ensureAlpha().raw().toBuffer({resolveWithObject:true})
    let l=w,t=h,r=0,b=0
    for(let i=0;i<w*h;i++){
        if(data[i*4+3]<9)continue
        let x=i%w,y=Math.floor(i/w)
        l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y)
    }
    if(l===0||t===0||r===w-1||b===h-1)console.log('Review sprite border',name,l,t,r,b)
    l=Math.max(0,l-1);t=Math.max(0,t-1)
    let width=Math.min(w,r+2)-l,height=Math.min(h,b+2)-t
    const ratio=name.startsWith('walker')?.82:.74
    const s=name.startsWith('walker')?0.385:.5
    const base=name.startsWith('walker')?h-17:h-92
    if(!name.startsWith('walker'))masks[name]=silhouette(data,w,l,t,width,height)
    await emit(name,src.extract({left:l,top:t,width,height}).resize(Math.round(ratio*width),Math.round(ratio*height),{fit:'fill'}),
        [width*s,height*s,(l+width*.5-w*.5)*s,(t+height*.5-base)*s])
}
const sets={
    supplies:'food heat log stone firewood plank ore coal tools coat herbs coin',
    harvest:'berries fish meat roots grain flour bread smoked hide wool cloth ale',
    folk:'people heart book compass apple honey flax remedy bell scroll axe build',
    works:'clay brick jar pickles salt salted barrel paper steel copper gear cart',
    masters:'quartz glass lens clock ink folio chart canvas tonic saffron lantern boat'
}
// The painted sheets have uneven gutters. Each row gives its upper and
// lower edge, then the three column breaks, in source pixels. Use the
// same square frame for each item, including a transparent atlas gutter.
const rows={
    supplies:[[0,364,377,724,1086],[364,704,362,724,1086],[704,1086,366,715,1073]],
    harvest: [[0,347,356,728,1086],[347,695,357,719,1086],[695,1086,372,691,1096]],
    folk:    [[0,363,378,724,1104],[363,709,362,724,1086],[709,1086,362,712,1086]],
    works:   [[0,362,362,724,1086],[362,724,362,742,1086],[724,1086,362,709,1074]],
    masters: [[0,346,362,724,1086],[346,699,330,692,1061],[699,1086,310,705,1015]]
}
function frame(sheet,index,rgba) {
    const row=Math.floor(index/4),col=index%4
    let [top,bottom,...cuts]=rows[sheet][row]
    // The roots extend below the berries. The tail of the fish tucks
    // under the basket, so their shared boundary has a single step.
    if(sheet==='harvest'&&col===3) {
        if(row===0)bottom=358
        if(row===1)top=358
    }
    const width=1448, edges=[0,...cuts,width]
    const fish=sheet==='harvest'&&row===0
    const left=fish&&col===1?348:edges[col],right=edges[col+1]
    const size=Math.max(362,right-left,bottom-top)+14
    const x=Math.floor((size-right-left)/2),y=Math.floor((size-bottom-top)/2)
    const pixels=Buffer.alloc(size*size*4)
    for(let line=top;line<bottom;line++) {
        if(fish&&line>=211)edges[1]=348
        const at=line*width
        if(edges[col]+x<7||edges[col+1]+x>size-7)throw Error('Check gutter: '+sheet+' '+index)
        rgba.copy(pixels,4*((line+y)*size+edges[col]+x),4*(at+edges[col]),4*(at+edges[col+1]))
    }
    return sharp(pixels,{raw:{width:size,height:size,channels:4}}).resize(104,104)
}
async function icons(){
    const keepsakes='plane seedpot plumb cordial shears decoy stamp chest locket letter handshake familytree'.split(' ')
    for (const [i,name] of keepsakes.entries()){
        const rect={left:i%4*362,top:Math.floor(i/4)*362,width:362,height:362}
        const icon=sharp('art/source/keepsakes.png').extract(rect).resize(196,196)
        await emit('i_'+name,icon,[196,196,0,0])
    }
    for(const [name,row] of Object.entries(sets)){
        const {data,info}=await sharp('art/source/'+name+'.png').ensureAlpha().raw().toBuffer({resolveWithObject:true})
        if(info.width!==1448||info.height!==1086||info.channels!==4)throw Error('Check sheet bounds: '+name)
        for(const [i,id] of row.split(' ').entries()){
            if(id==='remedy')continue
            await emit('i_'+id,frame(name,i,data),[104,104,0,0])
        }
    }
}
async function main(){
    if(process.argv.includes('--icons'))return icons()
    for(const f of fs.readdirSync('art/renders').filter(f=>f.endsWith('.png')).sort()){
        const id=f.slice(0,-4)
        if(/^(flaxplot|rootsplot|greenplot|flowers|reeds|pebble|deer|golden|russet)_snow$/.test(id))continue
        await trim('art/renders/'+f,id)
    }
    await icons()
    await require("./windows.cjs")(emit)
    const files=Object.keys(sprites).sort()
    let metrics='-- Generated by tools/pack.cjs. Width, height, centre relative to the projected foot.\nreturn {\n'
    for(const f of files)metrics+='    '+f+'={'+sprites[f].map(v=>+v.toFixed(3)).join(',')+'},\n'
    fs.writeFileSync('view/sprites.lua',metrics+'}\n')
    let shapes='-- Generated by tools/pack.cjs. 24 by 32 covered samples per model.\nreturn {\n'
    for (const [id,mask] of Object.entries(masks))shapes+='    '+id+'='+JSON.stringify(mask)+',\n'
    fs.writeFileSync('view/shapes.lua',shapes+'}\n')
    let s='extrude_borders: 2\ninner_padding: 0\nmargin: 0\n'
    for(const f of files)s+='images { image: "/assets/sprites/'+f+'.png" }\n'
    for (const f of fs.readdirSync('assets/ui').filter(f=>f.endsWith('.png')).sort())s+='images { image: "/assets/ui/'+f+'" }\n'
    fs.writeFileSync('assets/world.atlas',s)
    console.log(files.length,'sprites packed')
}
main().catch(e=>{console.error(e);process.exitCode=1})
