"""Background set. Distances and elevations are in metres, with harbour datum at -0.72."""
import bpy
from math import sin, cos, pi, sqrt
from mathutils import Vector
from random import Random

rng = Random(8094)
u = rng.uniform
tau = 2 * pi
collection = bpy.data.collections.new("04 | Coast")
bpy.context.scene.collection.children.link(collection)
palette = []

def surface(name, color, rough=.7, metal=0, power=0, grain=0):
    m = bpy.data.materials.new('Coast • ' + name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    t = m.node_tree
    p = t.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*color, 1)
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    if power:
        p.inputs['Emission Color'].default_value = (*color, 1)
        p.inputs['Emission Strength'].default_value = power
    if grain:
        coord = t.nodes.new('ShaderNodeTexCoord')
        coord.location = (-850, 140)
        noise = t.nodes.new('ShaderNodeTexNoise')
        noise.location = (-640, 140)
        noise.inputs['Scale'].default_value = grain
        noise.inputs['Detail'].default_value = 4
        noise.inputs['Roughness'].default_value = .7
        tint = t.nodes.new('ShaderNodeValToRGB')
        tint.location = (-350, 180)
        for el, v, pos in zip(tint.color_ramp.elements, (.29, 1.31), (.28, .72)):
            el.position = pos
            el.color = (*(c*v for c in color), 1)
        t.links.new(coord.outputs['Object'], noise.inputs['Vector'])
        t.links.new(noise.outputs['Fac'], tint.inputs['Fac'])
        t.links.new(tint.outputs['Color'], p.inputs['Base Color'])
    palette.append(m)
    return len(palette)-1

crag = surface('Gneiss', (.073, .078, .078), grain=.24)
slate = surface('Shale', (.031, .037, .047), .57, grain=.65)
stone = surface('Shore boulders', (.099, .088, .08), .48, grain=1.25)
heath = surface('Heather', (.039, .052, .027), grain=.43)
fir = surface('Windbreak', (.012, .029, .022))
iron = surface('Oxide primer', (.072, .032, .022), .48, .38)
enamel = surface('Signal red', (.44, .035, .016), .45, .14)
wall = surface('Fired render', (.79, .74, .64), .73, grain=1.52)
block = surface('Quay concrete', (.208, .192, .164), .68, grain=1)
zinc = surface('Shed roof', (.085, .112, .122), .42, .39)
tar = surface('Marine pitch', (.014, .021, .026), .34, .33)
glass = surface('Cold panes', (.024, .069, .082), .21, .42)
windows = [surface('Filament', (1, .472, .163), power=3.2),
           surface('Shaded bulb', (1, .351, .082), power=.97),
           surface('Fluorescent', (.68, .814, 1), power=1.61)]
sodium = surface('Sodium lanterns', (1, .333, .051), power=30)
beacon = surface('Fresnel optic', (1, .79, .52), power=42)
beacon_glass = surface('Lens rings', (1, .628, .257), power=5)
nav_red = surface('Port light', (1, .014, .004), power=12)
nav_green = surface('Starboard light', (.006, 1, .533), power=9)

# Aggregate each landmark into one indexed mesh to keep the viewport light.
class SetPiece:
    def __init__(self):
        self.v, self.f, self.idx, self.smooth = [], [], [], []
    def ring(self, pts):
        first = len(self.v)
        self.v.extend(pts)
        return list(range(first, len(self.v)))
    def face(self, indices, mat, smooth=False):
        self.f.append(indices)
        self.idx.append(mat)
        self.smooth.append(smooth)
    def stitch(self, a, b, mat, smooth=False):
        for i in range(len(a)):
            self.face((a[i-1],a[i],b[i],b[i-1]), mat, smooth)
    def store(self, name):
        m = bpy.data.meshes.new(name)
        m.from_pydata(self.v, [], self.f)
        materials = sorted(set(self.idx))
        for k in materials:
            m.materials.append(palette[k])
        for f, k, smooth in zip(m.polygons, self.idx, self.smooth):
            f.material_index = materials.index(k)
            f.use_smooth = smooth
        m.update()
        ob = bpy.data.objects.new(name, m)
        collection.objects.link(ob)

