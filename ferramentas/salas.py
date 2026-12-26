"""Monta as 8 salas no Blender, calcula a iluminação (lightmap) e exporta para o Godot.
Saída: jogo/salas/modelos/<sala>.glb + <sala>_luz*.png + saida/salas.json
uso: python salas.py [amostras] [tamanho] [sala,sala]"""
import bpy,bmesh,math,sys,os,random,json,time
import numpy as np,cv2
from mathutils import Vector,Matrix
from limpar_ruido import denoise
AQUI=os.path.dirname(os.path.abspath(__file__));TEX=os.path.join(AQUI,'texturas','');OUT=os.path.join(AQUI,'..','jogo','salas','modelos','');os.makedirs(OUT,exist_ok=True)
S=None;M={};IM={};CAM={};LUZ=[];SALA={};DOOR={}
def reset():
    global S
    bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene;M.clear();IM.clear();LUZ.clear();SALA.clear();DOOR.clear();CAM.clear();random.seed(7)
    S.render.engine='CYCLES';c=S.cycles;c.device='CPU';c.use_denoising=False;c.max_bounces=5;c.diffuse_bounces=4;c.sample_clamp_indirect=4;c.caustics_reflective=False
    w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;b=w.node_tree.nodes['Background'];b.inputs[0].default_value=(.02,.025,.05,1);b.inputs[1].default_value=.25
def img(n):
    if n not in IM:IM[n]=bpy.data.images.load(TEX+n)
    return IM[n]
def lin(c):return tuple(((v/255)/12.92 if v/255<=.04045 else ((v/255+.055)/1.055)**2.4) for v in c)+(1,)
def mat(c=(128,128,128),r=.6,m=0,g=.6,e=0,tex=None,alpha=False):
    k=(c,e,tex)
    if k in M:return M[k]
    x=bpy.data.materials.new('m');x.use_nodes=True;t=x.node_tree;b=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED');b.inputs['Roughness'].default_value=1;b.inputs['Specular IOR Level'].default_value=0;b.inputs['Base Color'].default_value=lin(c)
    if tex:
        i=t.nodes.new('ShaderNodeTexImage');i.image=img(tex);uv=t.nodes.new('ShaderNodeUVMap');uv.uv_map='UVMap';t.links.new(uv.outputs[0],i.inputs[0]);t.links.new(i.outputs[0],b.inputs['Base Color'])
    if e:b.inputs['Emission Color'].default_value=lin(c);b.inputs['Emission Strength'].default_value=e
    x['cor']=list(lin(c)[:3]);x['e']=float(e);x['tex']=(tex or '').replace('.png','');M[k]=x;return x
def TELA(*a):
    o=quad(*a);o['din']='tela';return o
def mesh(v,f,m,uv=None,smooth=False):
    me=bpy.data.meshes.new('o');me.from_pydata(v,[],f)
    if uv:
        l=me.uv_layers.new()
        for i,u in enumerate(uv): l.data[i].uv=u
    if smooth: me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    o=bpy.data.objects.new('o',me);S.collection.objects.link(o)
    if m: me.materials.append(m)
    return o
def quad(a,b,c,d,m,uv=((0,0),(1,0),(1,1),(0,1))): return mesh([a,b,c,d],[(0,1,2,3)],m,uv)
def box(x,y,z,sx,sy,sz,m,rz=0,bev=.012):
    v=[(i*sx/2,j*sy/2,k*sz/2) for i in(-1,1) for j in(-1,1) for k in(-1,1)]
    o=mesh(v,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],m);o.location=(x,y,z);o.rotation_euler.z=rz
    if bev: q=o.modifiers.new('b','BEVEL');q.width=min(bev,min(sx,sy,sz)*.3);q.segments=2
    return o
def cyl(a,b,r,m,n=20,r2=None):
    a=Vector(a);b=Vector(b);d=b-a;q=d.to_track_quat('Z','Y');r2=r if r2 is None else r2;v=[];f=[]
    for i in range(n):
        t=2*math.pi*i/n;v.append(a+q@Vector((r*math.cos(t),r*math.sin(t),0)));v.append(b+q@Vector((r2*math.cos(t),r2*math.sin(t),0)))
    for i in range(n): j=(i+1)%n;f.append((2*i,2*j,2*j+1,2*i+1))
    f+= [tuple(range(0,2*n,2))[::-1],tuple(range(1,2*n,2))]
    return mesh(v,f,m)
def sph(x,y,z,r,m,sz=1):
    v=[];f=[];n=24;k=14
    for i in range(k+1):
        for j in range(n): a=math.pi*i/k;b=2*math.pi*j/n;v.append((x+r*math.sin(a)*math.cos(b),y+r*math.sin(a)*math.sin(b),z+r*sz*math.cos(a)))
    for i in range(k):
        for j in range(n): f.append((i*n+j,(i+1)*n+j,(i+1)*n+(j+1)%n,i*n+(j+1)%n))
    return mesh(v,f,m,smooth=True)
