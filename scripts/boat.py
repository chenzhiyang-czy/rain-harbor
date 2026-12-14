"""Rain Harbor — moored inshore trawler. Run inside an existing Blender scene."""
import bpy, bmesh, math
from math import pi, sin, cos
from mathutils import Vector, Euler, Matrix

C = bpy.data.collections.new('03 | Trawler')
bpy.context.scene.collection.children.link(C)
O = Vector((4.45, 0., 0.))

def mat(name, rgb, rough=.45, metallic=0, weather=0, emit=0):
    m=bpy.data.materials.new('Trawler • '+name)
    m.diffuse_color=(*rgb,1)
    m.use_nodes=True
    n=m.node_tree.nodes
    link=m.node_tree.links.new
    bs=n.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*rgb,1)
    bs.inputs['Metallic'].default_value=metallic
    bs.inputs['Roughness'].default_value=rough
    if emit:
        bs.inputs['Emission Color'].default_value=(*rgb,1)
        bs.inputs['Emission Strength'].default_value=emit
    if weather:
        tc=n.new('ShaderNodeTexCoord'); tc.location=(-950,0)
        a=n.new('ShaderNodeTexNoise'); a.location=(-710,0)
        a.inputs['Scale'].default_value=weather
        a.inputs['Detail'].default_value=5.
        a.inputs['Roughness'].default_value=.68
        link(tc.outputs['Object'],a.inputs['Vector'])
        ramp=n.new('ShaderNodeValToRGB'); ramp.location=(-480,90)
        l,h=ramp.color_ramp.elements
        l.position=.265 if not emit else .30
        h.position=.655
        l.color=(*(v*(.40 if not emit else .10) for v in rgb),1)
        h.color=(*(min(v*1.18,1) for v in rgb),1)
        link(a.outputs[0],ramp.inputs[0])
        link(ramp.outputs[0],bs.inputs['Base Color'])
        if emit: link(ramp.outputs[0],bs.inputs['Emission Color'])
        else:
            bump=n.new('ShaderNodeBump'); bump.location=(-210,-210)
            bump.inputs['Strength'].default_value=.24
            bump.inputs['Distance'].default_value=.003
            link(a.outputs[0],bump.inputs['Height'])
            link(bump.outputs[0],bs.inputs['Normal'])
    return m

teal=mat('Atlantic enamel',(.028,.126,.15),.32,.20,4.5)
cream=mat('Chalked ivory',(.72,.64,.465),.38,.11,6)
ink=mat('Midnight blue trim',(.012,.032,.041),.33,.28,8)
deck=mat('Wet nonskid',(.10,.133,.127),.5,.12,16)
boot=mat('Copper bottom',(.205,.042,.022),.44,.12,5)
rust=mat('Iron oxide',(.20,.077,.024),.51,.35,9)
zinc=mat('Galvanized steel',(.35,.405,.408),.28,.77,15)
brass=mat('Bronze fittings',(.405,.22,.063),.25,.67,9)
black=mat('Gasket',(.011,.014,.017),.45,.08,16)
rubber=mat('Wet tire',(.025,.029,.030),.27,.12,24)
hemp=mat('Manila rope',(.36,.247,.12),.68,0,40)
white=mat('White tape',(.83,.793,.69),.39,.14,7)
orange=mat('Lifebuoy',(.82,.109,.012),.33,.08,8)
blue=mat('Fish tub',(.032,.15,.23),.4,.11,13)
glass=mat('Warm wheelhouse', (1,.425,.125),.103,.34,2.8,.93)
sideglass=mat('Wheelhouse shadow',(.81,.284,.059),.18,.38,3.6,.48)
lamp=mat('Deck light', (1.,.53,.207),.22,.12,0,8)
red=mat('Port light',(1,.014,.004),.19,.16,0,7)
green=mat('Starboard light',(.013,.78,.32),.2,.1,0,4)
signal=mat('Beacon',(1,.042,.008),.18,.09,0,9)
def obj(n,d,m=None,p=(0,0,0),rot=(0,0,0)):
    a=bpy.data.objects.new('FV | '+n,d)
    C.objects.link(a); a.location=O+Vector(p)
    if isinstance(rot,Matrix): a.rotation_euler=rot.to_euler()
    else: a.rotation_euler=rot
    if m: d.materials.append(m)
    return a