def box(x,y,z,dx,dy,dz,mat,a=0):
    c,s = cos(a)*.5, sin(a)*.5
    def section(h):
        return g.ring((x+c*i-s*j,y+s*i+c*j,h) for i,j in
                      [(-dx,-dy),(dx,-dy),(dx,dy),(-dx,dy)])
    low,high = section(z-dz*.5),section(z+dz*.5)
    g.stitch(low,high,mat)
    g.face(low[::-1],mat)
    g.face(high,mat)

def cone(x,y,z,bottom,top,height,mat,n=28):
    def section(h,r):
        return g.ring((x+r*cos(tau*i/n),y+r*sin(tau*i/n),h) for i in range(n))
    a,b = section(z,bottom),section(z+height,top)
    g.stitch(a,b,mat,True)
    g.face(a[::-1],mat)
    g.face(b,mat)

def rod(start,end,r,mat,n=6):
    d = (Vector(end)-Vector(start)).normalized()
    v = d.orthogonal().normalized()
    w = d.cross(v)
    offsets = [r*(v*cos(tau*i/n)+w*sin(tau*i/n)) for i in range(n)]
    bot = g.ring([Vector(start)+o for o in offsets])
    top = g.ring([Vector(end)+o for o in offsets])
    g.stitch(bot,top,mat)
    g.face(bot[::-1],mat)
    g.face(top,mat)

def light(name,position,energy,color=(1,.364,.104),radius=.25):
    data = bpy.data.lights.new(name,'POINT')
    data.energy, data.color, data.shadow_soft_size = energy, color, radius
    o = bpy.data.objects.new(name,data)
    o.location = position
    collection.objects.link(o)

def shore_lamp(x,y,z,h,energy):
    rod((x,y,z),(x,y,z+h),.052,zinc)
    rod((x,y,z+h),(x,y-.62,z+h+.13),.043,zinc)
    box(x,y-.64,z+h+.09,.33,.44,.08,tar)
    box(x,y-.64,z+h+.01,.26,.38,.094,sodium)
    light('Quay • sheltered lamp',(x,y-.68,z+h-.17),energy)

def boulder(x,y,z,w,d,h,mat):
    n = rng.randint(5,8)
    a = u(0,pi)
    rim = [(w*cos(a+i*tau/n)*u(.81,1.17), d*sin(a+i*tau/n)*u(.78,1.08)) for i in range(n)]
    prev = None
    slant, roll = u(-.4,.4),u(-.35,.35)
    for level,rad in [(-1,.72),(.19,1),(.91,u(.31,.72))]:
        nxt = g.ring((x+rad*i+level*w*slant,y+rad*j+level*d*roll,
                      z+h*(level+u(-.23,.21))+.15*i) for i,j in rim)
        if prev is not None:
            g.stitch(prev,nxt,mat)
        else:
            g.face(nxt[::-1],mat)
        prev = nxt
    g.face(prev,mat)

def rock():
    return rng.choice((slate,stone,crag,slate))

