"""Assemble original harbor layers in a clean background process."""
import bpy,sys
from pathlib import Path
base=Path(__file__).resolve().parent.parent
assert bpy.app.background and not bpy.data.filepath
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.name='Rain Harbor • 21h17'
bpy.context.workspace.name='Rain Harbor'
def build(part):
    path=base/'scripts'/(part+'.py')
    exec(compile(path.read_text(),str(path),'exec'),{'__file__':str(path),'__name__':'__main__'})
    print(part,'built, total',len(bpy.data.objects),flush=True)
for part in ['jetty','shed','boat','coast','gear','lamps','weather']:
    build(part)
bpy.context.view_layer.update()
bpy.ops.file.pack_all()
(base/'checks').mkdir(exist_ok=True)
if '--' in sys.argv and 'stage' in sys.argv:
    bpy.ops.wm.save_as_mainfile(filepath=str(base/'checks/HarborSet.blend'),compress=True)
else:
    build('cinema')
    if '--' in sys.argv and 'project' in sys.argv:
        bpy.ops.wm.save_as_mainfile(filepath=str(base/'checks/RainHarbor.blend'),compress=True)
    else:
        build('proof')