def mesh(n,v,f,m,smooth=False,p=(0,0,0),rot=(0,0,0)):
    d=bpy.data.meshes.new('FV • '+n); d.from_pydata(v,[],f); d.update()
    if smooth:
        for face in d.polygons: face.use_smooth=True
    return obj(n,d,m,p,rot)

def bevel(o,w):
    if w:
        b=o.modifiers.new('Soft corners','BEVEL')
        b.width=w; b.segments=3; b.harden_normals=True
        b.limit_method='ANGLE'
    return o
def box(n,p,s,m,r=.008,rot=(0,0,0)):
    x,y,z=[i*.5 for i in s]
    return bevel(mesh(n,[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),
                         (-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)],
                     [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m,False,p,rot),r)
def cyl(n,a,b,r,m,r2=None,seg=16,rim=0):
    A=Vector(a); B=Vector(b); V=B-A
    if r2 is None:r2=r
    bm=bmesh.new()
    bmesh.ops.create_cone(bm,cap_ends=True,segments=seg,radius1=r,radius2=r2,depth=V.length)
    for f in bm.faces: f.smooth=len(f.verts)==4
    d=bpy.data.meshes.new(n); bm.to_mesh(d);bm.free()
    return bevel(obj(n,d,m,(A+B)/2,V.to_track_quat('Z','Y').to_matrix()),rim)
def pole(n,p,h,r,m,r2=None,seg=16,rim=0):
    return cyl(n,p,(p[0],p[1],p[2]+h),r,m,r2,seg,rim)
def line(n,pts,r,m):
    d=bpy.data.curves.new(n,'CURVE')
    d.dimensions='3D';d.bevel_depth=r;d.bevel_resolution=2;d.use_fill_caps=True
    s=d.splines.new('POLY');s.points.add(len(pts)-1)
    for i,v in enumerate(pts):s.points[i].co=(*v,1)
    return obj(n,d,m)
def rope(n,a,b,r,m,sag=.06):
    A=Vector(a);B=Vector(b)
    return line(n,[A.lerp(B,t/24)-Vector((0,0,4*sag*(t/24)*(1-t/24))) for t in range(25)],r,m)
def ring(n,p,R,r,m,rot=(0,0,0),start=0,end=2*pi):
    M=48 if end-start>5 else 10
    N=12
    v=[];f=[]
    for i in range(M+1):
        a=start+(end-start)*i/M
        for j in range(N):
            b=2*pi*j/N
            v.append(((R+r*cos(b))*cos(a),(R+r*cos(b))*sin(a),r*sin(b)))
            k=i*N+j;l=i*N+(j+1)%N
            if i<M:f.append((k,k+N,l+N,l))
    return mesh(n,v,f,m,True,p,rot)
def glow(n,p,power,r,rgb):
    d=bpy.data.lights.new(n,'POINT');d.energy=power;d.color=rgb;d.shadow_soft_size=r
    return obj(n,d,None,p)

# Hull stations are (distance down the berth, half beam, sheer). The
# bow has a raked stem, pronounced flare, a hard chine and a level boot top.
stations=[(3.69,.026,.74),(4.03,.50,.63),(4.60,.972,.50),(5.30,1.263,.368),
          (6.28,1.407,.29),(7.6,1.455,.245),(9.5,1.41,.238),(10.8,1.325,.278),(11.62,1.20,.345)]
def station(t):
    i=min(len(stations)-2,int(t));u=t-i
    a,b,c,d=[Vector(stations[min(max(0,j),len(stations)-1)]) for j in (i-1,i,i+1,i+2)]
    return b+.5*u*((c-a)+u*((2*a-5*b+4*c-d)+u*(3*(b-c)+d-a)))
