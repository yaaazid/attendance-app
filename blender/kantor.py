import sys;sys.path.insert(0,'/home/user/hadir/d3');from alat3 import *
import alat3
# python kantor.py keadaan:jam,... lebar spp awalan
def bangun(keadaan,jam):
    r=random.Random(4);mulai();malam=jam=='malam';nyala=keadaan=='kerja'
    rumput=mat('rumput','#74d497',.8,0);tanah=mat('tanah','#c98f63',.8,0);jalan=mat('jalan','#f3e2c6',.7);tb=mat('tembok','#f6f3ea',.6);tl=mat('teal','#1f6478',.45,.3);aq=mat('aqua','#6fc3d0',.45,.3);em=mat('emas','#f6bd45',.45,.3);pe=mat('peach','#f29a6c',.5,.2);ky=mat('kayu','#d9a06a',.55);kt=mat('kayu2','#b87a4b',.6);pt=mat('putih2','#ffffff',.45,.2);gl=mat('gelap2','#1b3b47',.4,.4);lt=mat('lantai','#e9c79c',.5,.2);mt=mat('mint','#8fdcb7',.5,.2)
    # pulau
    tabung(0,0,-.42,3.25,.42,rumput,.12,n=160);tabung(0,0,-.95,2.7,.62,tanah,.2,r2=3.1,n=160)
    for a in range(9):
        t=a*.7;bola(2.75*math.cos(t),2.75*math.sin(t),-.8+.1*(a%3),.25+.1*(a%2),tanah)
    # jalan setapak dari pintu ke depan
    for i in range(6):tabung(.95+.16*math.sin(i*.9),-1.35-i*.36,-.02+.004*i,.24-.01*i,.05,jalan,.02)
    # lantai dan dinding (depan terbuka)
    kotak(-.25,.35,0,3.9,2.7,.12,pt,.04);kotak(-.25,.35,.12,3.75,2.55,.03,lt,.01)
    for i in range(1,9):kotak(-2.1+i*.42,.35,.1505,.012,2.5,.002,kt,0)
    H=2.0;kotak(-.25,1.62,.12,3.9,.14,H,tb,.03);kotak(-2.13,.35,.12,.14,2.7,H,aq,.03)
    # jendela belakang
    for x in(-1.25,):
        kotak(x,1.54,.85,1.15,.06,.95,pt,.02);kotak(x,1.51,.91,1.03,.04,.83,mat('kaca_'+jam,{'pagi':'#ffd9b0','siang':'#bfeaf5','sore':'#ffb77d','malam':'#234d66'}[jam],.15,.5,em=.9 if not malam else .25),.01);kotak(x,1.48,.91,.045,.05,.83,pt,.01);kotak(x,1.48,1.3,1.03,.05,.045,pt,.01)
    # atap tipis dan tulisan
    kotak(-.25,1.35,2.12,4.1,.75,.12,tl,.05);kotak(-2.05,.12,2.125,.42,2.28,.12,tl,.05)
    teks('hadirin',-.05,1.0,2.52,.62,mat('tanda'+jam,'#f6bd45',.45,.3,em=1.1 if malam else 0),.055)
    # bintang logo di atap
    for x,z,u,m in((1.55,2.55,.17,em),(-1.72,2.42,.12,pe),(1.25,2.95,.09,mt)):
        v=[];n=48
        for i in range(n):a=i/n*2*math.pi;q=u*(abs(math.cos(a))**3.2+abs(math.sin(a))**3.2)**(-1/3.2)*.0+u*(1/(abs(math.cos(a))**.62+abs(math.sin(a))**.62)**(1/.62));v.append((math.cos(a)*q,math.sin(a)*q))
        me=bpy.data.meshes.new('b');me.from_pydata([(a,-.05,b) for a,b in v]+[(a,.05,b) for a,b in v],[],[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]);o=bpy.data.objects.new('b',me);alat3.S.collection.objects.link(o);o.location=(x,1.0,z);me.materials.append(m)
    # meja kerja
    e=kosong(-1.0,.35,.15,.0);kotak(0,0,.50,1.35,.62,.06,ky,.025,e)
    for x in(-.6,.6):
        for y in(-.24,.24):tabung(x,y,0,.032,.5,pt,0,e)
    kotak(.42,.05,.14,.36,.44,.36,pt,.02,e)
    for z in(.18,.34):kotak(.42,-.175,z,.30,.02,.13,aq,.01,e)
    # layar
    ly=kosong(-.27,.12,.56,-.5,1,e);kotak(0,0,0,.2,.14,.025,pt,.01,ly);kotak(0,0,.02,.05,.03,.12,pt,.01,ly);kotak(0,0,.11,.50,.045,.33,gl,.02,ly);kotak(0,.028,.13,.46,.012,.29,mat('layar'+str(nyala),'#9fe8f0' if nyala else '#16323c',.2,.6,em=2.2 if nyala else 0),0,ly)
    kotak(-.12,-.02+.27,.56,.42,.13,.02,pt,.01,e) if 0 else None
    tabung(.42,-.1,.56,.055,.11,pe,.01,e);kotak(.12,-.16,.56,.22,.16,.035,em,.01,e,.3);kotak(.12,-.16,.595,.19,.14,.03,aq,.01,e,.1)
    # lampu meja
    tabung(-.6,.2,.56,.07,.025,em,.008,e);pipa([(-.6,.2,.58),(-.66,.2,.80),(-.50,.14,1.02)],.014,em,e);tabung(-.46,.12,.94,.10,.10,em,.01,e,r2=.04);bola(-.46,.12,.945,.05,mat('bohlam'+str(nyala),'#ffe2a0',.3,em=18 if nyala else 0),induk=e)
    # kursi: di belakang meja, orangnya menghadap kita
    c=kosong(-.80,.98,.15,-.12);tabung(0,0,0,.2,.04,gl,.01,c);tabung(0,0,.03,.025,.28,gl,0,c);kotak(0,0,.30,.42,.40,.07,pe,.03,c);kotak(0,.2,.42,.40,.07,.46,pe,.03,c)
    # rak dan tanaman
    k=kosong(.35,1.42,.15);kotak(0,.12,0,.86,.04,1.35,kt,.01,k);[kotak(q,0,0,.05,.28,1.35,ky,.012,k) for q in(-.405,.405)];[kotak(0,0,q,.86,.28,.05,ky,.012,k) for q in(0,.42,.84,1.30)]
    for i in range(3):
        x=-.34
        while x<.28:
            w=.045+r.random()*.035;h=.19+r.random()*.1;kotak(x,.0,.05+i*.42,w,.18,h,[tl,em,pe,mt,aq,pt][r.randrange(6)],.006,k);x+=w+.008+(r.random()<.2)*.1
    tabung(.2,0,1.35,.09,.13,pt,.01,k);[bola(.2+.1*math.cos(i*1.3),.08*math.sin(i*1.3),1.55+.03*(i%3),.085,mat('daun','#3fae7a',.6),(1,.7,1.2),k) for i in range(6)]
    # jam dinding
    tabung(.45,1.55,1.75,.0,.0001,pt,0) if 0 else None
    bpy.ops.mesh.primitive_cylinder_add(radius=.2,depth=.05,location=(-.32,1.52,1.72),rotation=(math.pi/2,0,0),vertices=64);alat3._p(bpy.context.object,pt,None);bpy.ops.mesh.primitive_torus_add(location=(-.32,1.50,1.72),rotation=(math.pi/2,0,0),major_radius=.2,minor_radius=.02,major_segments=64);alat3._p(bpy.context.object,tl,None)
    J={'pagi':(8,0),'siang':(12,20),'sore':(17,5),'malam':(20,40)}[jam]
    for a,l,q in(((J[0]%12+J[1]/60)/12,.09,.014),(J[1]/60,.14,.009)):t=a*2*math.pi;pipa([(-.32,1.485,1.72),(-.32+math.sin(t)*l,1.485,1.72+math.cos(t)*l)],q,gl)
    # karpet
    tabung(-1.0,.15,.151,.95,.012,mt,.004)
    # gerbang wajah di samping pintu
    g=kosong(1.35,-.55,0);tabung(0,0,.0,.16,.05,gl,.01,g);tabung(0,0,.03,.035,.95,pt,0,g);kotak(0,0,.95,.32,.07,.46,gl,.03,g);kotak(0,-.037,.985,.26,.01,.39,mat('gerbang','#7fd6af' if nyala else '#f6bd45',.2,.5,em=1.8),.01,g)
    bpy.ops.mesh.primitive_torus_add(location=(1.35,-.60,1.18),rotation=(math.pi/2,0,0),major_radius=.085,minor_radius=.013,major_segments=48);alat3._p(bpy.context.object,pt,None)
    # pohon, semak, bangku, lampu jalan, sepeda
    def pohon(x,y,s,m2):
        q=kosong(x,y,0,0,s);tabung(0,0,0,.07,.7,kt,.01,q,r2=.05)
        for a,b,c2,d in((0,0,1.05,.46),(.26,-.1,.88,.32),(-.27,.05,.9,.34),(.05,-.2,1.32,.32)):bola(a,b,c2,d,m2,(1,1,.95),q)
    dn=mat('daun','#3fae7a',.6);dn2=mat('daun2','#5cc48f',.6);pohon(2.25,.9,1.15,dn);pohon(-2.55,-1.05,.85,dn2);pohon(2.62,-.35,.7,dn2)
    for x,y,s in((-1.6,-1.6,.2),(-1.25,-1.72,.26),(-.9,-1.68,.18),(1.85,1.75,.3),(2.2,-1.35,.2)):bola(x,y,s*.6,s,dn if s>.2 else dn2,(1.1,1,.9))
    for i in range(16):
        a=r.random()*6.28;d=2.55+r.random()*.45;x,y=d*math.cos(a),d*math.sin(a);bola(x,y,.06,.045,[em,pe,pt][i%3])
    b=kosong(-.55,-1.75,0,.12);kotak(0,0,.24,.95,.3,.05,ky,.02,b);kotak(0,.15,.38,.95,.05,.2,ky,.02,b)
    for x in(-.38,.38):kotak(x,0,0,.06,.26,.25,gl,.01,b)
    L=kosong(1.95,-1.75,0);tabung(0,0,0,.09,.06,gl,.01,L);tabung(0,0,.05,.03,1.5,gl,0,L);pipa([(0,0,1.5),(0,-.02,1.68),(-.18,-.04,1.72)],.028,gl,L);bola(-.24,-.04,1.66,.11,mat('jalanan'+jam,'#ffe1a1',.3,em=14 if malam else (2 if jam=='sore' else 0.2)),(1,1,.75),L)
    # orangnya
    if keadaan=='kerja':orang(kosong(-.80,.92,.17,.12,1.18),'duduk',False)
    elif keadaan=='datang':orang(kosong(.95,-1.55,.05,-.2,1.3),'jalan')
    else:orang(kosong(1.02,-2.1,.05,.25,1.3),'melambai')
    # cahaya
    T={'pagi':('#bfe0ee',.62,(-7,-6,5.5),4.2,'#ffd2a0'),'siang':('#d6eef5',.8,(-4,-6,10),4.4,'#fff4e2'),'sore':('#f0c3ae',.55,(8,-5,3.6),5.0,'#ff9a52'),'malam':('#3f6f96',.42,(5,-4,9),.65,'#9cc8ff')}[jam]
    dunia(T[0],T[1]);lampu(T[2],(0,0,.6),T[3],.12,T[4],'SUN');lampu((0,-7,5),(0,0,.8),90 if not malam else 24,6,'#ffffff')
    if nyala:lampu((-.6,.45,2.0),(-.6,.5,0),55 if malam else 30,1.2,'#ffd79a')
    else:lampu((-.6,.45,2.0),(-.6,.5,0),4,1.2,'#bcd8e6')
    if malam:lampu((1.72,-1.8,1.5),(1.6,-1.8,0),26,.1,'#ffcf87','POINT')
if __name__=='__main__':
    w,spp,out=int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]
    for q in sys.argv[1].split(','):
        a,j=q.split(':');f=f'{out}{a}_{j}.png'
        if os.path.exists(f):continue
        bangun(a,j);kamera((9.2,-14.5,9.6),(0,-.12,.62),orto=7.05);siap(w,w,spp,{'pagi':.0,'siang':-.28,'sore':.05,'malam':.35}[j]);foto(f);print('OK',q,flush=True)