# Successive headlands frame a narrow opening onto the outer sea.
def headland(sign, origin, distance, span, elevation, depth, key):
    global g
    g = SetPiece()
    n, rows = 160, 16
    freqs = [(u(0,6.3),u(.8,1.5)) for i in range(7)]
    field = []
    for i in range(n+1):
        t = i/n
        x = origin+t*span
        peak = sum(sin(t*7*f*2**k+a)*.48**k for k,(a,f) in enumerate(freqs))
        h = elevation*(.77+.25*peak)*min(1,t*3.7)**.6
        coast = distance+depth*(.18*sin(16*t)+.091*sin(41*t)+.028*sin(120*t))
        col = []
        for j in range(rows+1):
            q = j/rows
            weight = max(0,sin(q*pi))**.71
            z = -1.4+h*weight*(1+.086*sin(26*q+17*t)+u(-.071,.071))
            y = coast+depth*q+u(-.014,.014)*depth
            col.append((sign*(x+u(-.28,.28)*span/n),y,z))
        field.append(g.ring(col))
    for i in range(1,n+1):
        for j in range(1,rows+1):
            vs = [field[i-1][j-1],field[i][j-1],field[i][j],field[i-1][j]]
            if sign<0: vs.reverse()
            mt = heath if j>rng.randint(2,5) else crag
            g.face(vs[:3],mt)
            g.face([vs[0],vs[2],vs[3]],mt)
    if distance<105:
        for _ in range(610):
            x,y,z = g.v[field[rng.randint(2,n)][rng.randint(3,9)]]
            if z<2.5: continue
            h = u(1.2,4.5)
            x,y,z=x+u(-.32,.32),y+u(-.9,.9),z-.88
            if sign<0 or x>.69*(y+5.8):
                cone(x,y,z,h*.23,.015,h,fir,5)
                continue
            # Independently seeded sprays keep every downstream harbour asset fixed.
            branch = Random(distance*10000+_).uniform
            h*=branch(.84,1.08)
            width=h*branch(.152,.258)
            lean=h*branch(-.029,.064)
            root=g.ring([(x+h*.022*cos(i*tau/5),y+h*.022*sin(i*tau/5),z) for i in range(5)])
            tip=g.ring([(x+lean,y,z+h)])[0]
            for i in range(5):
                g.face((root[i-1],root[i],tip),fir)
            phase=branch(0,tau)
            sprays=int(branch(34,47))
            for j in range(sprays):
                q=(j+branch(.1,.97))/sprays
                f=.17+.79*q
                az=phase+2.39996*j+branch(-.29,.29)
                c,s=cos(az),sin(az)
                r=width*(1-.94*q)**.72*branch(.62,1.18)
                w=r*branch(.23,.48)
                cx,cy,cz=x+lean*f,y,z+h*f
                sag=r*branch(.035,.45)
                clump=g.ring([(cx,cy,cz+h*(.12-.085*q)),
                    (cx+.59*r*c-w*s,cy+.59*r*s+w*c,cz-sag*.68),
                    (cx+r*c,cy+r*s,cz-sag),
                    (cx+.52*r*c+w*s,cy+.52*r*s-w*c,cz-sag*.87),
                    (cx,cy,cz-h*(.09-.05*q))])
                a,b,d,e,k=clump
                for tri in ((a,d,b),(a,e,d),(k,b,d),(k,d,e),(a,b,k),(a,k,e)):
                    g.face(tri,fir)
        for i in range(1,120):
            x,y,z = g.v[field[i][0]]
            boulder(x,y-u(.1,2.6),-.65,u(.5,2.3),u(.63,2.3),u(.3,1.8),rock())
    g.store('Sound • '+key)

headland(-1,1.8,148,174,22,64,'distant west range')
headland(1,9,159,185,19,78,'distant east range')
headland(-1,8.7,95,114,16,43,'western headland')
headland(1,24,94,108,14,48,'eastern headland')
headland(-1,20,49,63,9.5,36,'inlet bluff')
headland(1,28,51,56,8.1,38,'outer harbour')

g=SetPiece()
for i in range(82):
    a=i*2.399
    r=((i+1)/82)**.5
    boulder(.05+5.8*r*cos(a),86+4.5*r*sin(a),-.52,1.15+.36*sin(3*a),1.44,2.75-1.55*r,slate)
g.store('Beacon skerry')
# The foreshore is built from successively smaller, angular revetment stone.
g = SetPiece()
for i in range(105):
    x=u(8.1,38)
    base=1.12+1.56*max(0,1-abs(x-16)/8)
    boulder(x,80+u(-2.9,4.1),-.52,u(1.41,3.1),u(1.6,4.8),u(.62,1.03)*base,rock())
for i in range(128):
    x=u(6.6,34)
    boulder(x,75.3+u(-2.4,2.1),-.68,u(.44,1.77),u(.51,1.71),u(.26,1.13),rock())
box(22,79,.38,29,4.5,1.07,slate)
box(20,76,.61,24,.87,.83,block)
box(20,76,1.056,24,.99,.09,stone)
for i in range(74):
    x=u(7.5,33)
    boulder(x,u(75.1,75.65),-.22,u(.59,1.18),u(.52,1.27),u(.54,1.02),rock())
for i in range(13):
    box(7.95+i*.224,76.19,.15+i*.087,.235,1.21,.2,block)