def point(t,s,z=0,x=0):
    y,w,h=station(t);return (s*(w+x),y,h+z)
steps=[i/10 for i in range(81)]
def planking(t,s):
    y,w,h=station(t)
    return [(s*w*k,y+dy*max(0,1-t/3)**2,z) for k,dy,z in
            [(1,0,h),(1,.017,h-.14),(.998,.025,h-.17),(.995,.038,h-.218),
             (.957,.21,-.496),(.94,.245,-.582),(.937,.265,-.629),(.902,.358,-.78),
             (.79,.466,-1.022),(.39,.589,-1.22),(0,.68,-1.33)]]
def loft(n,rows,mats,flip=False):
    v=sum(rows,[]); f=[]; N=len(rows[0])
    for i in range(len(rows)-1):
        for j in range(N-1):
            k=i*N+j
            face=(k,k+1,k+N+1,k+N)
            f.append(face[::-1] if flip else face)
    o=mesh(n,v,f,mats[0],True)
    for m in mats[1:]:o.data.materials.append(m)
    for i,f in enumerate(o.data.polygons): f.material_index=min(i%(N-1),len(mats)-1)
    return o
for s in (-1,1):
    loft('Flared steel topsides',[planking(t,s) for t in steps],
         [teal,cream,teal,teal,ink,cream,boot,boot,boot,boot],s<0)
    loft('Inside bulwark',[[point(t,s),point(t,s,-.024,-.056),
           (s*(station(t)[1]-.056),station(t)[0],.054)] for t in steps],[cream,deck],s>0)
    for label,r,z,x,m in [('Cap rail',.049,0,0,cream),('Rub rail',.064,-.222,.012,black),
                         ('Rub strip',.016,-.215,.073,zinc),('Cove stripe',.012,-.105,.003,cream)]:
        line(label,[point(t,s,z,x) for t in steps],r,m)
    for i in range(12):
        t=1.94+i*.53
        x,y,z=point(t,s,0,-.069)
        pole('Frame knee',(x,y,.052),z-.05,.028,cream)
    for i in range(7):
        x,y,z=point(3.8+i*.57,s,-.325,-.008)
        box('Scupper',(x,y,z),(.032,.188,.05),ink,.016)
for t in (0,8):
    loft('Transom and stem',[planking(t,s) for s in (-1,1)],[teal,cream,teal,teal,ink,cream,boot],t==0)
    line('End rail',[point(t,-1),point(t,1)],.049,cream)
deckpts=[(s*(station(t)[1]-.02),station(t)[0],.057) for s in (1,-1) for t in (steps if s==1 else steps[::-1])]
mesh('Working deck',deckpts,[tuple(range(len(deckpts)))],deck)
line('Stem band',[(0,y-.012,z) for x,y,z in planking(0,1)],.038,ink)
# Foredeck rail and anchor windlass
for s in (-1,1):
    for h,r in ((.47,.021),(.22,.013)):
        line('Bow pulpit',[point(t/10,s,h,-.032) for t in range(0,39)],r,zinc)
    for t in (.13,1.45,2.58,3.8):
        cyl('Stanchion',point(t,s,0,-.032),point(t,s,.47,-.032),.02,zinc)
    for t in (4.32,5.23,6.26,7.16,8.):
        cyl('Stanchion',point(t,s,0,-.032),point(t,s,.425,-.032),.016,zinc)
    line('Side rail',[point(t/10,s,.425,-.032) for t in range(43,81)],.017,zinc)
    line('Stern guard',[point(8,s,.426,-.032),(0,11.62,.77)],.017,zinc)
box('Fore hatch',(0,5.41,.258),(1.13,.84,.405),teal,.052)
box('Fore hatch seal',(0,5.41,.454),(1.20,.91,.046),ink,.02)
box('Fore hatch lid',(0,5.41,.494),(1.21,.92,.054),cream,.018)
for x in (-.44,.44):
    box('Hinge',(x,5.85,.516),(.16,.063,.046),brass)
