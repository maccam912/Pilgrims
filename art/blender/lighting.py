"""Render only visible glowing surfaces through the production camera.

Every beam, shutter, mullion and pile of snow still occludes the light. This
pass has no indirect bounces. The two radii of bloom are added by the packer.
"""
from studio import ROOT, bpy

OUTLIGHT=ROOT/'art/lights'

def prepare_lights(s):
    OUTLIGHT.mkdir(exist_ok=True)
    s.view_settings.view_transform='Raw'
    s.render.film_transparent=False
    s.render.dither_intensity=0
    s.render.image_settings.color_mode='BW'
    s.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=0
    for obj in bpy.data.objects:
        if obj.type=='LIGHT':
            obj.hide_render=True
    s.cycles.use_denoising=False
    s.cycles.use_adaptive_sampling=False
    s.cycles.samples=6
    s.cycles.max_bounces=0
    return [emission(i) for i in (0,1)]

def emission(value):
    mat=bpy.data.materials.new('Window light' if value else 'Occluder')
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    out=nodes.get('Material Output')
    lamp=nodes.new(type='ShaderNodeEmission')
    lamp.inputs['Color'].default_value=(value,value,value,1)
    mat.node_tree.links.new(lamp.outputs[0],out.inputs[0])
    return mat

def render_light(s,obj,filename,mats):
    found=False
    for slot in obj.material_slots:
        lit=slot.material.name.startswith('!')
        slot.material=mats[int(lit)]
        found=found or lit
    if found:
        s.render.filepath=str(OUTLIGHT/(filename+'.png'))
        bpy.ops.render.render(write_still=True)