def light(kind,p,e,c=(255,214,160),size=.3,to=None,ang=60,sizey=None):
    LUZ.append(dict(tipo=kind,p=list(p),e=e,c=[v/255 for v in c],para=list(to) if to else None,ang=ang))
    l=bpy.data.lights.new('l',kind);l.energy=e;l.color=lin(c)[:3]
    if kind=='AREA':
        l.size=size
        if sizey: l.shape='RECTANGLE';l.size_y=sizey
    else: l.shadow_soft_size=size
    if kind=='SPOT': l.spot_size=math.radians(ang);l.spot_blend=.6
    o=bpy.data.objects.new('l',l);S.collection.objects.link(o);o.location=p
    if to: o.rotation_euler=(Vector(to)-Vector(p)).to_track_quat('-Z','Y').to_euler()
    return o
def cam(p,to,fov,w=1280,h=720,roll=0): CAM.update(pos=p,alvo=to,fov=fov,asp=w/h,roll=roll)
def wallq(a,b,z0,z1,tex='wall.png',flipu=0):
    L=math.dist(a,b);u=L/6;off=flipu
    return quad((a[0],a[1],z0),(b[0],b[1],z0),(b[0],b[1],z1),(a[0],a[1],z1),mat(r=.75,tex=tex),((off,z0/3),(off+u,z0/3),(off+u,z1/3),(off,z1/3)))
