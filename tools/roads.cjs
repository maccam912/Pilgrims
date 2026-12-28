// Draw in the plane of the valley. Each branch crosses a tile edge at
// 36 ground units. Neighbouring tiles meet on the same masonry joints.
const sharp = require('../.tools/node_modules/sharp')
const {abs, min, max, floor, hypot} = Math
const size = 176
const clamp = x => min(1,max(0,x))
function rand(i,j) {
    let n = Math.imul(i,64313) ^ Math.imul(j,158863)
    n = Math.imul(n ^ (n>>>15), 0x85ebca6b)
    return ((n ^ (n>>>13))>>>0) / 4294967296
}
function profile(mask,x,y) {
    const ax=abs(x), ay=abs(y)
    // A full centre-to-centre diagonal projects vertically or horizontally.
    if (mask===16 || mask===32) {
        const sign=mask===16 ? 1 : -1
        return abs(x-sign*y)*Math.SQRT1_2
    }
    let d=hypot(x,y)
    if (mask & (x>=0 ? 1 : 2)) d=min(d,ay)
    if (mask & (y>=0 ? 4 : 8)) d=min(d,ax)
    return d
}
function stone(x,y,d,grain,snow) {
    // Twelve courses per tile, with staggered joints and worn corners.
    const row=floor(y/6)
    const u=x+(row&1)*4
    const col=floor(u/8)
    const px=u-col*8-4, py=y-row*6-3
    const nx=abs(px)-2.45, ny=abs(py)-1.5
    const gap=hypot(max(0,nx),max(0,ny))+min(0,max(nx,ny)) - 1.18 + grain*.28
    const light=clamp(-gap*2)
    const bevel=clamp(1.1+gap)*light
    const face=(px+py)<0 ? 41 : -33
    const variation=rand((col+45)%9,(row+48)%12)-.5
    const tint=variation*39 + (d>9 ? 12 : 0)
    const value=grain*9 + (light-1)*61 + face*bevel + tint
    const cool=rand((col+37)%9,(row+46)%12)>.73
    const base=snow ? [166,165,168] : cool ? [177,165,143] : [195,163,125]
    return base.map(c=>c+value)
}
function gravel(x,y,d,grain,snow) {
    // Two slight wheel grooves. Small stones are lit on the uphill side.
    const i=floor(x/5.15),j=floor(y/5.15)
    const px=x-(i+.26+.46*rand(i,j))*5.15
    const py=y-(j+.25+.5*rand(j,i+52))*5.15
    const pebble=rand(i-25,j+82)>.78 && hypot(px*.84,py)<1.07
    const track=clamp(1-abs(d-6.2)*.57)
    const value=grain*18 + (pebble ? px+py<0 ? 42 : -34 : 0)
        -track*14 - d*.69 + 4*Math.sin(x*.47+y*.64)
    return (snow ? [180,161,139] : [224,183,128]).map(c=>c+value)
}
function sample(x,y,mask,paved,snow) {
    // No variation at the end of a branch, to avoid a seam where two
    // different masks meet. Two units of overlap cover subpixel rounding.
    const end=mask===16 ? abs(x+y)/2 : mask===32 ? abs(x-y)/2 : max(abs(x),abs(y))
    if (end>38) return
    const dist=profile(mask,x,y)
    if (dist>18) return
    const grain=rand(floor(2.4*x+99),floor(2.4*y+99))-.5
    const irregular=.69*Math.sin(.62*x+.32*y)+.53*Math.sin(.49*y-.29*x)+grain*1.7
    const edge=dist-11.8+irregular*clamp((34-end)/6)*(paved ? .5 : 1.13)
    if (edge>4) return
    const rock=paved ? stone(x,y,dist,grain,snow) : gravel(x,y,dist,grain,snow)
    const rim=snow ? [249,248,245] : [109,72,40]
    const bank=snow ? [133,150,174] : [91,64,40]
    const side=clamp(.61+.26*(profile(mask,x-.9,y-.8)-dist))
    const cover=clamp(.55-edge*.76), shadow=clamp(.57+(edge-1.3)*.54)
    const alpha=(.48+.52*cover)*clamp((3.95-edge)*.42)*clamp((38-end)*.65)
    const rgb=rock.map((c,i)=>c*cover+(1-cover)*(rim[i]*side*(1-shadow)+bank[i]*(1-side+side*shadow)))
    return [...rgb,alpha]
}
async function roads() {
    for (const paved of [false,true]) for (const snow of [false,true]) {
        const id=(snow?'frost_':'')+(paved?'cobbles':'lane')
        for (const mask of [...Array(16).keys(),16,32]) {
            const width=mask===16 ? 44 : mask===32 ? 220 : size
            const height=mask===16 ? 110 : mask===32 ? 22 : size/2
            const raw={width,height,channels:4}
            const pixels=Buffer.alloc(width*height*4)
            for (let y=0;y<raw.height;y++) for (let x=0;x<width;x++) {
                let r=0,g=0,b=0,a=0
                for (const dx of [.25,.75]) for (const dy of [.25,.75]) {
                    const u=(x+dx-width/2)*72/size,v=(y+dy-height/2)*144/size
                    const c=sample(u+v,v-u,mask,paved,snow)
                    if (!c) continue
                    r+=c[0]*c[3];g+=c[1]*c[3];b+=c[2]*c[3];a+=c[3]
                }
                if (!a) continue
                const pos=(y*width+x)*4
                const rgb=[r,g,b]
                for (let i=0;i<3;i++) pixels[pos+i]=Math.round(min(255,max(0,rgb[i]/a)))
                pixels[pos+3]=Math.round(a*255/4)
            }
            await sharp(pixels,{raw}).png().toFile('assets/ui/'+id+mask+'.png')
        }
    }
}
module.exports=roads
if (require.main===module) roads().catch(error=>{console.error(error);process.exitCode=1})
