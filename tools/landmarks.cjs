// Reproducible proof of model scale and camera alignment from the packed atlas.
const sharp=require('../.tools/node_modules/sharp')
const fs=require('fs')
const pairs=[...fs.readFileSync('sim/landmarks.lua','utf8').matchAll(/landmark\("([^"]+)","([^"]+)"/g)]
async function proof() {
 const images=[]
 for(let k=0;k<pairs.length;k++){
  const [,key,name]=pairs[k]
  const col=k%5,row=Math.floor(k/5)
  const x=(row===2?272:0)+col*272+136, y=row*313+247
  for(const [snow,dx,size] of [[false,-28,215],[true,79,104]]){
    const img=sharp('assets/sprites/'+key+(snow?'_snow':'')+'.png').resize(size,size,{fit:'inside'})
    const {data,info}=await img.toBuffer({resolveWithObject:true})
    images.push({input:data,left:x+dx-Math.floor(info.width/2),top:y-info.height})
  }
  images.push({input:Buffer.from(`<svg width="272" height="46"><text x="136" y="28" font-size="21" font-family="Georgia,serif" text-anchor="middle" fill="#fff0c7">${name}</text></svg>`),left:x-136,top:y+6})
 }
 await sharp({create:{width:1360,height:940,channels:3,background:'#20373b'}}).composite(images).png().toFile('docs/landmarks.png')
}
proof()
