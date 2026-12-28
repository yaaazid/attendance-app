import bpy,math,random,os,sys
from mathutils import Vector
S=None
def mulai():
    global S;bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene;return S
def lin(h):h=h.lstrip('#');return tuple((lambda c:c/12.92 if c<=.04045 else((c+.055)/1.055)**2.4)(int(h[i:i+2],16)/255) for i in(0,2,4))
def mat(n,c='#888888',k=.55,coat=.12,sss=.0,em=0,m=0,alpha=1):
    if n in bpy.data.materials:return bpy.data.materials[n]
    M=bpy.data.materials.new(n);M.use_nodes=True;b=M.node_tree.nodes['Principled BSDF'].inputs;b['Base Color'].default_value=(*lin(c),1);b['Roughness'].default_value=k;b['Coat Weight'].default_value=coat;b['Coat Roughness'].default_value=.25;b['Subsurface Weight'].default_value=sss;b['Subsurface Radius'].default_value=(.1,.04,.02);b['Metallic'].default_value=m;b['Alpha'].default_value=alpha
    if em:b['Emission Color'].default_value=(*lin(c),1);b['Emission Strength'].default_value=em
    return M
def _p(o,m,induk):
    if m:o.data.materials.append(m)
    for p in o.data.polygons:p.use_smooth=True
    if induk:o.parent=induk
    return o
def kotak(x,y,z,w,d,h,m,bev=.03,induk=None,rz=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z+h/2),rotation=(0,0,rz));o=bpy.context.object;o.scale=(w,d,h);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bev:b=o.modifiers.new('b','BEVEL');b.width=min(bev,w*.45,d*.45,h*.45);b.segments=5;b.harden_normals=True
    return _p(o,m,induk)
def bola(x,y,z,r,m,s=(1,1,1),induk=None,rot=(0,0,0)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r,location=(x,y,z),segments=64,ring_count=32,rotation=rot);o=bpy.context.object;o.scale=s;return _p(o,m,induk)
def tabung(x,y,z,r,h,m,bev=.02,induk=None,r2=None,rot=(0,0,0),n=96):
    bpy.ops.mesh.primitive_cone_add(radius1=r,radius2=r if r2 is None else r2,depth=h,location=(x,y,z+h/2),vertices=n,rotation=rot);o=bpy.context.object
    if bev:b=o.modifiers.new('b','BEVEL');b.width=bev;b.segments=5;b.limit_method='ANGLE';b.harden_normals=True
    return _p(o,m,induk)
def pipa(P,r,m,induk=None,tutup=True):
    c=bpy.data.curves.new('p','CURVE');c.dimensions='3D';c.bevel_depth=r;c.bevel_resolution=8;c.use_fill_caps=True;s=c.splines.new('NURBS');s.points.add(len(P)-1);s.order_u=min(4,len(P));s.use_endpoint_u=True;c.resolution_u=20
    for a,b in zip(s.points,P):a.co=(*b,1)
    o=bpy.data.objects.new('p',c);S.collection.objects.link(o);c.materials.append(m)
    if induk:o.parent=induk
    if tutup:
        for q in(P[0],P[-1]):bola(*q,r,m,induk=induk)
    return o
def teks(s,x,y,z,u,m,tebal=.03,rot=(math.pi/2,0,0)):
    c=bpy.data.curves.new('t','FONT');c.body=s;c.font=bpy.data.fonts.load('/home/user/hadir/d3/outfit.ttf',check_existing=True);c.size=u;c.extrude=tebal;c.bevel_depth=.012;c.bevel_resolution=3;c.align_x='CENTER';c.align_y='CENTER';o=bpy.data.objects.new('t',c);o.location=(x,y,z);o.rotation_euler=rot;S.collection.objects.link(o);c.materials.append(m);return o
def kosong(x=0,y=0,z=0,rz=0,sk=1,induk=None):
    e=bpy.data.objects.new('e',None);S.collection.objects.link(e);e.location=(x,y,z);e.rotation_euler=(0,0,rz);e.scale=(sk,)*3;e.parent=induk;return e
def lampu(p,ke,w,sz,c,t='AREA'):
    l=bpy.data.lights.new('l',t);l.energy=w;l.color=lin(c) if isinstance(c,str) else c
    if t=='AREA':l.size=sz
    elif t=='SUN':l.angle=sz
    else:l.shadow_soft_size=sz
    o=bpy.data.objects.new('l',l);o.location=p;o.rotation_euler=(Vector(ke)-Vector(p)).to_track_quat('-Z','Y').to_euler();S.collection.objects.link(o);return o
def dunia(c,k):
    w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;b=w.node_tree.nodes['Background'].inputs;b[0].default_value=(*lin(c),1);b[1].default_value=k
def siap(w,h,spp,exp=0):
    S.render.engine='CYCLES';c=S.cycles;c.samples=spp;c.use_denoising=True;c.use_adaptive_sampling=True;c.adaptive_threshold=.02;c.max_bounces=6;S.render.resolution_x,S.render.resolution_y=w,h;S.render.film_transparent=True;S.view_settings.view_transform='Standard';S.view_settings.exposure=exp;S.render.use_persistent_data=True
