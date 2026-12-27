"""blender --background --python art/blender/render.py -- [cabin hall ...] [--winter] [--save]"""
import sys, os
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from buildings import *
from wilds import WILDS
from reeds import CREATURES
from caravan import HALLS,WAGONS
CREATURES.update(WAGONS)
BUILDINGS.update(HALLS)
from industry import WORKS,SITES
from districts import DISTRICTS
from monuments import LANDMARKS
from lighting import prepare_lights,render_light,OUTLIGHT
BUILDINGS.update(LANDMARKS)
BUILDINGS.update(DISTRICTS)
BUILDINGS.update(WORKS)
BUILDINGS.update(SITES)
BUILDINGS.update(WILDS)
BUILDINGS.update(CREATURES)
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
names=[x for x in args if not x.startswith('--')] or list(BUILDINGS)
if '--save' in args and not any(not x.startswith('--') for x in args):
    names=[x for x in BUILDINGS if x not in WILDS and x not in CREATURES and x not in ("hamlet2","hamlet3","streetlamp") and x not in SITES and not (x.startswith(('mill','sawyer')) and x[-2:].isdigit()) and x not in ('greenplot','rootsplot','flaxplot','furrows')]+['fir1','birch','deer']
scene=studio(int(os.environ.get('SAMPLES','12')))
lights=prepare_lights(scene) if '--lights' in args else None
if lights:
    assert '--save' not in args, 'Keep the daylight materials in the studio'
    names=[n for n in names if n not in CREATURES and n not in WILDS and n not in SITES and not n.startswith("walker")]
objects=[]
for name in names:
    for snow in ([False,True] if '--winter' in args and name not in CREATURES and not name.startswith('walker') else [False]):
        key=name+('_snow' if snow else '')
        walking=name.startswith("walker")
        if walking: set_camera(scene,96,128,17,37)
        else: set_camera(scene)
        if '--missing' in args and ((OUTLIGHT if lights else OUT)/(key+'.png')).exists():continue
        m=begin(key,snow)
        BUILDINGS[name]()
        obj=m.finish(.007 if walking else .019)
        if lights:render_light(scene,obj,key,lights)
        elif '--no-render' not in args:render(scene,obj,key)
        obj.hide_render=True
        objects.append(obj)
if '--save' in args:
    cols=math.ceil(math.sqrt(len(objects)))
    rows=math.ceil(len(objects)/cols)
    spacing=6.73
    for i,obj in enumerate(objects):
        obj.hide_render=False
        obj.location=((i%cols-(cols-1)*.5)*spacing,(i//cols-(rows-1)*.5)*spacing,0)
    span=(rows+cols)*spacing/sqrt(2)
    scene.render.resolution_x=2304
    scene.render.resolution_y=1536
    scene.camera.data.ortho_scale=span*1.043
    scene.camera.location=TILT*span+Vector((0,0,2.3))
    scene.camera.data.clip_end=span*3
    bpy.context.preferences.filepaths.save_version=0
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.region_3d.view_perspective='CAMERA'
            area.spaces.active.overlay.show_overlays=False
            area.spaces.active.shading.color_type='MATERIAL'
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art'/'Pilgrims.blend'),compress=True)

    if '--gallery' in args:
        bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.04))
        bpy.context.object.data.materials.append(shade("Meadow","859E60"))
        scene.render.filepath=str(ROOT/'docs'/'village-studio.png')
        bpy.ops.render.render(write_still=True)