for i in range(6):ring('Rope coil',(.12,5.4,.545+i*.023),.269-i*.012,.017,hemp)
pole('Windlass base',(0,4.53,.057),.37,.18,ink)
cyl('Windlass drum',(-.287,4.53,.457),(.287,4.53,.457),.135,zinc,seg=24)
for x in (-.255,-.13,.13,.255):
    cyl('Windlass flange',(x-.019,4.53,.457),(x+.019,4.53,.457),.17,brass)
line('Anchor rode',[(0,4.53,.56),(0,3.8,.824),(0,3.64,.76),(0,3.68,.34)],.034,rust)
for i in range(5):
    ring('Anchor chain',(0,3.625,.61-.066*i),.046,.01,zinc,(pi/2,0,(i%2)*pi/2))
# Dark mooring tires, lashing knots and painter lines
for j,t in enumerate((2.92,4.3,5.81,7.39)):
    x,y,z=point(t,-1,-.394,.17)
    a=.20 if j==0 else -.052*j
    rot=(0,pi/2,a)
    ring('Tire fender',(x,y,z),.259,.098,rubber,rot)
    for off in (.068,.087):
        ring('Sidewall bead',(x-off,y,z),.245,.009,black,rot)
    for side in (-1,1):
        line('Fender lashing',[point(t+side*.13,-1,.021,-.082),(x+.08,y+side*.142,z+.217),
              (x-.042,y+side*.122,z+.137),(x-.068,y+side*.107,z+.169),point(t+side*.13,-1,.052)],.014,hemp)
for t,target in ((2.12,(-2.45,3.50,.34)),(7.72,(-2.45,11.50,.345))):
    x,y,z=point(t,-1,.06,-.019)
    for off in (-.075,.075):
        pole('Cleat leg',(x,y+off,z-.046),.096,.031,brass)
    cyl('Horn cleat',(x,y-.209,z+.058),(x,y+.209,z+.058),.032,zinc)
    rope('Mooring warp',(x,y,z+.012),target,.028,hemp,.19)
    rope('Return warp',(x,y+.058,z+.019),(target[0],target[1]+.074,target[2]-.027),.021,hemp,.24)
    ring('Dock eye',target,.112,.025,hemp)
# Wheelhouse, sloping storm windows, brow, gaskets and wipers
box('Cabin plinth',(0,7.59,.164),(2.14,2.69,.246),ink,.073)
box('Cabin lower',(0,7.59,.662),(2.07,2.57,1.075),cream,.078)
for z,depth,h,m in ((.301,2.602,.143,teal),(.388,2.608,.018,brass),(1.134,2.668,.068,ink)):
    box('Cabin trim',(0,7.59,z),(2.12,depth,h),m,.024)
verts=[(x,y,z) for z,front in ((1.15,6.3),(2.02,6.144)) for x,y in
       ((-1.032,front),(1.032,front),(1.032,8.86),(-1.032,8.86))]
# The forward face is open. Raked mullions surround three recessed interior bays.
mesh('Bridge shell',verts,[(0,3,2,1),(4,5,6,7),(1,2,6,5),(2,3,7,6),(3,0,4,7)],cream)
pane=mat('Salt-streaked windscreen',(.104,.125,.131),.105,.34,16)
nt=pane.node_tree
mix=nt.nodes.new('ShaderNodeMixShader');mix.location=(365,225)
mix.inputs[0].default_value=.124
clear=nt.nodes.new('ShaderNodeBsdfTransparent'); clear.location=(104,350)
nt.links.new(clear.outputs[0],mix.inputs[1])
nt.links.new(nt.nodes['Principled BSDF'].outputs[0],mix.inputs[2])
nt.links.new(mix.outputs[0],nt.nodes['Material Output'].inputs['Surface'])
backlight=[mat('Port bulkhead',(.94,.371,.098),.52,.17,2.55,.79),
           mat('Helm bulkhead',(1,.42,.135),.51,.14,2.78,.98),
           mat('Starboard bulkhead',(.804,.278,.061),.54,.16,2.5,.58)]