for xx in [8.8,23.7,35.4]:
    shore_lamp(xx,76.1,1,2.54,63)
g.store('Outer mole • riprap and landing')

g = SetPiece()
lx,ly=1.55,86
def drum(z,r1,r2,h,col):
    cone(lx,ly,z,r1,r2,h,col,48)

drum(-.7,2.88,2.66,3.0,block)
drum(2.29,2.53,2.53,.23,wall)
drum(2.52,1.97,1.92,.66,tar)
drum(3.18,1.94,1.86,.1,block)
drum(3.28,1.83,1.54,4.06,wall)
drum(7.34,1.54,1.37,2.38,enamel)
drum(9.72,1.37,1.25,1.68,wall)
drum(11.4,1.35,1.35,.12,wall)
drum(11.52,1.35,1.81,.47,wall)
drum(11.99,1.89,1.89,.16,tar)
drum(12.15,1.21,1.19,.41,enamel)
drum(12.56,1.23,1.23,.11,tar)
drum(12.69,.93,.93,1.29,beacon_glass)
drum(13.03,.948,.948,.62,beacon)
for i in range(9):
    z=12.77+i*.14
    drum(z,.962,.962,.018,iron)
for i in range(12):
    a=i*tau/12
    px,py=lx+1.11*cos(a),ly+1.11*sin(a)
    rod((px,py,12.65),(px,py,14.04),.047,tar)
drum(13.99,1.29,1.29,.13,tar)
drum(14.12,1.27,.71,.54,tar)
drum(14.66,.71,.33,.125,zinc)
drum(14.785,.18,.18,.31,tar)
drum(15.095,.25,.1,.11,tar)
drum(15.2,.044,.015,.79,tar)
light('Lantern room • radiance',(lx-.17,ly-1.23,13.38),86,(1,.7,.35),.42)
light('Tower • inspection lamp',(lx-.63,ly-2.06,3.64),41,(1,.48,.19),.17)
for i in range(20):
    a,b=tau*i/20,tau*(i+1)/20
    p=(lx+1.8*cos(a),ly+1.8*sin(a))
    q=(lx+1.8*cos(b),ly+1.8*sin(b))
    rod((*p,12.13),(*p,13.05),.024,tar)
    for z in (12.47,13.05):
        rod((*p,z),(*q,z),.026,tar)
for z,r,mt in [(5.72,1.66,glass),(8.62,1.458,windows[1]),(10.44,1.326,glass)]:
    for angle in (-.39,.92):
        s,c=sin(angle),cos(angle)
        box(lx+s*r,ly-c*r,z,.43,.12,.73,tar,angle)
        box(lx+s*(r+.07),ly-c*(r+.07),z,.31,.04,.59,mt,angle)
        box(lx+s*(r+.1),ly-c*(r+.1),z-.31,.49,.16,.09,wall,angle)
box(lx-.55,ly-1.69,3.52,.9,.21,1.99,tar,-.31)
box(lx-.61,ly-1.91,4.14,.29,.042,.31,windows[0],-.31)
for i in range(7):
    box(lx-.61,ly-2.16-i*.26,2.44-i*.18,1.46,.29,.38,block)
g.store('East Light • masonry, gallery and Fresnel optic')

def shed(x,y,z,w,d,h,rise,col,lit):
    box(x,y,z+h/2,w,d,h,col)
    front=y-d/2
    for sy in (front,y+d/2):
        face=g.ring([(x-w/2,sy,z+h),(x+w/2,sy,z+h),(x,sy,z+h+rise)])
        g.face(face if sy==front else face[::-1],col)
    for s in (-1,1):
        xx=x+s*(w/2+.17)
        points=g.ring([(x,front-.16,z+h+rise+.08),(xx,front-.16,z+h+.01),
                       (xx,y+d/2+.16,z+h+.01),(x,y+d/2+.16,z+h+rise+.08)])
        g.face(points if s>0 else points[::-1],zinc)
        box(xx,y,z+h,.08,d+.33,.18,tar)
    box(x,y,z+h+rise+.09,.13,d+.36,.1,zinc)
    n=max(3,int(w/1.25))
    for i in range(n):
        cx=x+w*((i+.5)/n-.5)
        if i==0:
            box(cx,front-.04,z+.96,.89,.13,1.9,iron)
        else:
            box(cx,front-.041,z+h*.61,.77,.11,.93,tar)
            if rng.random()<lit or i==1:
                mt=rng.choice(windows)
            else: mt=glass
            for side in (-1,1):
                box(cx+side*.173,front-.11,z+h*.61,.279,.045,.77,mt)
            box(cx,front-.15,z+h*.7,.75,.034,.056,tar)
    box(x+w*.24,y,z+h+rise,.42,.38,1.69,iron)
    box(x+w*.24,y,z+h+rise+.84,.51,.49,.1,tar)