def floor(x0,y0,x1,y1,s=.45,a=(176,168,160),b=(24,22,30)):
    # piso xadrez vira textura de 8x8 casas, com sujeira
    n='piso_%02x%02x%02x.png'%a
    if not os.path.exists(TEX+n):
        rg=np.random.default_rng(3);T=1024;k=T//8;yy,xx=np.mgrid[0:T,0:T];q=((xx//k+yy//k)%2)[...,None];im=np.where(q,np.array(b),np.array(a)).astype(np.float32)
        z=np.zeros((T,T),np.float32)
        for o in range(6):
            f=2**(o+2);v=rg.random((f,f)).astype(np.float32);v=np.pad(v,((0,1),(0,1)),mode='wrap');z+=cv2.resize(v,(T+T//f,T+T//f),interpolation=cv2.INTER_CUBIC)[:T,:T]/1.6**o
        z=(z-z.min())/(z.max()-z.min());im*=(1-.72*np.clip(z*1.7-.5,0,1))[...,None];g=np.minimum(xx%k,yy%k);im[(g<3)]*=.45
        im=np.ascontiguousarray(im)
        for _ in range(70):
            p=rg.integers(0,T,2);an=rg.random()*6.28;l=rg.integers(20,140);cv2.line(im,tuple(int(v) for v in p),(int(p[0]+l*math.cos(an)),int(p[1]+l*math.sin(an))),(float(im.mean()*.5),)*3,1)
        cv2.imwrite(TEX+n,im[...,::-1].clip(0,255).astype(np.uint8))
    U=s*8;return quad((x0,y0,0.001),(x1,y0,.001),(x1,y1,.001),(x0,y1,.001),mat(tex=n),((x0/U,y0/U),(x1/U,y0/U),(x1/U,y1/U),(x0/U,y1/U)))
def ceil(x0,y0,x1,y1,z=3): return quad((x0,y0,z),(x0,y1,z),(x1,y1,z),(x1,y0,z),mat((46,42,50),.9))
def post(n,p,w,ang,h=None,roll=0):
    im=img(n);h=h or w*im.size[1]/im.size[0]
    o=quad((-w/2,0,-h/2),(w/2,0,-h/2),(w/2,0,h/2),(-w/2,0,h/2),mat(r=.7,tex=n));o.location=p;o.rotation_mode='YXZ';o.rotation_euler=(0,math.radians(roll),math.radians(ang));return o
def balloons(x,y,z=0,n=4):
    cs=[(190,36,40),(40,96,190),(226,170,40),(130,60,170),(50,150,90)]
    for i in range(n):
        a=i*2.3;px,py,pz=x+.22*math.cos(a),y+.16*math.sin(a),z+1.55+.17*(i%3);sph(px,py,pz,.16,mat(cs[i%5],.18,g=0),1.2);cyl((x,y,z),(px,py,pz-.18),.004,mat((180,180,180)),6)
def gift(x,y,z,s,c,c2,rz=0):
    box(x,y,z+s/2,s,s,s,mat(c,.5,g=.4),rz);box(x,y,z+s/2,s*1.01,s*.16,s*1.015,mat(c2,.35,g=.3),rz);box(x,y,z+s/2,s*.16,s*1.01,s*1.015,mat(c2,.35,g=.3),rz)
    for q in(-1,1): sph(x+q*s*.14*math.cos(rz),y+q*s*.14*math.sin(rz),z+s*1.07,s*.13,mat(c2,.35,g=.3),.6)
def bulb(x,y,z=3,l=.6,e=60,c=(255,206,140)):
    cyl((x,y,z),(x,y,z-l),.008,mat((20,20,20)),6);cyl((x,y,z-l+.02),(x,y,z-l-.16),.05,mat((60,66,60),.4,.6),20,.22);sph(x,y,z-l-.15,.05,mat(c,e=18));light('POINT',(x,y,z-l-.24),e,c,.06)
def curtain(x0,x1,y,z0,z1,c=(140,16,28)):
    n=160;v=[];f=[]
    for i in range(n+1):
        t=i/n;x=x0+(x1-x0)*t;yy=y+.07*math.sin(t*62)+.03*math.sin(t*151)
        v+= [(x,yy,z0),(x,y+(yy-y)*.6,z1)]
    for i in range(n): f.append((2*i,2*i+2,2*i+3,2*i+1))
    return mesh(v,f,mat(c,.7,g=.55),smooth=True)
# ---- cenários: cada um devolve lista de (nome, função que cria objetos)
def palco():
    cam((.35,-5.6,2.5),(0,1.5,1.35),62)
    floor(-5,-6,5,3);box(0,1.55,.22,6.6,2.7,.44,mat((74,38,30),.35,g=.6));box(0,.18,.46,6.7,.1,.06,mat((190,140,50),.35,.6))
    wallq((-5,2.95),(5,2.95),0,3.4);wallq((-5,-6),(-5,2.95),0,3.4,flipu=.3);wallq((5,2.95),(5,-6),0,3.4,flipu=.2);ceil(-5,-6,5,3,3.4)
    curtain(-2.5,2.5,2.75,.44,3.2);curtain(-3.15,-2.35,2.4,.44,3.3,(110,12,24));curtain(2.35,3.15,2.4,.44,3.3,(110,12,24));box(0,2.35,3.12,6.4,.12,.36,mat((96,30,36),.6))
    post('placa.png',(0,2.27,3.0),2.9,0);post('p0.png',(-3.95,2.9,2.35),1.25,0,roll=-6);balloons(3.95,2.1,0,5);gift(3.75,1.2,0,.6,(170,60,50),(230,190,80),.3);gift(4.35,.8,0,.45,(60,70,150),(220,220,230),-.2);gift(-4.1,1.6,0,.55,(190,110,40),(120,40,130),.2)
    for i in range(9): box(-2.4+i*.6,.13,.5,.05,.05,.05,mat((255,190,90),e=5))
    for x,c in((-2,(255,190,150)),(0,(255,220,180)),(2,(230,180,220))): light('SPOT',(x*1.1,-2.6,3.3),330,c,.12,(x*.8,1.6,1.3),46)
    light('AREA',(0,-5,3.2),60,(110,120,230),3,(0,1,1));light('POINT',(-3.9,.6,2.9),22,(255,190,120),.2);light('POINT',(4.1,-.2,2.9),18,(255,170,130),.2)
    return
def salao():
    cam((-3.9,-4.3,2.75),(.7,1.6,.75),74,roll=-2)
    floor(-5,-5,5.5,4.5);wallq((-5,4.5),(5.5,4.5),0,3.2);wallq((5.5,4.5),(5.5,-5),0,3.2,flipu=.3);wallq((-5,-5),(-5,4.5),0,3.2);ceil(-5,-5,5.5,4.5,3.2)
    cs=[(196,44,48),(46,90,170),(220,170,50),(120,60,160)]
    for ti,(x,y) in enumerate(((-1.4,-.5),(1.9,-.5),(-1.4,2.5),(1.9,2.5))):
        box(x,y,.74,2.1,.85,.05,mat((206,196,180),.5,g=.45));box(x,y,.6,2.12,.87,.26,mat((110,52,130),.7,g=.4));cyl((x-.7,y,0),(x-.7,y,.6),.05,mat((90,90,96),.3,.8));cyl((x+.7,y,0),(x+.7,y,.6),.05,mat((90,90,96),.3,.8))
        for i in range(3):
            for q in(-1,1):
                hx=x-.7+i*.7;cyl((hx,y+q*.24,.765),(hx,y+q*.24,1.03),.085,mat(cs[(i+ti+(q>0))%4],.5,g=.3),20,.004);cyl((hx+.2,y+q*.25,.765),(hx+.2,y+q*.25,.775),.1,mat((214,210,204),.35,g=.3))
                r=random.uniform(-.25,.25);box(hx,y+q*.78,.42,.38,.36,.04,mat((150,40,40),.45),r);box(hx,y+q*.95,.66,.38,.03,.46,mat((150,40,40),.45),r)
                for a in(-.15,.15): cyl((hx+a,y+q*.78,0),(hx+a,y+q*.78,.4),.013,mat((120,120,126),.3,.9),8)
    for i in range(15):
        x=-4.4+i*.68;box(x,4.44,2.95-.12*math.sin((i%5)/4*math.pi),.3,.01,.26,mat(cs[i%4],.7,g=.3),bev=0)
    post('p1.png',(-2.9,4.45,1.85),.95,0,roll=3);post('p2.png',(3.9,4.45,1.8),.95,0,roll=-2);post('p3.png',(5.44,1.2,1.8),.95,-90);post('p4.png',(.6,4.45,1.8),.95,0,roll=2);balloons(4.8,3.7,0,5);gift(4.7,2.9,0,.5,(60,70,150),(220,190,90),.3);balloons(-4.5,3.9,0,4)
    bulb(-1.4,1,3.2,.7,85);bulb(2.4,3.2,3.2,.7,45,(255,180,120));light('AREA',(-4,-4.6,3),55,(120,130,230),2,(1,1,0))
    return
def corredor(side):
    def f():
        q=side;cam((q*.55,-3.9,2.62),(-q*.12,2.2,.95),64,roll=q*3)
        t='wall2.png';floor(-1.25,-5,1.25,6,.42,(150,140,128),(60,30,34));wallq((-1.25,-5),(-1.25,6),0,3,t);wallq((1.25,6),(1.25,-5),0,3,t);wallq((-1.25,6),(1.25,6),0,3,t);ceil(-1.25,-5,1.25,6)
        box(0,5.95,1.1,1.1,.08,2.2,mat((62,40,34),.5));box(0,5.98,1.13,1.3,.06,2.34,mat((36,28,30),.5))
        for z,r in((2.8,.05),(2.66,.03),(2.58,.02)): cyl((q*1.17,-1.2,z),(q*1.17,6,z),r,mat((88,86,90),.4,.7))
        for y in range(0,6,2): box(q*1.18,y,2.7,.14,.05,.36,mat((60,58,60),.5,.6))
        post('p%d.png'%(3 if q<0 else 2),(-q*1.24,1.6,1.75),.8,90*q,roll=3);post('note.png',(-q*1.24,-.4,1.7),.36,90*q,roll=-5);post('p1.png',(q*1.24,3.2,1.65),.8,-90*q,roll=-4)
        box(q*.98,2.2,.24,.42,.5,.48,mat((120,84,50),.8),.2);box(q*.95,2.25,.6,.34,.36,.24,mat((130,92,56),.8),-.25)
        for i in range(9): o=box(random.uniform(-1,1),random.uniform(-2,5),.006,.2,.28,.004,mat((190,180,160),.8),random.random()*3,0)
        bulb(0,3.6,3,.35,70);light('POINT',(0,-3.6,2.6),30,(150,160,240),.3);light('POINT',(0,-.9,2.85),14,(255,190,140),.15)
        return
        return
    return f
def oficina():
    cam((2.2,-2.9,2.5),(-.5,1.2,.95),70,roll=2)
    t='wall2.png';floor(-3,-3.5,3,2.6,.5,(96,90,84),(80,74,70));wallq((-3,2.6),(3,2.6),0,3,t);wallq((-3,-3.5),(-3,2.6),0,3,t);wallq((3,2.6),(3,-3.5),0,3,t);ceil(-3,-3.5,3,2.6)
    me=mat((110,110,116),.35,.85);wd=mat((110,72,44),.7)
    for z in(.5,1.15,1.8,2.4):
        box(1.6,2.35,z,2.4,.42,.04,me)
        for i in range(5):
            x=.62+i*.49;c=random.choice([(150,60,50),(90,100,120),(190,150,70),(120,60,120),(206,196,180)])
            if z>2: box(x,2.35,z+.16,.38,.32,.28,mat((130,92,56),.8),random.uniform(-.2,.2))
            elif random.random()<.45: sph(x,2.32,z+.17,.15,mat(c,.45))
            elif random.random()<.5: cyl((x-.15,2.35,z+.08),(x+.18,2.25,z+.08),.06,mat(c,.45))
            else: box(x,2.35,z+.13,.3,.3,.22,mat(c,.6),random.uniform(-.3,.3))
    for x in(.42,2.78): box(x,2.35,1.25,.05,.4,2.5,me)
    box(-2.45,.1,.86,.95,2.5,.07,wd)
    for x in(-2.85,-2.05):
        for y in(-1.05,1.25): box(x,y,.42,.09,.09,.84,wd)
    sph(-2.4,.75,1.08,.19,mat((196,186,176),.45));sph(-2.24,.66,1.12,.045,mat((20,20,24),.2,g=0));cyl((-2.5,-.1,.95),(-2.15,-.5,.95),.06,me);cyl((-2.6,-.7,.95),(-2.2,-.8,.95),.05,mat((206,160,40),.5));box(-2.6,-.4,1.0,.3,.22,.2,mat((160,40,40),.4,.4),.3)
    for i in range(6): y=-.9+i*.38;cyl((-2.96,y,1.55),(-2.96,y,1.55+random.uniform(.2,.4)),.02,me,8);box(-2.95,y,1.52,.04,.12,.08,mat((160,60,40),.4,.4))
    box(-2.3,2.2,.32,.7,.6,.64,mat((120,84,50),.8),.15);box(-2.45,2.25,.84,.5,.45,.4,mat((130,92,56),.8),-.2);box(2.5,-.6,.3,.6,.6,.6,mat((120,84,50),.8),.3)
    bulb(-.3,.3,3,.75,62,(255,196,120));light('POINT',(1.9,-2.8,2.3),45,(150,160,240),.3);light('POINT',(-.7,.9,2.7),16,(255,190,130),.12)
    return
def duto():
    cam((0,-3.2,.42),(0,3,.36),68)
    me=mat((118,120,126),.36,.8,.65);w=.62
    quad((-w,-4,0),(w,-4,0),(w,7,0),(-w,7,0),me);quad((-w,-4,.95),(-w,7,.95),(w,7,.95),(w,-4,.95),me);quad((-w,-4,0),(-w,7,0),(-w,7,.95),(-w,-4,.95),me);quad((w,-4,0),(w,-4,.95),(w,7,.95),(w,7,0),me)
    quad((-w,7,0),(w,7,0),(w,7,.95),(-w,7,.95),mat((8,8,10),.9,g=0))
    for i in range(10):
        y=-3+i*1.05
        for a in((0,y,.012,1.24,.05,.024),(0,y,.938,1.24,.05,.024),(-.608,y,.475,.024,.05,.95),(.608,y,.475,.024,.05,.95)): box(*a,me)
        for x in(-.5,-.25,0,.25,.5): sph(x,y,.026,.012,me)
    for i in range(6): box(.1+i*.07,1.2,.94,.035,.4,.02,mat((255,200,130),e=7),bev=0)
    light('AREA',(.27,1.2,.9),30,(255,205,140),.4,(.27,1.2,0));light('POINT',(0,-3,.7),7,(170,180,240),.1);light('POINT',(0,5,.6),5,(220,60,40),.1)
    return
def escr():
    cam((0,-1.75,1.6),(0,2.6,1.28),92,1920,900)
    t='wall.png';floor(-5,-3,5,5,.45,(150,140,128),(48,28,34));ceil(-5,-3,5,5,2.95)
    for x0,x1,z0,z1 in((-1.7,-.52,0,2.95),(.52,1.7,0,2.95),(-.52,.52,0,2.07),(-.52,.52,2.77,2.95)):wallq((x0,2.7),(x1,2.7),z0,z1,t,flipu=(x0+1.7)/6)
    mt=mat((96,98,104),.4,.7);a_,b_,c_,d_=-.52,.52,2.07,2.77
    quad((a_,2.7,c_),(b_,2.7,c_),(b_,4.4,c_),(a_,4.4,c_),mt);quad((a_,2.7,d_),(b_,2.7,d_),(b_,4.4,d_),(a_,4.4,d_),mt);quad((a_,2.7,c_),(a_,4.4,c_),(a_,4.4,d_),(a_,2.7,d_),mt);quad((b_,2.7,c_),(b_,4.4,c_),(b_,4.4,d_),(b_,2.7,d_),mt);quad((a_,4.4,c_),(b_,4.4,c_),(b_,4.4,d_),(a_,4.4,d_),mat((6,6,8),.9))
    st=mat((86,88,94),.4,.7)
    for q in(-1,1):
        A=Vector((q*1.7,2.7));B=Vector((q*3.3,.5));d=(B-A);L=d.length;u=d/L
        p=lambda s:tuple(A+u*s)
        a,b=.62,1.98;Z=2.5
        def W(s0,s1,z0,z1):
            P,Q=(p(s0),p(s1)) if q>0 else (p(s1),p(s0)); wallq(P,Q,z0,z1,t,flipu=s0/6)
        W(0,a,0,2.95);W(b,L+1.6,0,2.95);W(a,b,Z,2.95)
        ang=math.atan2(u.y,u.x)
        for s in(a,b): c=p(s);box(c[0],c[1],Z/2,.1,.2,Z,st,ang)
        c=p((a+b)/2);box(c[0],c[1],Z+.05,b-a+.2,.2,.12,st,ang)
        n=Vector((q*-u.y if q<0 else u.y*-1,0));n=Vector((-u.y,u.x)) ;n=n if n.x*q>0 else -n   # p/ fora
        c=Vector(p((a+b)/2));e=c+n*1.75
        # parede do corredor
        P=e-u*3;Q=e+u*3; P,Q=(P,Q) if q>0 else (Q,P); wallq(tuple(P),tuple(Q),0,2.95,t)
        post('p%d.png'%(3 if q<0 else 2),(*(e-n*.02+u*.25*(1)),1.7),.75,math.degrees(ang)+(0 if q>0 else 180),roll=3)
        DOOR[q]=(c,n,u,ang,b-a,Z)
        cc=p(b+.28);nn=-n;box(cc[0]+nn.x*.02,cc[1]+nn.y*.02,1.3,.22,.05,.4,mat((70,72,78),.4,.6),ang)
        for z,cl in((1.4,(200,40,30)),(1.21,(220,210,180))): sph(cc[0]+nn.x*.05,cc[1]+nn.y*.05,z,.045,mat(cl,.3,g=0,e=1.2))
    # duto na parede da frente
    box(0,2.68,2.025,1.25,.08,.09,st);box(0,2.68,2.815,1.25,.08,.09,st);box(-.57,2.68,2.42,.1,.08,.86,st);box(.57,2.68,2.42,.1,.08,.86,st)
    # mesa
    dk=mat((92,56,38),.45);box(0,1.35,.8,3.0,.9,.07,dk);box(0,1.72,.42,2.9,.05,.75,dk);box(-1.3,1.35,.4,.5,.8,.76,dk);box(1.3,1.35,.4,.5,.8,.76,dk)
    for x,r,z,s in((-.86,.3,0,1),(-.3,.08,0,1),(-.62,.18,.44,.8)):
        box(x,1.6,1.04+z,.52*s,.4,.42*s,mat((58,56,60),.5),r);n=Vector((math.sin(r),-math.cos(r)));k=TELA((-.21*s,0,-.16*s),(.21*s,0,-.16*s),(.21*s,0,.16*s),(-.21*s,0,.16*s),mat((70,120,150),.2,g=0,e=.9));k.location=(x+n.x*.206,1.6+n.y*.206,1.05+z);k.rotation_euler.z=r
    # ventilador
    fx,fy=.42,1.5;m2=mat((130,134,140),.3,.85);cyl((fx,fy,.835),(fx,fy,.87),.13,m2);cyl((fx,fy,.87),(fx,fy,1.12),.02,m2);cyl((fx,fy+.08,1.2),(fx,fy-.03,1.2),.05,m2)
    for r in(.08,.14,.19):
        for i in range(40): t0,t1=i*math.pi/20,(i+1)*math.pi/20;cyl((fx+r*math.cos(t0),fy-.11,1.2+r*math.sin(t0)),(fx+r*math.cos(t1),fy-.11,1.2+r*math.sin(t1)),.004,m2,5)
    for i in range(10): a=i*math.pi/5;cyl((fx,fy-.12,1.2),(fx+.19*math.cos(a),fy-.1,1.2+.19*math.sin(a)),.003,m2,5)
    cyl((.8,1.25,.835),(.8,1.25,.96),.045,mat((180,40,40),.3));box(.75,1.5,.85,.3,.4,.03,mat((190,180,160),.8),.4,0)
    for i in range(6): box(-.2+random.uniform(-.7,1.3),1.12+random.uniform(-.08,.15),.838+i*.001,.2,.28,.002,mat((206,196,172),.8),random.random()*3,0)
    for i,c in enumerate(((150,60,130),(230,170,50),(60,110,170))): sph(1.12+i*.17,1.5,.9,.07,mat(c,.4,g=.3));sph(1.12+i*.17,1.48,1.0,.05,mat(c,.4,g=.3))
    post('p4.png',(-1.12,2.69,1.75),.68,0,roll=-3);post('note.png',(1.02,2.69,1.8),.34,0,roll=5);post('p0.png',(1.32,2.69,1.42),.52,0,roll=-4);post('note.png',(-.55,2.69,1.75),.3,0,roll=4)
    bulb(0,1.2,2.95,.32,34);light('POINT',(-.6,1.15,1.3),3.2,(110,180,255),.2);light('POINT',(0,-1.9,2.4),7,(255,190,150),.4)
    SALA['portas']={('E' if q<0 else 'D'):dict(c=list(DOOR[q][0]),n=list(DOOR[q][1]),u=list(DOOR[q][2]),ang=DOOR[q][3],larg=DOOR[q][4],alt=DOOR[q][5]) for q in DOOR}
def deposito():
    """sala provisória da coruja: uma passagem alta arrombada, com um vão escuro atrás"""
    cam((3.0,-3.1,3.25),(-.75,2.0,1.72),58,roll=-2);random.seed(11)
    t='wall2.png';md=mat((92,62,42),.8);ma=mat((104,74,48),.85);bk=mat((13,11,13),.95)
    floor(-4.5,-4,4.5,5.2,.5,(104,92,88),(34,30,34));ceil(-4.5,-4,4.5,5.2,4.1);wallq((-4.5,-4),(-4.5,1.6),0,4.1,t)
    for x0,x1,z0,z1 in((-4.5,-1.75,0,4.1),(.05,4.5,0,4.1),(-1.75,.05,3.5,4.1)):wallq((x0,1.6),(x1,1.6),z0,z1,t,flipu=(x0+4.5)/6)
    # vão atrás da passagem
    quad((-4.5,5.2,0),(4.5,5.2,0),(4.5,5.2,4.1),(-4.5,5.2,4.1),bk);quad((-4.5,1.82,0),(-4.5,5.2,0),(-4.5,5.2,4.1),(-4.5,1.82,4.1),bk)
    for x in(-1.81,.11):box(x,1.7,1.79,.14,.34,3.58,md)
    box(-.85,1.7,3.56,2.06,.36,.14,md);box(-3.2,1.57,.1,2.6,.05,.2,md);box(2.35,1.57,.1,4.3,.05,.2,md)
    # tábuas arrancadas
    for x,y,z,l,ry in((-1.55,1.47,3.05,.95,24),(-.15,1.47,.5,1.15,-16),(-1.75,1.46,1.3,.6,-38)):o=box(x,y,z,l,.05,.2,md);o.rotation_euler.y=math.radians(ry)
    for x,y,rz in((-.9,.5,.5),(.2,.1,-.9),(-2.1,-.3,1.3)):box(x,y,.03,1.3,.18,.04,md,rz)
    for x,y,z,sx,sy,sz,rz in((1.15,1.05,.36,.8,.7,.72,.2),(1.95,1.1,.3,.6,.6,.6,-.35),(1.25,1.05,.94,.5,.5,.44,-.14),(-3.6,.9,.45,1.,.8,.9,.14),(-3.0,-.1,.22,.5,.5,.44,.5),(-3.7,.95,1.1,.55,.5,.4,-.2)):box(x,y,z,sx,sy,sz,ma,rz)
    post('p0.png',(1.75,1.58,2.25),.95,0,roll=9);post('note.png',(.62,1.58,1.75),.32,0,roll=-7);post('p4.png',(-2.9,1.58,2.2),.8,0,roll=-12)
    for i in range(12):box(random.uniform(-2.6,1.8),random.uniform(-1.2,1.3),.008+i*.001,.2,.28,.004,mat((176,166,146),.8),random.random()*3,0)
    # penas caídas perto da passagem
    for i in range(9):box(random.uniform(-1.9,.4),random.uniform(.5,2.4),.02+i*.001,.07,random.uniform(.25,.42),.006,mat((112,86,64),.8),random.random()*3,0)
    bulb(1.9,-.4,4.1,.9,40,(255,196,130));light('POINT',(2.6,-2.6,3.3),16,(150,165,245),.3);light('SPOT',(1.0,-.9,2.9),95,(255,208,160),.15,(-.75,2.6,2.2),46)
    return
def pecas_escr():
    """portas, grade e hélices: peças que se mexem, exportadas à parte"""
    L=[]
    for q,n in((-1,'portaE'),(1,'portaD')):
        c,nn,u,ang,w,Z=DOOR[q];T=.05
        o=quad((-w/2,0,0),(w/2,0,0),(w/2,0,Z),(-w/2,0,Z),mat(tex='door.png'));p=c+nn*.03;o.location=(p.x,p.y,0);o.rotation_euler.z=ang+(0 if q>0 else math.pi);o['din']=n;L.append(o)
    for i in range(9):
        o=box(0,2.6,2.11+i*.078,1.08,.05,.05,mat((120,122,128),.35,.8));o.rotation_euler.x=.5;o['din']='grade'
    for k in range(3):
        a=k*2.094+.4;v=box(.42+.09*math.cos(a),1.45,1.2+.09*math.sin(a),.17,.012,.1,mat((190,150,60),.3,.7));v.rotation_euler=(.4,-a,0);v['din']='helice'
ROOMS=dict(palco=palco,salao=salao,corredor_e=corredor(-1),corredor_d=corredor(1),oficina=oficina,duto=duto,deposito=deposito,escritorio=escr)
def limpa(obs):
    """aplica modificadores, acerta normais (planos olham para a câmera) e põe a cor nos vértices"""
    dg=bpy.context.evaluated_depsgraph_get();cam_=Vector(CAM['pos'])
    for o in obs:
        me=bpy.data.meshes.new_from_object(o.evaluated_get(dg));mt=o.data.materials[0];mw=o.matrix_world.copy();me.transform(mw);o.modifiers.clear();o.matrix_world=Matrix();o.data=me
        bm=bmesh.new();bm.from_mesh(me);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6)
        if all(e.is_manifold for e in bm.edges):bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        else:
            bm.normal_update()
            v=sum(((cam_-f.calc_center_median()).dot(f.normal)*f.calc_area() for f in bm.faces),0)
            if v<0:bmesh.ops.reverse_faces(bm,faces=bm.faces)
        bm.to_mesh(me);bm.free()
        if not me.uv_layers:me.uv_layers.new(name='UVMap')
        me.uv_layers[0].name='UVMap';a=me.color_attributes.new('Col','FLOAT_COLOR','CORNER');n=len(me.loops);c=np.ones((n,4),np.float32);c[:,:3]=mt['cor'];a.data.foreach_set('color',c.ravel())
        ty='tex_'+mt['tex'] if mt['tex'] else('emis' if mt['e'] else 'cor');o['mt']=ty
def sel(obs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]
if __name__=='__main__':
    a=sys.argv[1:];SPP=int(a[0]) if a else 160;TAM=int(a[1]) if len(a)>1 else 1024;W=a[2].split(',') if len(a)>2 else list(ROOMS)
    jf=os.path.join(AQUI,'saida','salas.json');J=json.load(open(jf)) if os.path.exists(jf) else {}
    for rn in W:
        T0=time.time();reset();ROOMS[rn]();base=[dict(l) for l in LUZ]
        if rn=='escritorio':pecas_escr()
        bpy.context.view_layer.update();obs=[o for o in S.objects if o.type=='MESH'];limpa(obs)
        fixos=[o for o in obs if 'din' not in o];din={}
        for o in obs:
            if 'din' in o:din.setdefault(o['din'],[]).append(o)
        # guarda o material de exportação por face
        exp={}
        def emat(n):
            if n not in exp:
                x=bpy.data.materials.new(n);x.use_nodes=True;exp[n]=x
            return exp[n]
        for n,G in din.items():
            if n!='tela':
                for o in G:o.hide_render=True
        # tipos por slot: junta mantendo os materiais originais e uma tabela slot->exportação
        tab={}
        for o in fixos:tab[o.data.materials[0].name if o.data.materials else '']=o['mt']
        sel(fixos);bpy.ops.object.join();G=fixos[0];G.name=rn;G.data.color_attributes.active_color_index=0;G.data.color_attributes.render_color_index=0
        l=G.data.uv_layers.new(name='luz');G.data.uv_layers.active=l
        bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.0012,area_weight=.3);bpy.ops.object.mode_set(mode='OBJECT')
        I=bpy.data.images.new('lm',TAM,TAM,alpha=False,float_buffer=True)
        for m in G.data.materials:
            nd=m.node_tree.nodes.new('ShaderNodeTexImage');nd.image=I;m.node_tree.nodes.active=nd
        S.cycles.samples=SPP;S.render.bake.margin=5
        def assa(nome):
            I.pixels.foreach_set(np.zeros(TAM*TAM*4,np.float32));sel([G]);G.data.uv_layers.active=G.data.uv_layers['luz'];bpy.ops.object.bake(type='DIFFUSE',pass_filter={'DIRECT','INDIRECT'})
            p=np.empty(TAM*TAM*4,np.float32);I.pixels.foreach_get(p);p=p.reshape(TAM,TAM,4)[::-1,:,:3]
            p=np.clip(denoise(p.copy()),0,8);q=((p/8)**.25*255).round().astype(np.uint8)[...,::-1];cv2.imwrite(OUT+f'{rn}_{nome}.png',q);print(rn,nome,'media',p.mean(),'max',p.max(),round(time.time()-T0),'s',flush=True)
        assa('luz')
        if rn=='escritorio':
            for o in S.objects:
                if o.type=='LIGHT':o.data.energy=0
            S.world.node_tree.nodes['Background'].inputs[1].default_value=0
            for m in bpy.data.materials:
                if m.use_nodes:
                    b=next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
                    if b:b.inputs['Emission Strength'].default_value=0
            for q,n in((-1,'luzE'),(1,'luzD')):
                c,nn=DOOR[q][:2];k=light('POINT',(*(c+nn*.10),2.38),40,(255,226,170),.12);assa(n);k.data.energy=0
        for i,m in enumerate(list(G.data.materials)):G.data.materials[i]=emat(tab[m.name])
        for n,L in din.items():
            for o in L:o.data.materials.clear();o.data.materials.append(emat(o['mt']))
            if n=='tela':
                for i,o in enumerate(L):o.name='tela%d'%i;o.hide_render=False
                continue
            sel(L);bpy.ops.object.join();o=L[0];o.name=n
            piv=dict(helice=Vector((.42,1.45,1.2)),grade=Vector((0,2.6,2.42))).get(n)
            if n[:5]=='porta':c=DOOR[-1 if n[-1]=='E' else 1];piv=Vector((c[0].x,c[0].y,0))
            o.data.transform(Matrix.Translation(-piv));o.location=piv
        for o in list(S.objects):
            if o.type=='LIGHT':bpy.data.objects.remove(o)
        # materiais repetidos viram um só por nome
        for o in S.objects:
            if o.type!='MESH':continue
            me=o.data;nomes=[m.name for m in me.materials];uniq=sorted(set(nomes));mp=[uniq.index(n) for n in nomes];ix=np.empty(len(me.polygons),np.int32);me.polygons.foreach_get('material_index',ix);ix=np.array(mp,np.int32)[ix]
            me.materials.clear()
            for n in uniq:me.materials.append(exp[n])
            me.polygons.foreach_set('material_index',ix)
            for m in uniq:
                x=exp[m]
                if not x.node_tree.nodes.get('vc'):
                    v=x.node_tree.nodes.new('ShaderNodeVertexColor');v.name='vc';v.layer_name='Col';b=next(n for n in x.node_tree.nodes if n.type=='BSDF_PRINCIPLED');x.node_tree.links.new(v.outputs[0],b.inputs['Base Color'])
        bpy.ops.export_scene.gltf(filepath=OUT+rn+'.glb',export_format='GLB',export_yup=True,export_vertex_color='ACTIVE',export_active_vertex_color_when_no_material=True,export_image_format='NONE',export_attributes=False)
        J[rn]=dict(cam=dict(CAM),luzes=base,**SALA);json.dump(J,open(jf,'w'),indent=1)
        import shutil,glob;[shutil.copy(f,os.path.join(AQUI,'..','jogo','salas','texturas')) for f in glob.glob(TEX+'*.png')]
        print('OK',rn,len(G.data.polygons),'faces',round(time.time()-T0),'s',flush=True)