slope=Matrix.Rotation(.177,3,'X')
def wp(x,y,z):
    return Vector((0,6.181,1.578))+slope@Vector((x,y,z))
def inset(name,x,y,z,w,d,h,m=ink,b=.004):
    box(name,wp(x,y,z),(w,d,h),m,b,slope)
for x in (-1.002,-.329,.329,1.002):
    inset('Bridge mullion',x,.076,0,.068 if abs(x)>.9 else .037,.111,.871,cream)
for s in (-1,1):
    inset('Bridge header',0,.069,s*.408,2.045,.102,.075,cream)
for i,x in enumerate((-.658,0,.658)):
    inset('Illuminated inner bulkhead',x,.216,0,.664,.022,.806,backlight[i],.008)
    # A single thin front surface retains specular reflections without double refraction.
    mesh('Raked windscreen',[wp(x+u,.005,v) for u,v in ((-.287,-.346),(.287,-.346),(.287,.346),(-.287,.346))],
         [(0,1,2,3)],pane)
    for s in (-1,1):
        inset('Windscreen gasket',x+.300*s,.025,0,.031,.048,.757,black,.008)
        inset('Windscreen gasket',x,.025,s*.361,.584,.048,.037,black,.008)
        inset('Reveal',x+.307*s,.139,0,.027,.146,.71,ink)
    inset('Instrument console',x,.128,-.328,.588,.147,.111,ink,.011)
    inset('Console rim',x,.118,-.275,.585,.146,.018,black)
    if i==0:
        # Chart plotter on a U-bracket with a coiled lead to the overhead radio.
        inset('Plotter bracket',x+.057,.13,-.251,.043,.053,.06)
        inset('Chart plotter',x+.057,.129,-.16,.223,.065,.141,black,.013)
        inset('Plotter backplate',x+.057,.091,-.16,.171,.017,.084,ink)
        line('Plotter cable',[wp(x+u,.132,v) for u,v in ((.132,-.172),(.176,-.216),(.172,-.29))],.008,black)
        inset('VHF radio',x+.075,.127,.317,.222,.096,.093,ink,.011)
        line('Microphone loop',[wp(x+.103+.082*cos(a),.112+.008*sin(26*a),.281-.185*sin(a)) for a in [pi*j/54 for j in range(55)]],.007,black)
        inset('Hand mike',x+.186,.104,.23,.044,.047,.086,black,.009)
    elif i==1:
        # Stainless steering wheel; the console hides the lower portion of its rim.
        hub=wp(x+.049,.117,-.245)
        wheelrot=slope@Matrix.Rotation(pi/2,3,'X')
        ring('Helm wheel',hub,.153,.013,black,wheelrot)
        for j in range(5):
            a=2*pi*j/5+.32
            cyl('Wheel spoke',hub,hub+wheelrot@Vector((.15*cos(a),.15*sin(a),0)),.008,ink)
        cyl('Helm boss',wp(x+.049,.059,-.245),wp(x+.049,.16,-.245),.044,ink)
        inset('Compass pedestal',x+.221,.143,-.255,.099,.074,.053,black)
    else:
        inset('Sounder bracket',x-.061,.123,-.236,.04,.05,.092,ink)
        inset('Sounder',x-.061,.134,-.139,.19,.069,.137,black,.014)
        for j in range(2):
            u=x+.112+.044*j
            cyl('Throttle lever',wp(u,.091,-.284),wp(u+.029,.109,-.173+.026*j),.009,ink)
            cyl('Throttle grip',wp(u+.029,.084,-.173+.026*j),wp(u+.029,.129,-.173+.026*j),.02,black)
        inset('Overhead electronics',x+.116,.144,.319,.249,.094,.091,black,.011)
    cyl('Wiper spindle',(x,6.116,1.934),(x,6.083,1.933),.029,zinc)
    cyl('Wiper arm',(x,6.083,1.933),(x-.131,6.154,1.50),.009,black)
    cyl('Wiper blade',(x-.079,6.119,1.748),(x-.185,6.209,1.273),.016,black)
