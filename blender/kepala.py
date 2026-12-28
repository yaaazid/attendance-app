import sys;sys.path.insert(0,'/home/user/hadir/d3');from alat3 import *;import alat3
mulai();e=kosong();kepala(e);kn=mat('kaos','#f6bd45',.6)
b=kosong();tabung(0,.12,-1.62,.36,.75,mat('kulit',KULIT,.5,.1,.18),0,b);bola(0,.22,-2.55,1.25,kn,(1.16,.72,.92),b);bpy.ops.mesh.primitive_torus_add(location=(0,.1,-1.45),major_radius=.44,minor_radius=.085,major_segments=80,minor_segments=24);o=bpy.context.object;o.rotation_euler=(.14,0,0);alat3._p(o,mat('kerah','#e8a32c',.6),b)
dunia('#cfe6ea',.55);lampu((-5,-6,6),(0,0,0),620,3.5,(1,.93,.84));lampu((6,-4,2),(0,0,0),190,4,(.75,.93,1));lampu((3,6,4),(0,0,.4),520,2.5,(1,.86,.66));kamera((0,-11,.1),(0,0,-.35),70)
N=int(sys.argv[2]);siap(560,680,int(sys.argv[3]),-.02);out=sys.argv[4]
for i in ([int(x) for x in sys.argv[1].split(',')] if ',' in sys.argv[1] else range(*map(int,sys.argv[1].split(':')))):
    t=-1+2*i/(N-1);e.rotation_euler=(0,.05*t,.72*t);foto(f'{out}_{i:02d}.png');print('OK',i,flush=True)