def kamera(p,ke,lensa=None,orto=None):
    d=bpy.data.cameras.new('c');k=bpy.data.objects.new('c',d);S.collection.objects.link(k);S.camera=k;k.location=p;k.rotation_euler=(Vector(ke)-Vector(p)).to_track_quat('-Z','Y').to_euler()
    if orto:d.type='ORTHO';d.ortho_scale=orto
    else:d.lens=lensa
    d.clip_end=500;return k
def foto(f):S.render.filepath=f;bpy.ops.render.render(write_still=True)
KULIT='#f2ad82';RAMBUT='#2b2836'
def kepala(e,rinci=True):
    """Kepala menghadap -y, pusat di asal, jari-jari sekitar 1."""
    k=mat('kulit',KULIT,.5,.1,.18);r=mat('rambut',RAMBUT,.42,.3);g=mat('gelap','#221f2c',.15,.9);pu=mat('putih','#ffffff',.3,em=.6)
    bola(0,0,-.03,1,k,(.96,.93,1.02),e);bola(0,-.13,-.46,.72,k,(1.02,.95,.78),e)
    for s in(-1,1):
        bola(s*.95,.06,-.06,.2,k,(.6,.95,1.15),e);bola(s*1.0,.0,-.06,.1,mat('telinga','#dd8d66',.6),(.5,.8,1.2),e)
        bola(s*.34,-.86,.03,.138,g,(.82,.42,1.12),e);bola(s*.34+.042,-.935,.095,.04,pu,(1,.5,1),e)
        pipa([(s*.2,-.90,.27),(s*.34,-.90,.325),(s*.49,-.85,.27)],.030,r,e)
        bola(s*.55,-.715,-.25,.15,mat('pipi','#ee8a72',.6,.05,.2),(1,.3,.72),e)
    bola(0,-.97,-.16,.115,k,(.95,.95,.85),e)
    pipa([(-.25,-.825,-.42),(-.13,-.88,-.525),(.13,-.88,-.525),(.25,-.825,-.42)],.030,mat('mulut','#a03e38',.4,.4),e)
    # rambut: helm lembut dengan jambul bergelombang
    bola(0,.16,.17,1.05,r,(1.0,.97,.98),e)
    for x,y,z,q in((-.62,-.42,.62,.46),(-.22,-.62,.78,.48),(.24,-.60,.80,.46),(.62,-.36,.62,.45),(0,-.30,1.0,.52),(-.5,0,.86,.5),(.5,.05,.88,.48),(-.88,-.1,.32,.34),(.88,-.05,.32,.34)):bola(x,y,z,q,r,(1,1,.8),e)
def orang(e,pose='berdiri',punggung=True):
    """Orang kecil setinggi kira-kira 1.05, menghadap -y."""
    kn=mat('kaos','#f6bd45',.6);cl=mat('celana','#24505e',.65);k=mat('kulit',KULIT,.5,.1,.18);sp=mat('sepatu','#ffffff',.5)
    h=kosong(0,0,.83,0,.2,e);kepala(h)
    b=bola(0,0,.46,.17,kn,(1,.8,1.18),e);tabung(0,0,.6,.05,.1,k,0,e)
    if pose=='duduk':
        for s in(-1,1):pipa([(s*.075,-.02,.33),(s*.08,-.22,.345),(s*.08,-.25,.2),(s*.08,-.25,.05)],.058,cl,e);bola(s*.08,-.29,.03,.06,sp,(1,1.5,.7),e);pipa([(s*.155,0,.55),(s*.2,-.1,.44),(s*.11,-.3,.47)],.042,kn,e);bola(s*.10,-.33,.475,.045,k,(1,1,1),e)
    else:
        for s in(-1,1):pipa([(s*.07,0,.34),(s*.075,(-.05 if s>0 else .05) if pose=='jalan' else 0,.2),(s*.075,(-.13 if s>0 else .13) if pose=='jalan' else 0,.06)],.058,cl,e);bola(s*.075,-.03+((-.13 if s>0 else .13) if pose=='jalan' else 0),.035,.06,sp,(1,1.5,.7),e)
        pipa([(-.15,0,.56),(-.22,-.04,.44),(-.21,-.1,.34)],.042,kn,e);bola(-.21,-.12,.32,.045,k,induk=e)
        if pose=='melambai' or pose=='jalan':pipa([(.15,0,.56),(.26,-.05,.56),(.30,-.08,.70)],.042,kn,e);bola(.31,-.09,.75,.05,k,induk=e)
        else:pipa([(.15,0,.56),(.22,-.04,.44),(.21,-.1,.34)],.042,kn,e);bola(.21,-.12,.32,.045,k,induk=e)
        if punggung:kotak(0,.17,.36,.24,.13,.28,mat('ransel','#e8794a',.6),.05,e)