for s in (-1,1):
    for j,(y,w) in enumerate(((6.684,.689),(7.442,.684),(8.305,.79))):
        box('Side window seal',(s*1.042,y,1.58),(.037,w,.774),ink,.014)
        box('Side window',(s*1.065,y,1.58),(.017,w-.067,.691),sideglass if j else glass,.008)
        box('Sliding sash',(s*1.08,y+.089,1.58),(.014,.023,.693),zinc,.004)
    box('Wheelhouse door',(s*1.063,8.30,.723),(.04,.817,.857),teal,.016)
    box('Door lining',(s*1.091,8.305,.727),(.023,.694,.745),cream,.011)
    cyl('Grab rail',(s*1.139,8.749,.515),(s*1.139,8.749,1.73),.019,zinc)
    cyl('Door handle',(s*1.144,8.36,.983),(s*1.144,8.59,.983),.018,brass)
    for j in range(6):box('Vent',(s*1.05,6.78,.573+.067*j),(.051,.481,.035),ink,.01)
for i in range(5):
    box('Front vents',(.518,6.288,.55+i*.067),(.59,.073,.038),ink,.01)
for size,z,h,m in (((2.363,3.099),2.038,.116,ink),((2.403,3.116),2.114,.063,cream),((2.251,2.936),2.162,.078,teal)):
    box('Bridge roof',(0,7.479,z),(*size,h),m,.031)
for s in (-1,1):
    box('Nav light shield',(s*1.106,6.429,2.23),(.198,.43,.085),ink,.032)
    pole('Sidelight',(s*1.11,6.324,2.272),.115,.068,red if s<0 else green)
    pole('Nav cap',(s*1.11,6.324,2.387),.018,.081,ink)
    line('Roof handrail',[(s*.948,6.76,2.171),(s*.948,6.76,2.31),(s*.948,8.731,2.31),(s*.948,8.731,2.171)],.017,zinc)
glow('Port sidelight',(-1.205,6.27,2.331),1.45,.072,(1,.023,.006))
for p,rot in (((-.526,6.19,.731),(pi/2,0,0)),((-1.143,7.522,.76),(0,pi/2,0))):
    ring('Lifebuoy',p,.292,.074,orange,rot)
    for j in range(4):
        a=j*pi/2+.56
        ring('Reflective tape',p,.294,.076,white,rot,a-.169,a+.169)
    ring('Grab line',p,.393,.009,hemp,rot)
# Foredeck tungsten lamp with cage
box('Deck lamp hood',(0,5.959,1.963),(.339,.236,.081),ink,.035)
box('Deck lamp lens',(0,5.928,1.907),(.257,.166,.075),lamp,.031)
for x in (-.097,-.045,.045,.097):
    line('Lamp grille',[(x,5.833,1.967),(x,5.829,1.858),(x,6.017,1.858)],.007,zinc)
glow('Foredeck practical',(0,5.779,1.812),36,.226,(1,.484,.19))
glow('Wheelhouse spill',(-1.294,6.992,1.53),15,.442,(1,.404,.135))
# Tapering mast, stays, yardarm, radar scanner, antennae, exhaust
pole('Mast shoe',(0,7.633,2.196),.221,.137,ink,.107)
pole('Mast',(0,7.633,2.298),2.643,.074,cream,.031)
for z,width in ((3.19,.963),(4.006,.619)):
    cyl('Yardarm',(-width,7.633,z),(width,7.633,z),.036,cream)
    for s in (-1,1):
        cyl('Mast brace',(0,7.633,z-.299),(width*s*.758,7.633,z),.018,zinc)
        pole('Yard cap',(s*width,7.633,z-.049),.107,.057,ink)
    pole('Mast collar',(0,7.633,z-.076),.141,.08,zinc)
