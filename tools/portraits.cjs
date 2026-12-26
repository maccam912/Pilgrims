// Split the six painted contact sheets for a dedicated Defold atlas.
const sharp=require('../.tools/node_modules/sharp')
const fs=require('fs')
const dir='assets/faces'
fs.mkdirSync(dir,{recursive:true})
const size=156
const coordinates={
  1:{rows:[0,299,621,938,1254],cols:[0,315,618,931,1254]},
  5:{rows:[0,300,619,938,1254]},6:{rows:[0,308,625,939,1254],cols:[0,313,615,947,1254]}
}
async function main(){
    let file='extrude_borders: 2\ninner_padding: 0\nmargin: 0\n'
    const cells=[]
    let total=0
    for(let sheet=1;sheet<=6;sheet++) {
        const input='art/source/faces'+sheet+'.png'
        if(!fs.existsSync(input))break
        const data=await sharp(input).metadata()
        if(!data.hasAlpha)throw Error(input+' lacks transparency')
        const mark=coordinates[sheet]||{}
        const cols=mark.cols||Array.from({length:5},(_,i)=>Math.round(i*data.width/4))
        const rows=mark.rows||Array.from({length:5},(_,i)=>Math.round(i*data.height/4))
        for(let age=0;age<4;age++)for(let c=0;c<4;c++){
            let left=cols[c],top=rows[age]
            const face=(sheet-1)*4+[1,3,2,4][c]
            const name='portrait_'+face+'_'+(age+1)
            const rect={left,top,width:cols[c+1]-left,height:rows[age+1]-top}
            const path=dir+'/'+name+'.png'
            await sharp(input).extract(rect).resize(size,size,{fit:'contain',background:'#00000000'}).png({compressionLevel:9}).toFile(path)
            file+='images { image: "/'+path+'" }\n'
            cells.push({input:path,left:(age+4*((sheet-1)%3))*size,top:Math.floor((face-1)/12)*4*size+((face-1)%4)*size})
            total++
        }
    }
    fs.writeFileSync('assets/faces.atlas',file)
    await sharp({create:{width:12*size,height:(total>48?8:4)*size,channels:3,background:'#1b3034'}})
      .composite(cells).png().toFile('.tools/faces-test.png')
    console.log(total+' painted portraits packed')
}
main().catch(e=>{console.error(e);process.exitCode=1})
