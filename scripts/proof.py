import bpy,sys
from pathlib import Path
base=Path(__file__).resolve().parent.parent
s=bpy.context.scene
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['first','880','6']
if not args[0].replace('-', '').replace('_','').isalnum():
    raise ValueError('Use a simple image name')
(base/'renders').mkdir(exist_ok=True)
s.render.resolution_x=int(args[1])
s.render.resolution_y=int(round(s.render.resolution_x*9/16))
s.render.resolution_percentage=100
s.render.filepath=str(base/'renders'/(args[0]+'.png'))
s.cycles.samples=int(args[2])
if len(args)>3 and 'gpu' in args:
    cpref=bpy.context.preferences.addons['cycles'].preferences
    cpref.compute_device_type='METAL'
    for d in cpref.get_devices_for_type('METAL'):
        d.use=d.type=='METAL'
    s.cycles.device='GPU'
else:
    s.cycles.device='CPU'
print('Render',s.render.filepath,flush=True)
bpy.ops.render.render(write_still=True)