for s in (-1,1):
    rope('Forestay',(s*1.217,5.559,.829),(0,7.633,4.657),.008,zinc,.043)
    rope('Shroud',(s*1.27,11.07,.731),(s*.536,7.633,4.02),.009,black,.121)
    rope('Radio cable',(s*.891,7.633,3.18),(s*.919,8.536,2.281),.01,black,.078)
    pole('VHF aerial',(s*.923,7.633,3.21),1.153 if s>0 else .738,.011,zinc,.004)
    cyl('Flood bracket',(s*.719,7.633,3.168),(s*.719,7.633,3.05),.023,black)
    box('Work light casing',(s*.719,7.626,2.993),(.26,.155,.162),ink,.031,(-.22,0,0))
    box('Work light glazing',(s*.719,7.541,2.99),(.208,.026,.102),zinc,.007,(-.22,0,0))
pole('Masthead socket',(0,7.633,4.899),.081,.077,ink)
pole('Masthead beacon',(0,7.633,4.98),.138,.064,signal)
pole('Masthead cap',(0,7.633,5.118),.027,.074,ink)
glow('Red masthead',(0,7.536,5.048),1.5,.081,(1,.034,.01))
box('Radar stand',(0,6.646,2.268),(.468,.439,.198),cream,.04)
pole('Radar drive',(0,6.646,2.347),.154,.139,zinc)
box('Radar scanner',(0,6.646,2.567),(1.423,.17,.156),cream,.043,(0,0,-.207))
pole('Stack',(.695,8.55,2.17),1.024,.107,ink,.094,24)
for z in (2.338,2.966):pole('Stack clamp',(.695,8.55,z),.042,.115,zinc)
cyl('Exhaust',(.695,8.55,3.112),(.695,8.763,3.218),.095,black)
pole('GPS base',(-.702,8.613,2.19),.376,.032,zinc)
pole('GPS dome',(-.702,8.613,2.53),.154,.135,cream,.078,24,.02)
# Stern net hauler, catch boxes and stowed boom
for s in (-1,1):
    pole('A-frame foot',(s*1.112,10.691,.072),.403,.11,teal)
    cyl('Net gantry',(s*1.112,10.691,.131),(s*.984,10.948,2.438),.058,cream)
    cyl('Gantry brace',(s*1.12,9.741,.297),(s*1.033,10.847,1.771),.036,zinc)
    cyl('Gantry knee',(s*1.012,10.906,2.02),(s*.582,10.951,2.428),.044,cream)
cyl('Gantry beam',(-1.12,10.95,2.439),(1.12,10.95,2.439),.067,cream)
rope('Boom lift',(0,7.633,4.644),(0,10.954,2.502),.015,zinc,.113)
rope('Power feed',(-.79,9.0,2.072),(-.95,10.945,2.459),.016,black,.297)
pole('Stern lamp',(0,10.95,2.311),.104,.072,lamp)
glow('Aft lamp',(0,10.88,2.227),24,.173,(1,.508,.211))
cyl('Net drum',(-.747,10.571,.785),(.747,10.571,.785),.354,teal)
for x in (-.697,.697):
    cyl('Net reel flange',(x-.028,10.571,.785),(x+.028,10.571,.785),.47,ink,seg=32)
    pole('Winch support',(x,10.571,.092),.745,.108,teal)
for j in range(17):
    ring('Coiled net',(-.591+.074*j,10.571,.785),.369+.017*sin(j*2.9),.046,deck,(0,pi/2,0))
for j in range(3):
    z=.23+.296*j
    box('Fish crate',(-.765,9.564,z),(.618,.684,.289),blue,.032)
    box('Rim',(-.765,9.564,z+.124),(.643,.709,.052),cream,.012)
    box('Handhold',(-1.079,9.564,z+.037),(.026,.237,.057),ink,.011)
