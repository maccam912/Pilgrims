"""Instantiate static TTFs for Defold. Run in a venv with fonttools 4.69.1."""
import subprocess
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

root=Path(__file__).resolve().parents[1]
cache=root/'.tools'/'fonts'
assets=root/'assets'/'fonts'
cache.mkdir(exist_ok=True,parents=True)

def download(name,remote):
    dest=cache/name
    if not dest.exists():
        subprocess.run(['curl','-fsSL','https://raw.githubusercontent.com/google/fonts/main/ofl/'+remote,'-o',str(dest)],check=True)
    return dest
def make(src,family,style,weight,out):
    key=src.lower()
    path=download(src+'.ttf',key+'/'+src+'%5Bwght%5D.ttf')
    license=download(key+'_OFL.txt',key+'/OFL.txt')
    (assets/license.name).write_text(''.join(line.rstrip()+chr(10) for line in license.read_text().splitlines()))
    font=TTFont(path,recalcTimestamp=False)
    static=instantiateVariableFont(font,{'wght':weight},inplace=True)
    full=family+' '+style
    names={1:family,2:style,3:'1.00;'+full,4:full,6:full.replace(' ',''),16:family,17:style,25:family.replace(' ','')}
    for n in static['name'].names:
        if n.nameID in names:
            n.string=names[n.nameID].encode(n.getEncoding())
    static.save(assets/(out+'.ttf'))
    file=assets/(out+'.font')
    lines=file.read_text().splitlines()
    lines[0]='font: "/assets/fonts/'+out+'.ttf"'
    file.write_text('\n'.join(lines)+'\n')
make('Bitter','Pilgrims Text','Regular',494,'regular')
make('Bitter','Pilgrims Text','Bold',735,'bold')
make('Alegreya','Pilgrims Display','Bold',760,'serif')
