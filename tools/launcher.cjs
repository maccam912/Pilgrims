// The launcher uses the same orthographic Blender renders as the play field.
const sharp=require('../.tools/node_modules/sharp')
const fs=require('node:fs')
const sky=`<svg width="512" height="512" xmlns="http://www.w3.org/2000/svg">
<defs>
<linearGradient id="sky" x2="0" y2="1"><stop stop-color="#123956"/><stop offset=".5" stop-color="#63b3c7"/><stop offset="1" stop-color="#b1dad4"/></linearGradient>
<linearGradient id="sun" x2="0" y2="1"><stop stop-color="#fff3a8"/><stop offset="1" stop-color="#ff8b43"/></linearGradient></defs>
<rect width="512" height="512" fill="url(#sky)"/>
<circle cx="235" cy="228" r="142" fill="url(#sun)"/>
<path d="M0 296 89 174 128 213 208 287 335 221 407 108 512 253V512H0Z" fill="#47738b"/>
<path d="M22 266 89 174 139 223 103 205 83 224 71 217Z M345 205 407 108 484 214 435 169 423 201 399 164 386 183 380 173Z" fill="#d7e3db"/>
<path d="M0 221 70 282 159 284 268 344 393 261 512 273V512H0Z" fill="#154c57"/>
<path d="M0 420 Q284 290 512 399V512H0Z" fill="#e2efef"/>
<path d="M0 452 Q284 344 512 430V512H0Z" fill="#93b9d0"/>
<g fill="#fffbce">${[[150,71,11],[448,241,9],[335,65,8],[63,111,6],[110,305,14],[300,124,6]].map(([x,y,s])=>`<path transform="translate(${x} ${y}) scale(${s/10})" d="M0 -17 3 -3 12 0 3 3 0 17 -3 3 -12 0 -3 -3Z"/>`).join('')}</g>
</svg>`
async function main(){
    const layers=[]
    async function sprite(id,height,bottom,x) {
        const {data,info}=await sharp('assets/sprites/'+id+'.png').resize({height}).png().toBuffer({resolveWithObject:true})
        layers.push({input:data,left:Math.floor(x-info.width*.5),top:bottom-height})
    }
    await sprite('fir2_snow',199,406,82)
    await sprite('fir1_snow',227,418,417)
    await sprite('hall',382,444,253)
    await sprite('fir2_snow',129,469,103)
    await sprite('fir3_snow',124,449,402)
    const dir="assets/launcher/"
    fs.mkdirSync(dir,{recursive:true})
    const art=await sharp(Buffer.from(sky)).composite(layers).png().toBuffer()
    for (const size of [36,48,72,96,144,192,512]) await sharp(art).resize(size).png().toFile(dir+'icon'+size+'.png')
}
main()
