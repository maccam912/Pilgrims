// Original scalable UI primitives plus tileable data for the terrain shader.
const sharp=require('../.tools/node_modules/sharp')
const fs=require('fs')
const destination='assets/ui/'
function svg(name,w,h,body) {
    const xml='<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'">'+body+'</svg>'
    return sharp(Buffer.from(xml)).png().toFile(destination+name+'.png')
}
const stroke='fill="none" stroke="#fff" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round"'
const glyph={
 moon:'<path d="M49 49C29 66 2 45 10 23Q15 10 30 8C13 30 30 50 52 44Z"/><path d="M45 9V29M35 19H55M31 36H36M33.5 33V39"/>',
 cycle:'<path d="M32 8A24 24 0 1 1 8 32M8 32L4 44M8 32L18 39M32 8L22 5M32 8L26 16"/><path d="M32 20A12 12 0 1 0 32 44Z" fill="#fff"/><path d="M32 20A12 12 0 1 1 32 44"/>',
 notes:'<path d="M22 18L54 10V41M22 18V48M22 26L54 18"/><path d="M22 20L54 12V16L22 24Z" fill="#fff"/><ellipse cx="14" cy="49" rx="8" ry="6" transform="rotate(-25 14 49)" fill="#fff"/><ellipse cx="46" cy="42" rx="8" ry="6" transform="rotate(-25 46 42)" fill="#fff"/>',
 skip:'<path d="M15 12L44 32 15 52Z" fill="#fff"/><path d="M51 11V53" stroke-width="6"/>',
 pause:'<rect x="15" y="10" width="12" height="44" rx="3"/><rect x="37" y="10" width="12" height="44" rx="3"/>',
 play:'<path d="M17 9Q17 6 21 8L56 29Q60 32 56 35L21 56Q17 58 17 53Z"/>',
 fast:'<path d="M6 13L31 30V13L59 32 31 51V34L6 51Z"/>',
 fastest:'<path d="M2 15L22 30V15L42 30V15L63 32 42 49V34L22 49V34L2 49Z"/>',
 more:'<g><circle cx="12" cy="32" r="5"/><circle cx="32" cy="32" r="5"/><circle cx="52" cy="32" r="5"/></g>',
 plus:'<path d="M13 32H51M32 13V51"/>',
 minus:'<path d="M13 32H51"/>',
 x:'<path d="M14 14L50 50M14 50L50 14"/>',
 back:'<path d="M39 12L19 32 39 52"/>',
 next:'<path d="M25 12L45 32 25 52"/>',
 down:'<path d="M12 24L32 44 52 24"/>',
 up:'<path d="M12 40L32 20 52 40"/>',
 arrow:'<path d="M8 32H56M38 15L56 32 38 49"/>',
 menu:'<path d="M10 15H54M10 32H54M10 49H54"/>',
 check:'<path d="M10 35L25 50 55 14"/>',
 home:'<path d="M6 31L32 8 58 31M13 28V55H26V38H38V55H51V28M44 17V11H51V24"/>',
 eye:'<path d="M4 32Q32 -4 60 32Q32 68 4 32Z"/><circle cx="32" cy="32" r="10"/>',
 lock:'<path d="M13 28H51V56H13ZM20 28V19A12 12 0 0 1 44 19V28M32 40V46"/><circle cx="32" cy="40" r="2"/>',
 star:'<path d="M32 6L39 23 58 24 43 37 49 56 32 45 15 56 21 37 6 24 25 23Z"/>',
 target:'<path d="M7 23V8H23M41 8H57V23M57 41V56H41M23 56H7V41"/><circle cx="32" cy="32" r="10"/>',
 flag:'<path d="M13 57V8M13 14Q21 4 34 12T56 11V37Q48 44 34 38T13 39"/>',
 stores:'<path d="M10 14H54V54H10ZM10 24H54M16 24L48 54M48 24L16 54"/>',
 path:'<path d="M8 54L17 38 44 23 49 9H56L52 29 28 46 25 54ZM21 23V9M15 13H30L34 17 30 21H15Z"/>',
 gear:'<path d="M27 5H37L39 13 45 16 53 13 59 24 52 29 52 36 59 41 53 51 45 48 39 51 37 59H27L25 51 18 48 11 51 5 41 12 36V29L5 24 11 13 18 16 25 13Z"/><circle cx="32" cy="32" r="9"/>',
 people:'<circle cx="24" cy="19" r="10"/><path d="M6 53Q8 35 24 35T43 53ZM43 10Q59 18 43 29M47 36Q58 40 58 53H51"/>',
 card:'<path d="M9 10H55V54H9ZM19 22H46M19 33H46M19 44H35"/>',
 help:'<circle cx="32" cy="32" r="26"/><path d="M23 24C23 9 47 13 42 26Q41 30 35 33Q31 35 31 38M31 47V48"/>',
 leaf:'<path d="M9 56L39 26M17 48C5 17 35 18 54 7Q55 59 17 48Z"/>',
 sun:'<circle cx="32" cy="32" r="13"/><path d="M32 4V10M32 54V60M4 32H10M54 32H60M12 12L17 17M47 47L52 52M12 52L17 47M47 17L52 12"/>',
 snow:'<path d="M32 4V60M8 18L56 46M8 46L56 18M25 9L32 16 39 9M25 55L32 48 39 55M8 27L18 24 16 14M48 50L46 40 56 37M8 37L18 40 16 50M48 14L46 24 56 27"/>',
 autumn:'<path d="M32 58V34M32 50L14 52 17 45 6 33 14 31 12 22 24 26 21 11 28 15 32 5 36 15 43 11 40 26 52 22 50 31 58 33 47 45 50 52Z"/>',
 rain:'<path d="M15 36C1 34 4 17 16 18C22 2 41 6 44 17C60 15 64 33 53 36ZM24 44L19 53M36 44L30 56M48 44L43 53"/>',
 wind:'<path d="M7 19H41C55 19 50 4 41 9M9 30H54C64 30 61 20 58 19M5 41H37C52 41 46 60 36 55"/>',
 alert:'<path d="M32 6L60 55H4ZM32 23V36M32 46V47"/>',
 loop:'<path d="M10 33A22 22 0 1 1 19 50M10 33V17M10 33L24 28"/>',
 sound:'<path d="M8 25H18L34 11V53L18 39H8ZM44 22Q54 32 44 42M51 13Q68 32 51 51"/>',
 cross:'<path d="M25 8H39V25H56V39H39V56H25V39H8V25H25Z"/>',
}
async function draw(){
    // Footprints share one quad with a soft strip of trampled grass or snow.
    for(const snow of [false,true]){
        const [dust,print,rim]=snow?['#c7d1dc','#61718c','#f6fbff']:['#d6af71','#795333','#efd69d']
        let body='<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1">'
        for(const [y,a] of [[0,0],[.31,.73],[.55,.93],[.78,.61],[1,0]]){
            body+='<stop offset="'+y+'" stop-color="'+dust+'" stop-opacity="'+a+'"/>'
        }
        body+='</linearGradient></defs><rect width="192" height="56" rx="23" fill="url(#g)"/>'
        for(let i=0;i<5;i++){
            const side=i%2===0?1:-1
            const step='M-8 -4h4v8h-4Zm7 0Q8 -7 9 0Q8 6 -1 4Z'
            body+='<g transform="translate('+(23+i*36)+' '+(28+side*6)+') rotate('+(side*9)+')">'
            body+='<path d="'+step+'" transform="translate(0 2)" fill="'+rim+'"/>'
            body+='<path d="'+step+'" fill="'+print+'" opacity=".84"/></g>'
        }
        await svg(snow?'tracks_snow':'tracks',192,56,body)
    }
    // Compact isometric path intersections. One quad per tile below street zoom.
    for(let mask=0;mask<16;mask++){
        const ends=['104 52','16 8','16 52','104 8']
        const lines=ends.map((end,i)=>mask&(1<<i)?'M60 30L'+end:'').join('')||'M56 30L64 30'
        let body=''
        for(const [w,c,opacity] of [[17,'#856048',.57],[13,'#dbb781',1],[9,'#e5c18d',.75]]){
            body+='<path d="'+lines+'" stroke="'+c+'" opacity="'+opacity+'" stroke-width="'+w+'" fill="none" stroke-linecap="round"/>'
        }
        await svg('lane'+mask,120,60,body)
    }
    for(const [id,path] of Object.entries(glyph)){
        const fill=['pause','play','fast','fastest','more','star'].includes(id)
        await svg('u_'+id,64,64,'<g '+(fill?'fill="#fff"':stroke)+'>'+path+'</g>')
    }
    for (const r of [4,10,18,32]){
        await svg('round'+r,68,68,'<rect x="0" y="0" width="68" height="68" rx="'+r+'" fill="#fff"/>')
    }
    await svg('coinback',96,96,'<circle cx="48" cy="48" r="47" fill="#fff"/>')
    await svg('lozenge',128,64,'<path d="M0 32L64 0 128 32 64 64Z" fill="#fff"/>')
    await svg('tileline',144,72,'<path d="M2 36L72 1 142 36 72 71Z" fill="none" stroke="#fff" stroke-width="2"/>')
    await svg('crest',240,84,'<g stroke="#fff" fill="none" stroke-width="3.75" stroke-linecap="round" stroke-linejoin="round"><path d="M5 73H60L103 21 115 36 133 7 189 73H234M60 73H185M102 72L124 40 133 48 140 38 163 71M92 35L104 44 106 39M124 22L132 29 140 19M44 69V26M32 44L44 26 56 44M28 59L44 39 60 59M25 69L44 50 61 69M206 73V36M196 51L206 36 216 51M192 61L206 46 220 61M191 70L206 55 221 70"/><circle cx="78" cy="23" r="9"/></g>')
    await svg('ornament',256,22,'<path fill="#fff" d="M0 11L110 9 116 11 110 13ZM256 11L146 9 140 11 146 13ZM128 0L138 11 128 22 118 11Z"/>')
    for (const [name,stops] of [['shade',[[0,1],[.54,.94],[.8,.55],[1,0]]],['glow',[[0,1],[.3,.51],[1,0]]],['shadow',[[0,1],[.64,.88],[.87,.41],[1,0]]]]){
        const tag=name==='shade'?'linearGradient':'radialGradient'
        await svg(name,192,192,'<defs><'+tag+' id="g">'+stops.map(([a,b])=>'<stop offset="'+a+'" stop-color="#fff" stop-opacity="'+b+'"/>').join('')+'</'+tag+'></defs><rect width="192" height="192" fill="url(#g)"/>')
    }
    await svg('beam',192,48,'<defs><linearGradient id="g" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset=".49" stop-color="#fff"/><stop offset=".51" stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient></defs><rect width="192" height="48" fill="url(#g)" rx="18"/>')
    await svg('dirt',256,128,'<defs><radialGradient id="g"><stop offset="0" stop-color="#fff"/><stop offset=".7" stop-color="#fff" stop-opacity=".87"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs><rect width="256" height="128" fill="url(#g)"/>')
    // Seamless multi-frequency topography data, in three decorrelated channels.
    let seed=7119
    const random=()=>((seed=(seed*48271)%2147483647)/2147483647)
    const size=1024, area=size**2
    let values=[new Float32Array(area),new Float32Array(area),new Float32Array(area)]
    const smooth=t=>t*t*(3-2*t)
    const add=(a,n,m,weight)=>{
        let grid=Float32Array.from({length:n*m},()=>random()-.5)
        for(let y=0;y<size;y++)for(let x=0;x<size;x++){
            let i=x*n/size,j=y*m/size
            let u=i|0,v=j|0,s=smooth(i-u),t=smooth(j-v)
            let x2=(u+1)%n,y2=(v+1)%m
            a[x+y*size]+=weight*((grid[u+v*n]*(1-s)+grid[x2+v*n]*s)*(1-t)+(grid[u+y2*n]*(1-s)+grid[x2+y2*n]*s)*t)
        }
    }
    for(let i=0;i<7;i++){
        add(values[0],4<<i,4<<i,.84**i)
        add(values[1],13<<i,10<<i,.93**i)
        add(values[2],2<<i,4<<i,.81**i)
    }
    const pix=Buffer.alloc(area*3)
    for(let i=0;i<area;i++){
        pix[3*i]=Math.max(0,Math.min(255,128+values[0][i]*96))
        pix[3*i+1]=Math.max(0,Math.min(255,128+values[1][i]*76+random()*47-23))
        pix[3*i+2]=Math.max(0,Math.min(255,128+values[2][i]*94))
    }
    await sharp(pix,{raw:{width:size,height:size,channels:3}}).png().toFile('assets/art/terrain.png')
    // A cloud with a ragged edge, or a bank of low mist at a shallower aspect.
    const cloud=Buffer.alloc(384*192*4,255)
    for(let y=0;y<192;y++)for(let x=0;x<384;x++){
        const i=y*3*size+x*2+128+size*71
        const ellipse=Math.hypot((x-192)/192,(y-96)/96)
        const noise=.32*values[0][i]+.39*values[2][i]
        const f=Math.max(0,Math.min(1,(1-ellipse)*1.3))
        cloud[(x+y*384)*4+3]=Math.round(Math.min(1,Math.max(0,.12+f+noise))*f*255)
    }
    await sharp(cloud,{raw:{width:384,height:192,channels:4}}).blur(3.4).png().toFile(destination+'vapour.png')
    await svg('drift',64,48,'<path d="M6 37Q15 4 56 11Q50 47 6 37" fill="#fff"/><path d="M3 42Q22 26 47 18" fill="none" stroke="#ae663a" stroke-width="4" stroke-linecap="round"/>')
    await svg('flake',48,48,'<rect width="48" height="48" fill="none"/><path d="M9 27L14 10 29 8 40 22 32 38 15 39Z" fill="#fff" fill-opacity=".88"/>')
}
draw()
