const sharp = require('../.tools/node_modules/sharp')
const fs = require('fs')
const choose = process.argv.slice(2)
const names=choose.length?choose:fs.readdirSync('art/renders').filter(v=>v.endsWith('.png')&&!v.includes('snow')).map(v=>v.slice(0,-4))
async function render() {
    const cols=Math.min(6,names.length)
    const layers=[]
    for(let i=0;i<names.length;i++){
        const left=(i%cols)*192,top=Math.floor(i/cols)*224
        const src=sharp('art/renders/'+names[i]+'.png')
        const tile=await src.clone().resize(192,210,{fit:'contain',background:'#00000000'}).png().toBuffer()
        const {data,info:{width,height}}=await src.ensureAlpha().raw().toBuffer({resolveWithObject:true})
        let clipped=false
        for(let k=0;k<width*height;k++){
            if((k<width||k%width==0||k%width==width-1||k>=width*(height-1))&&data[k*4+3]>100)clipped=true
        }
        if(clipped)console.log('Check edge',names[i])
        layers.push({input:tile,left,top})
        layers.push({input:Buffer.from(`<svg width="192" height="21"><text fill="#F1E7CE" x="96" y="15" text-anchor="middle" font-size="15" font-family="Arial">${names[i]}</text></svg>`),left,top:top+198})
    }
    await sharp({create:{width:cols*192,height:Math.ceil(names.length/cols)*224,channels:4,background:'#486559'}}).composite(layers).png().toFile('.tools/review.png')
}
render()