g=SetPiece()
box(20.9,80,1.12,6.46,5.14,1.65,block)
shed(20.9,80,1.94,5.6,4.5,2.85,1.18,wall,.62)
g.store('Keepers cottage')

g=SetPiece()
box(-23.7,74,-.14,42,16,1.72,slate)
box(-23.7,66.24,.57,42,.63,.57,block)
box(-23.7,65.91,.78,42,.21,.16,stone)
for i in range(48):
    x=-3.05-i*.87
    box(x,65.82,.02,.24,.28,1.81,tar)
    if i%3==0:
        cone(x,65.75,.88,.115,.147,.24,tar,9)
for i in range(52):
    x=u(-37,-2.72)
    boulder(x,65.32,-.65,u(.32,1.26),u(.39,.98),u(.14,.84),rock())
for x,w,d,h,r,c in [(-8.5,6.4,7,3.25,1.45,block),(-16.2,8.28,8,4.25,1.66,iron),
                     (-23.6,5.4,5.7,3.36,.91,wall),(-34.3,14,11,5.64,1.26,zinc)]:
    shed(x,69+d/2,.72,w,d,h,r,c,.67)
    box(x+w*.05,68.56,3.81,.29,.61,.21,sodium)
    light('Loft • deck wash',(x+w*.05,68.51,3.51),76)
for xx in [-3.39,-10.57,-19.07,-29.38]:
    shore_lamp(xx,66.31,.77,3.64,110)
for i in range(4):
    x=-14.41-i*3.15
    cone(x,79,.5,1.43,1.43,u(6.8,7.1),block,16)
    cone(x,79,7.26,1.51,.23,.71,zinc,16)
box(-19.12,79,8.26,12,.41,.38,iron)
for i in range(17):
    x=-2.78-i*1.39
    box(x,66.2,1.24,.083,.08,.99,zinc)
box(-13.9,66.2,1.7,22.29,.08,.079,zinc)
g.store('Cooperative • west quay fish sheds')

g=SetPiece()
for i,(x,y,height) in enumerate([(-5.13,64.4,7.43),(-7.94,63.6,9.13),
                                   (-12.63,63,6.97),(-23.37,62.9,10.82)]):
    cone(x,y,-.16,.095,.052,height,tar,8)
    rod((x-1.11,y,height*.69),(x+1.11,y,height*.69),.038,tar)
    for s in (-1,1):
        rod((x+s*1.37,y,1),(x,y,height-.78),.014,tar,4)
        rod((x+s*1.08,y,height*.69),(x,y,height-.53),.012,tar,4)
    rod((x,y,height-.24),(x,y,height+.72),.024,tar,5)
    box(x,y,height-.22,.16,.18,.15,nav_red if i%2 else windows[2])
    box(x,y-.12,.22,3.39,1.14,1.02,iron)
    box(x-.37,y-.22,1.27,1.71,1.25,1.33,block)
    box(x-.37,y-.22,1.96,1.92,1.43,.1,tar)
    for j in range(3):
        box(x-1+j*.57,y-.879,1.48,.46,.1,.58,glass if j else windows[1])
# Paired navigation marks at the harbour entrance.
for x,y,mt in [(-2.94,65.98,nav_red),(7.88,75.96,nav_green)]:
    cone(x,y,.78,.16,.097,1.37,wall,9)
    cone(x,y,2.15,.14,.14,.216,mt,10)
    cone(x,y,2.37,.18,.02,.13,tar,9)
g.store('Fishing basin • mast stays and harbour marks')
