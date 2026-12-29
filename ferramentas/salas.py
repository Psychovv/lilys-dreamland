"""Monta as salas no Blender, calcula a iluminação (lightmap) e exporta para o Godot.
Saída: jogo/salas/modelos/<sala>.glb + <sala>_luz*.png + saida/salas.json
uso: python salas.py [amostras] [tamanho] [sala,sala]"""
import bpy,bmesh,math,sys,os,random,json,time
import numpy as np,cv2
from mathutils import Vector,Matrix
from limpar_ruido import denoise
import pinturas
AQUI=os.path.dirname(os.path.abspath(__file__));TEX=os.path.join(AQUI,'texturas','');OUT=os.path.join(AQUI,'..','jogo','salas','modelos','');os.makedirs(OUT,exist_ok=True);FONTE=os.path.join(AQUI,'..','jogo','ui','fontes','SpecialElite.ttf')
S=None;M={};IM={};CAM={};LUZ=[];SALA={};DOOR={};EXTRA={} # EXTRA: nome do segundo lightmap -> a luz dele, que o jogo acende à parte
def reset():
    global S
    bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene;M.clear();IM.clear();LUZ.clear();SALA.clear();DOOR.clear();CAM.clear();EXTRA.clear();random.seed(7)
    S.render.engine='CYCLES';c=S.cycles;c.device='CPU';c.use_denoising=False;c.max_bounces=5;c.diffuse_bounces=4;c.sample_clamp_indirect=4;c.caustics_reflective=False
    if os.environ.get('NUCLEOS'):S.render.threads_mode='FIXED';S.render.threads=int(os.environ['NUCLEOS'])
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
        i=t.nodes.new('ShaderNodeTexImage');i.image=img(tex);i.image.alpha_mode='CHANNEL_PACKED';uv=t.nodes.new('ShaderNodeUVMap');uv.uv_map='UVMap';t.links.new(uv.outputs[0],i.inputs[0]);t.links.new(i.outputs[0],b.inputs['Base Color'])
    if e:b.inputs['Emission Color'].default_value=lin(c);b.inputs['Emission Strength'].default_value=e
    x['cor']=list(lin(c)[:3]);x['e']=float(e);x['tex']=(tex or '').rsplit('.',1)[0];x['liso']=max(0,1-r)*(1+m*.6)/1.6;M[k]=x;return x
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
def sph(x,y,z,r,m,sz=1,n=24,k=14):
    v=[];f=[]
    for i in range(k+1):
        for j in range(n): a=math.pi*i/k;b=2*math.pi*j/n;v.append((x+r*math.sin(a)*math.cos(b),y+r*math.sin(a)*math.sin(b),z+r*sz*math.cos(a)))
    for i in range(k):
        for j in range(n): f.append((i*n+j,(i+1)*n+j,(i+1)*n+(j+1)%n,i*n+(j+1)%n))
    return mesh(v,f,m,smooth=True)
def light(kind,p,e,c=(255,214,160),size=.3,to=None,ang=60,sizey=None,boneco=True):
    # boneco=False: só entra na iluminação calculada, não vira luz no jogo
    if boneco:LUZ.append(dict(tipo=kind,p=list(p),e=e,c=[v/255 for v in c],para=list(to) if to else None,ang=ang))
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
def parede(a,b,z1,flipu=0,tex='wall.png',vaos=()):
    """parede de a até b (o lado de dentro fica à direita) com passagens: (início, fim, altura) medidos a partir de a"""
    A=Vector(a);u=Vector(b)-A;L=u.length;u/=L;n=Vector((-u.y,u.x));p=lambda s,f=0:tuple(A+u*s+n*f);ang=math.atan2(u.y,u.x);s=0;md=mat((74,52,40),.6);bk=mat((26,22,28),.95)
    for s0,s1,zt in vaos:
        wallq(p(s),p(s0),0,z1,tex,flipu+s/6);wallq(p(s0),p(s1),zt,z1,tex,flipu+s0/6);s=s1
        for q in(s0,s1):c=p(q,.05);box(c[0],c[1],zt/2,.12,.2,zt,md,ang)
        c=p((s0+s1)/2,.05);box(c[0],c[1],zt+.05,s1-s0+.12,.2,.12,md,ang);f=1.6
        for (g,h) in(((s0,0),(s0,f)),((s0,f),(s1,f)),((s1,f),(s1,0))):P,Q=p(*g),p(*h);quad((*P,0),(*Q,0),(*Q,zt),(*P,zt),bk)
        P=[p(s0,0),p(s1,0),p(s1,f),p(s0,f)];quad(*[(*v,.002) for v in P],mat((52,44,50),.8));quad(*[(*v,zt) for v in P],bk)
    wallq(p(s),b,0,z1,tex,flipu+s/6)
def letreiro(txt,p,w,ang,c):
    """placa de madeira com letras pintadas; a textura nasce do texto"""
    import unicodedata;n='letreiro_'+unicodedata.normalize('NFD',txt).encode('ascii','ignore').decode().lower().replace(' ','_')+'.png'
    if not os.path.exists(TEX+n):
        from PIL import Image,ImageDraw,ImageFont
        H=128;f=ImageFont.truetype(FONTE,78);l=int(f.getlength(txt))+90;rg=np.random.default_rng(len(txt));g=cv2.resize(rg.random((16,6)).astype(np.float32),(l,H),interpolation=cv2.INTER_CUBIC)[...,None]
        im=Image.fromarray((np.array([58,34,40])*(.55+.7*g)).clip(0,255).astype(np.uint8));d=ImageDraw.Draw(im);d.rectangle((5,5,l-6,H-6),outline=c,width=4);d.text((l/2,H/2+8),txt,font=f,fill=c,anchor='mm')
        k=cv2.resize(rg.random((20,60)).astype(np.float32),(l,H),interpolation=cv2.INTER_CUBIC)[...,None];a=np.asarray(im,np.float32)*(1-.4*np.clip(k*2.2-1.2,0,1));Image.fromarray(a.astype(np.uint8)).save(TEX+n)
    post(n,p,w,ang)
def boca_duto(p,ang,w=1.1,h=.62):
    """abertura da ventilação, com a grade caída de um lado"""
    n=len(S.objects);st=mat((96,98,104),.4,.7);z=p[2];quad((-w/2,-.01,z-h/2),(w/2,-.01,z-h/2),(w/2,-.01,z+h/2),(-w/2,-.01,z+h/2),mat((8,8,10),.9))
    for q in(-1,1):box(0,-.03,z+q*h/2,w+.12,.07,.08,st);box(q*w/2,-.03,z,.08,.07,h+.1,st)
    for i in range(7):o=box(.14,-.08,z-h/2+.07+i*.08,w*.92,.02,.045,st);o.rotation_euler.y=.24
    gira(n,p[0],p[1],ang)
# ---- acabamento das salas detalhadas (texturas de texturas_salas.py)
def piso(x0,y0,x1,y1,tex,s=.45):
    U=s*8;return quad((x0,y0,.001),(x1,y0,.001),(x1,y1,.001),(x0,y1,.001),mat(tex=tex),((x0/U,y0/U),(x1/U,y0/U),(x1/U,y1/U),(x0/U,y1/U)))
def tbox(x,y,z,sx,sy,sz,tex='madeira.webp',rz=0,k=2.0,bev=.008):
    """caixa com textura, k metros por volta. O veio acompanha o lado mais comprido"""
    o=box(x,y,z,sx,sy,sz,mat(tex=tex),rz,bev);me=o.data;l=me.uv_layers.new();t=(sx,sy,sz);j=random.random()
    for f in me.polygons:
        e=[i for i in range(3) if i!=max(range(3),key=lambda i:abs(f.normal[i]))];e.sort(key=lambda i:-t[i])
        for i in f.loop_indices:v=me.vertices[me.loops[i].vertex_index].co;l.data[i].uv=(v[e[0]]/k+j,v[e[1]]/k+j*3)
    return o
def forro(x0,y0,x1,y1,z,furos=()):
    """forro de placas de 60 cm. Nos furos (coluna, linha) a placa caiu: aparece a laje, uma placa pendurada e fios"""
    s=.6;V=[];F=[];U=[];nx=math.ceil((x1-x0)/s);ny=math.ceil((y1-y0)/s);bk=mat((22,20,22),.95);me=mat((92,90,88),.5,.6)
    for i in range(nx):
        for j in range(ny):
            a,b=x0+i*s,y0+j*s;c,d=min(x1,a+s),min(y1,b+s)
            if (i,j) in furos:
                h=z+.5;quad((a,b,h),(c,b,h),(c,d,h),(a,d,h),bk)
                for P,Q in(((a,b),(c,b)),((c,b),(c,d)),((c,d),(a,d)),((a,d),(a,b))):quad((*P,z),(*Q,z),(*Q,h),(*P,h),bk)
                cyl((a-.02,(b+d)/2+.1,z+.22),(c+.02,(b+d)/2+.1,z+.22),.05,me,12);o=tbox((a+c)/2,d-.05,z-.25,.56,.012,.54,'forro.webp',k=2.4);o.rotation_euler=(-.16,.07,0)
                for q in range(3):fio([(a+.2+q*.12,b+.2+q*.07,z+.3),(a+.24+q*.13,b+.24+q*.05,z-.18-q*.13),(a+.34+q*.09,b+.16+q*.1,z-.32-q*.16)],.006,[(20,20,22),(120,30,26),(30,40,90)][q])
                continue
            k=len(V);V+=[(a,b,z),(a,d,z),(c,d,z),(c,b,z)];F.append((k,k+1,k+2,k+3));U+=[((p-x0)/2.4,(q-y0)/2.4) for p,q in((a,b),(a,d),(c,d),(c,b))]
    return mesh(V,F,mat(tex='forro.webp'),U)
def fio(P,r=.007,c=(20,20,22),n=10):
    """fio mole que passa pelos pontos"""
    p=[Vector(P[0])]+[Vector(v) for v in P]+[Vector(P[-1])];q=[]
    for i in range(1,len(p)-2):
        for k in range(n):t=k/n;q.append(.5*((2*p[i])+(p[i+1]-p[i-1])*t+(2*p[i-1]-5*p[i]+4*p[i+1]-p[i+2])*t*t+(3*p[i]-p[i-1]-3*p[i+1]+p[i+2])*t**3))
    q.append(p[-1]);m=mat(c,.5)
    for a,b in zip(q,q[1:]):
        if (b-a).length>1e-4:cyl(a,b,r,m,6)
def frisos(a,b,z1,c=(118,32,38),vaos=(),teto=True):
    """rodapé, os dois frisos da faixa xadrez e a moldura do teto, em volume. De a até b, com o lado de dentro à direita"""
    A=Vector(a);u=Vector(b)-A;L=u.length;u/=L;n=Vector((u.y,-u.x));ang=math.atan2(u.y,u.x);s=0;tr=[]
    for s0,s1,_ in vaos:tr.append((s,s0-.06));s=s1+.06
    tr.append((s,L));m=mat(c,.45);e=mat(tuple(int(v*.4) for v in c),.55)
    for z,h,f,mt,todo in((.06,.13,.035,e,0),(.935,.045,.04,m,0),(1.34,.045,.04,m,0),(z1-.05,.1,.07,e,1)):
        if todo and not teto:continue
        for s0,s1 in([(0,L)] if todo else tr):
            if s1-s0>.03:p=A+u*(s0+s1)/2+n*f/2;box(p.x,p.y,z,s1-s0,f,h,mt,ang)
def toalha(x,y,l,w,z,h,c,sem=0):
    """pano caindo em volta da mesa, com pregas"""
    rg=random.Random(sem);P=[];per=2*(l+w);k=150
    for i in range(k):
        s=per*i/k;d=(1 if (s<l or l+w<=s<2*l+w) else 0)
        if s<l:p,n=(-l/2+s,-w/2),(0,-1)
        elif s<l+w:p,n=(l/2,-w/2+s-l),(1,0)
        elif s<2*l+w:p,n=(l/2-(s-l-w),w/2),(0,1)
        else:p,n=(-l/2,w/2-(s-2*l-w)),(-1,0)
        P.append((p,n,.035+.03*math.sin(s*17+sem)+.014*math.sin(s*41+sem*2),h*(1+.10*math.sin(s*2.3+sem))))
    V=[];F=[]
    for t in(0,.12,.5,1):
        for p,n,f,q in P:V.append((x+p[0]+n[0]*f*t**.6,y+p[1]+n[1]*f*t**.6,z-q*t))
    for r in range(3):
        for i in range(k):j=(i+1)%k;F.append((r*k+i,(r+1)*k+i,(r+1)*k+j,r*k+j))
    o=mesh(V,F,mat(c,.75),smooth=True);o['certo']=1;return o
def porta_madeira(x,y,ang,w=.86,h=2.1,c=(70,44,34),fresta=0):
    """porta de almofadas com batente, maçaneta e chapa de chute, virada para -y"""
    n=len(S.objects);b=mat((52,36,32),.55);la=mat((150,120,60),.35,.9)
    for q in(-1,1):box(q*(w/2+.05),-.03,h/2,.1,.1,h,b)
    box(0,-.03,h+.05,w+.2,.1,.1,b);tbox(0,-.005,h/2,w,.04,h,k=1.6)
    for z,a in((.62,.62),(1.5,.86)):
        for q in(-1,1):tbox(q*w*.225,-.035,z,w*.33,.025,a,k=1.3,bev=.02)
    box(0,-.03,.16,w*.92,.01,.24,mat((104,104,108),.4,.8));sph(w*.40,-.085,1.04,.034,la);cyl((w*.40,-.02,1.04),(w*.40,-.08,1.04),.014,la,10);box(w*.40,-.03,1.02,.05,.012,.18,la);gira(n,x,y,ang)
def radiador(x,y,ang,k=9):
    n=len(S.objects);m=mat((150,142,124),.55,.3)
    for i in range(k):o=sph(0,0,0,1,m,n=10,k=8);o.location=((i-k/2+.5)*.085,-.11,.42);o.scale=(.036,.07,.31)
    for z in(.18,.66):cyl((-k*.045,-.11,z),(k*.045,-.11,z),.022,m,12)
    cyl((k*.045,-.11,.18),(k*.045+.12,-.11,.18),.016,mat((96,60,40),.6),10);cyl((k*.045+.12,-.11,.18),(k*.045+.12,-.11,0),.016,mat((96,60,40),.6),10);gira(n,x,y,ang)
def extintor(x,y,ang):
    n=len(S.objects);pr=mat((20,20,24));cyl((0,-.1,.72),(0,-.1,1.12),.075,mat((170,30,28),.3),20);cyl((0,-.1,1.12),(0,-.1,1.2),.03,pr,10);box(0,-.1,1.22,.1,.05,.03,pr);fio([(0,-.1,1.18),(.1,-.13,1.12),(.09,-.12,.86)],.011);box(0,-.182,.92,.09,.006,.13,mat((210,204,190),.7),bev=0);gira(n,x,y,ang)
def entulho(x,y,r,n=14,sem=1,alto=1):
    """pedaços de reboco e tijolo caídos ao pé da parede"""
    rg=random.Random(sem)
    for i in range(n):
        a=rg.random()*6.28;d=r*rg.random()**.7;t=rg.uniform(.02,.11);o=box(x+d*math.cos(a),y+d*math.sin(a),t*.3*alto,t*1.5,t,t*.6,mat([(128,118,104),(110,58,44),(92,86,80)][i%3],.9),rg.random()*3,.006);o.rotation_euler.x=rg.uniform(-.3,.3)
def papel_amassado(x,y,z=0,r=.045):
    o=sph(x,y,z+r*.8,r,mat((196,186,166),.9),n=7,k=5);o.rotation_euler.z=x*9
def copo_caido(x,y,z,c,ang=0):
    cyl((x,y,z+.035),(x+.1*math.cos(ang),y+.1*math.sin(ang),z+.04),.034,mat(c,.4),16,.044)
def baleiro(x,y):
    """máquina de chiclete"""
    v=mat((160,28,34),.25);cr=mat((160,160,166),.25,.9);cyl((x,y,0),(x,y,.05),.2,v,24);cyl((x,y,.05),(x,y,.72),.05,cr,14);cyl((x,y,.72),(x,y,1.0),.15,v,24,.19);box(x-.13,y-.13,.86,.13,.13,.12,cr,.78);rg=random.Random(4);cyl((x,y,1.4),(x,y,1.47),.11,v,20)
    for i in range(90):
        a=rg.random()*6.28;t=rg.random();d=.2*math.sqrt(rg.random());z=1.0+t*.17
        sph(x+d*math.cos(a),y+d*math.sin(a),z,.026,mat([(196,44,48),(46,90,170),(220,170,50),(60,150,90),(230,230,226)][i%5],.3),n=8,k=6)
    for i in range(10):a=i*math.pi/5;cyl((x+.2*math.cos(a),y+.2*math.sin(a),1.0),(x+.11*math.cos(a),y+.11*math.sin(a),1.42),.005,cr,6)
# ---- cenários: cada um devolve lista de (nome, função que cria objetos)
def palco():
    cam((0,-1.75,2.35),(0,1.2,1.9),62)
    floor(-5,-6,5,3);box(0,1.55,.22,6.6,2.7,.44,mat((74,38,30),.35,g=.6));box(0,.18,.46,6.7,.1,.06,mat((190,140,50),.35,.6))
    wallq((-5,2.95),(5,2.95),0,3.4);wallq((-5,-6),(-5,2.95),0,3.4,flipu=.3);wallq((5,2.95),(5,-6),0,3.4,flipu=.2);ceil(-5,-6,5,3,3.4)
    curtain(-2.5,2.5,2.75,.44,3.2);curtain(-3.15,-2.35,2.4,.44,3.3,(110,12,24));curtain(2.35,3.15,2.4,.44,3.3,(110,12,24));box(0,2.35,3.12,6.4,.12,.36,mat((96,30,36),.6))
    post('placa.png',(0,2.27,3.0),2.9,0);post('p0.png',(-3.95,2.9,2.35),1.25,0,roll=-6);balloons(3.95,2.1,0,5);gift(3.75,1.2,0,.6,(170,60,50),(230,190,80),.3);gift(4.35,.8,0,.45,(60,70,150),(220,220,230),-.2);gift(-4.1,1.6,0,.55,(190,110,40),(120,40,130),.2)
    for i in range(9): box(-2.4+i*.6,.13,.5,.05,.05,.05,mat((255,190,90),e=5))
    for x,c in((-2,(255,190,150)),(0,(255,220,180)),(2,(230,180,220))): light('SPOT',(x*1.1,-2.6,3.3),330,c,.12,(x*.8,1.6,1.3),46)
    light('AREA',(0,-5,3.2),60,(110,120,230),3,(0,1,1));light('POINT',(-3.9,.6,2.9),22,(255,190,120),.2);light('POINT',(4.1,-.2,2.9),18,(255,170,130),.2)
    return
def salao():
    cam((-4.2,-4.5,2.8),(1.3,1.7,.8),76,roll=-2)
    X,Y,Z=7,5,3.2;t='papel.webp';piso(-5,-5,X,Y,'ladrilho_salao.webp');wallq((-5,-5),(-5,Y),0,Z,t,.13);forro(-5,-5,X,Y,Z,((5,11),(14,6),(9,15)));v1,v2=((7.3,8.9,2.35),),((.7,2.3,2.35),)
    # saídas: sala de jogos ao norte; corredor esquerdo e boca da ventilação a leste
    parede((-5,Y),(X,Y),Z,.42,t,v1);parede((X,Y),(X,-5),Z,.3,t,v2);frisos((-5,-5),(-5,Y),Z);frisos((-5,Y),(X,Y),Z,vaos=v1);frisos((X,Y),(X,-5),Z,vaos=v2)
    letreiro('SALA DE JOGOS',(3.1,Y-.07,2.66),1.7,0,(236,120,220));letreiro('CORREDOR',(X-.07,3.5,2.66),1.5,-90,(250,214,140));light('POINT',(3.1,Y+.8,1.6),26,(225,90,235),.3);light('POINT',(X+.8,3.5,2.0),7,(255,200,140),.2)
    boca_duto((X-.02,.6,2.5),-90)
    cs=[(196,44,48),(46,90,170),(220,170,50),(120,60,160)]
    for ti,(x,y) in enumerate(((-1.4,-.5),(1.9,-.5),(-1.4,2.5),(1.9,2.5),(5.1,-.5),(5.1,-3.2))):
        box(x,y,.745,2.12,.87,.04,mat((206,196,180),.55));toalha(x,y,2.12,.87,.755,.40,((150,78,176),(176,52,70),(66,96,176))[ti%3],ti)
        for q in(-.7,.7):cyl((x+q,y,0),(x+q,y,.6),.04,mat((90,90,96),.3,.8));box(x+q,y,.03,.08,.62,.05,mat((90,90,96),.3,.8))
        for i in range(3):
            for q in(-1,1):
                hx=x-.7+i*.7;g=random.uniform(-.05,.05)
                if (i*3+ti+q)%7==0:copo_caido(hx,y+q*.2,.765,cs[(i+ti)%4],random.random()*6)
                else:cyl((hx,y+q*.24+g,.765),(hx,y+q*.24+g,1.03),.085,mat(cs[(i+ti+(q>0))%4],.5,g=.3),24,.004);sph(hx,y+q*.24+g,1.035,.022,mat((226,214,190),.8),n=10,k=8);cyl((hx,y+q*.24+g,.765),(hx,y+q*.24+g,.772),.1,mat(cs[(i+ti+(q>0))%4],.5,g=.3),24)
                cyl((hx+.23,y+q*.25,.765),(hx+.23,y+q*.25,.773),.07,mat((214,210,204),.3),24,.1)
                if (i+ti)%2:box(hx+.23,y+q*.25,.797,.07,.05,.045,mat((120,72,50),.8),random.random()*3);box(hx+.23,y+q*.25,.823,.07,.05,.008,mat((226,196,196),.6),random.random()*3)
                else:cyl((hx+.36,y+q*.2,.765),(hx+.36,y+q*.2,.87),.032,mat(cs[(ti+i+2)%4],.4),16,.042)
                if (ti,i,q) in((0,1,-1),(3,2,-1),(4,0,1)):cadeira(hx+.1,y+q*1.02,.2,random.uniform(-.6,.6)+(0 if q>0 else math.pi),Matrix.Rotation(1.5,4,'X'));continue
                cadeira(hx,y+q*random.uniform(.74,.92),0,random.uniform(-.3,.3)+(0 if q>0 else math.pi))
    # o bolo que ninguém cortou, e os bichos que ficaram
    cr=mat((226,206,196),.5);ro=mat((186,84,110),.5);bx,by=1.9,-.5;cyl((bx+.05,by,.765),(bx+.05,by,.775),.2,mat((150,150,156),.3),28);cyl((bx+.05,by,.775),(bx+.05,by,.89),.16,cr,32);cyl((bx+.05,by,.89),(bx+.05,by,.98),.1,ro,32)
    for i in range(12):a=i*math.pi/6;sph(bx+.05+.15*math.cos(a),by+.15*math.sin(a),.89,.022,ro,.8,10,6)
    pelucia(-3.6,3.9,0,-30,(120,92,70));pelucia(6.55,-3.9,0,-120,(150,120,140),1)
    # bandeirinhas de um lado ao outro, com uma ponta caída
    for k,(a,b,fl) in enumerate((((-5,.6),(.3,Y),.30),((X,-.9),(3.2,-5),.34),((-5,3.4),(-2.2,Y),.22))):
        n=int(math.dist(a,b)/.42);h=math.atan2(b[1]-a[1],b[0]-a[0]);u=(math.cos(h)*.13,math.sin(h)*.13);L=[]
        for i in range(n+1):t=i/n;L.append((a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,Z-.1-fl*4*t*(1-t)))
        for P,Q in zip(L,L[1:]):cyl(P,Q,.004,mat((190,180,160),.8),5)
        for i,(x,y,z) in enumerate(L[1:-1]):
            if (i*7+k)%11:o=mesh([(x-u[0],y-u[1],z),(x+u[0],y+u[1],z),(x+random.uniform(-.03,.03),y,z-.3)],[(0,1,2)],mat(cs[(i+k)%4],.8))
    corneta(1.62,Y,2.78,0);baleiro(6.45,-2.35);cyl((-.1,4.62,0),(-.1,4.62,.62),.17,mat((70,84,78),.5,.5),22,.21)
    for i in range(7):papel_amassado(-.1+random.uniform(-.35,.35),4.45+random.uniform(-.4,.12),0 if i>2 else .6)
    cano([(-5,Y-.12,3.02),(X,Y-.12,3.02)],.05,mat((104,92,80),.5,.6),mat((86,88,94),.4,.7))
    for i in range(170):box(random.uniform(-4.5,6.6),random.uniform(-4.2,4.6),.004,.05,.03,.003,mat(cs[i%4],.8),random.random()*3,0)
    for i in range(12):box(random.uniform(-4,6),random.uniform(-3.5,4),.005,.21,.28,.003,mat((190,180,160),.8),random.random()*3,0)
    for x,y,c in((-3.1,-1.9,0),(.3,-2.3,2),(3.6,1.1,1),(-3.2,1.9,3)):sph(x,y,.13,.14,mat(cs[c],.25),1.08)
    entulho(-1.75,1.75,.5,16,3);entulho(3.7,-1.2,.45,14,5)
    for i in range(10):
        x=-4.4+i*.68;box(x,Y-.06,2.95-.12*math.sin((i%5)/4*math.pi),.3,.01,.26,mat(cs[i%4],.7,g=.3),bev=0)
    post('p1.png',(-2.9,Y-.05,1.85),.95,0,roll=3);post('p2.png',(5.2,Y-.05,1.8),.95,0,roll=-2);post('p3.png',(X-.06,-1.6,1.8),.95,-90);post('p4.png',(.6,Y-.05,1.8),.95,0,roll=2);balloons(6.3,4.4,0,5);gift(6.2,1.7,0,.5,(60,70,150),(220,190,90),.3);balloons(-4.5,4.4,0,4)
    bulb(-1.4,1,Z,.7,105);bulb(2.4,3.2,Z,.7,70,(255,180,120));bulb(5.1,-.6,Z,.7,90,(255,196,130));light('POINT',(3.4,3.9,2.9),20,(255,190,140),.15);light('AREA',(-4,-4.6,3),120,(120,130,230),2,(1,1,0))
def corredor(side):
    def f():
        q=side;cam((q*.55,-3.9,2.62),(-q*.12,2.2,.95),64,roll=q*3)
        t='reboco.webp';X=1.25;piso(-X,-5,X,6,'ladrilho_corredor.webp',.42);wallq((-X,-5),(-X,6),0,3,t,.08);wallq((X,6),(X,-5),0,3,t,.55);wallq((-X,6),(X,6),0,3,t,.3);forro(-X,-5,X,6,3,((1 if q>0 else 2,11),))
        frisos((-X,-5),(-X,6),3,(104,32,34),((8.25,9.11,2.1),) if q>0 else ());frisos((X,6),(X,-5),3,(104,32,34),((1.89,2.75,2.1),) if q<0 else ());frisos((-X,6),(X,6),3,(104,32,34),((.72,1.78,2.2),))
        porta_madeira(0,5.98,0,.94,2.14);porta_madeira(-q*(X-.01),3.68,90*q)
        # canos com cinta, fiação e caixa de passagem do lado da câmera
        fe=mat((104,92,80),.5,.6);st=mat((88,86,90),.4,.7);w=q*1.14
        cano([(w,-5,2.80),(w,6,2.80)],.06,mat((150,142,126),.7),fe);cano([(w+q*.03,-5,2.65),(w+q*.03,2.95,2.65),(w+q*.03,2.95,0)],.028,fe,st);cano([(w+q*.05,-5,2.56),(w+q*.05,6,2.56)],.018,mat((120,64,46),.4,.7),st);registro(w+q*.0,2.95,1.15,-90*q,.09)
        quadro_luz(q*X,1.15,1.62,-90*q,0)
        fio([(q*1.2,1.15,1.95),(q*1.16,1.0,2.3),(q*1.19,.7,2.62)],.01)
        post('p%d.png'%(3 if q<0 else 2),(-q*1.235,1.7,1.93),.72,90*q,roll=3);post('note.png',(-q*1.235,-.4,1.72),.34,90*q,roll=-5);post('p1.png',(q*1.235,4.4,1.9),.74,-90*q,roll=-4)
        radiador(-q*X,.35,90*q);extintor(-q*X,-1.75,90*q)
        # o que largaram no chão
        balde(q*.93,4.75,40*q);cadeira(-q*.85,5.05,0,-q*1.2);caixa(q*.98,3.62,0,.46,.42,.2,(116,82,50));caixa(q*.96,3.66,.42,.36,.26,-.25,(126,90,56))
        entulho(-q*.95,1.15,.34,20,2);entulho(q*.35 if q<0 else -.35,.7,.4,14,6,.7);entulho(q*1.0,-2.2,.22,10,9)
        for i in range(15):box(random.uniform(-1,1),random.uniform(-2.6,5),.006,.2,.28,.004,mat((190,180,160) if i%4 else (170,150,96),.8),random.random()*3,0)
        for i in range(4):papel_amassado(random.uniform(-.9,.9),random.uniform(-1.5,4))
        light('POINT',(0,5.75,2.62),2.2,(255,40,30),.05,boneco=False);box(0,5.92,2.62,.34,.06,.13,mat((190,24,20),e=1.6))
        bulb(0,3.6,3,.35,70);light('POINT',(0,-3.6,2.6),30,(150,160,240),.3);light('POINT',(0,-.9,2.85),14,(255,190,140),.15)
    return f
def caixa(x,y,z,l,a,rz=0,c=(120,84,50)):
    """caixa de papelão com fita"""
    box(x,y,z+a/2,l,l*.85,a,mat(c,.8),rz);box(x,y,z+a/2,l*.14,l*.86,a*1.012,mat((168,140,96),.6),rz,0)
def estante(x,y,larg,niveis,cores,ang=0):
    """estante de metal encostada em y, virada para -y (ang gira em volta de x,y)"""
    me=mat((110,110,116),.35,.85);n=len(S.objects);k=int(larg/.48)
    for z in niveis:
        box(0,0,z,larg,.42,.04,me)
        for i in range(k):
            px=-larg/2+.24+i*(larg-.48)/max(1,k-1);c=random.choice(cores);r=random.random()
            if z==niveis[-1] or r<.35:caixa(px,0,z+.02,.36,random.uniform(.2,.3),random.uniform(-.2,.2),(130,92,56))
            elif r<.6:
                for q in(-.09,.09):cyl((px+q,-.05,z+.02),(px+q,-.05,z+.24),.075,mat(c,.45),14)
            elif r<.8:sph(px,-.03,z+.17,.15,mat(c,.45))
            else:box(px,0,z+.13,.3,.3,.22,mat(c,.6),random.uniform(-.3,.3))
    for q in(-1,1):box(q*(larg/2),0,niveis[-1]/2,.05,.4,niveis[-1]+.1,me)
    gira(n,x,y,ang)
def gira(n,x,y,ang):
    """leva para (x,y) e gira tudo o que foi criado depois do objeto n"""
    m=Matrix.Translation((x,y,0))@Matrix.Rotation(math.radians(ang),4,'Z')
    for o in list(S.objects)[n:]:
        if o.type=='MESH':o.matrix_world=m@o.matrix_basis
def estoque():
    """onde o Ed foi largado, no meio das caixas"""
    cam((2.2,-2.9,2.5),(-.5,1.2,.95),70,roll=8);random.seed(5)
    t='wall2.png';floor(-3,-3.5,3,2.6,.5,(96,90,84),(80,74,70));parede((-3,2.6),(3,2.6),3,tex=t);wallq((-3,-3.5),(-3,2.6),0,3,t);wallq((3,2.6),(3,-3.5),0,3,t);ceil(-3,-3.5,3,2.6)
    cs=[(150,60,50),(90,100,120),(190,150,70),(120,60,120),(206,196,180)]
    estante(1.6,2.35,2.4,(.5,1.15,1.8,2.4),cs);estante(-2.72,-.35,2.3,(.35,1.0,1.65,2.25),cs,90)
    # pilhas de caixas no canto, dos dois lados do Ed
    for x,y,z,l,a,r in((-2.4,2.1,0,.8,.62,.15),(-2.45,2.15,.62,.62,.46,-.2),(-2.3,2.1,1.08,.42,.34,.3),(.05,2.2,0,.6,.5,.12),(.1,2.25,.5,.44,.34,-.25),(2.5,-.5,0,.66,.6,.3),(2.45,.35,0,.5,.4,-.2)):caixa(x,y,z,l,a,r)
    # sacos de farinha, balde e esfregão
    for x,y,z,r in((.95,1.35,.12,.2),(1.15,1.4,.33,-.15),(1.65,1.3,.12,1.4)):o=sph(0,0,0,.3,mat((188,176,150),.8),.42);o.location=(x,y,z);o.scale=(1.25,.8,1);o.rotation_euler.z=r
    cyl((-1.85,-1.55,0),(-1.85,-1.55,.3),.13,mat((200,160,50),.5),18,.17);cyl((-1.8,-1.5,.2),(-2.5,-1.75,1.55),.016,mat((150,110,70),.7),8)
    # cadeiras do salão empilhadas
    for i in range(4):
        z=.42+i*.13;box(2.45,1.55,z,.38,.36,.04,mat((150,40,40),.45),.1*i);box(2.45,1.73,z+.24,.38,.03,.46,mat((150,40,40),.45),.1*i)
    for q in(-.15,.15):
        for w in(-.14,.14):cyl((2.45+q,1.55+w,0),(2.45+q,1.55+w,.42),.013,mat((120,120,126),.3,.9),8)
    post('p1.png',(-.65,2.55,2.05),.8,0,roll=-7);post('note.png',(-2.96,1.45,1.7),.3,90,roll=4)
    for i in range(8):box(random.uniform(-1.8,1.6),random.uniform(-1.8,1.2),.006+i*.001,.2,.28,.004,mat((190,180,160),.8),random.random()*3,0)
    bulb(-.3,.3,3,.75,62,(255,196,120));light('POINT',(1.9,-2.8,2.3),45,(150,160,240),.3);light('POINT',(-.7,.9,2.7),16,(255,190,130),.12)
def fliper(x,y,ang,c,tela,desenho):
    """máquina de fliperama virada para -y"""
    n=len(S.objects);pr=mat((22,20,28),.5);cm=mat(c,.5)
    for q in(-1,1):box(q*.33,.0,.92,.05,.74,1.84,cm)
    box(0,.06,.45,.62,.6,.9,pr);box(0,-.24,.93,.62,.42,.07,pr);box(0,.2,1.35,.62,.3,.9,pr);box(0,-.16,1.72,.62,.42,.2,pr)
    quad((-.27,-.375,1.64),(.27,-.375,1.64),(.27,-.375,1.80),(-.27,-.375,1.80),mat(tuple(v//11 for v in tela),e=20))
    quad((-.25,-.02,1.04),(.25,-.02,1.04),(.25,.045,1.52),(-.25,.045,1.52),mat(tuple(v//22 for v in tela),e=9))
    # figurinha de pixels na tela
    k=.034;L=desenho.split('/')
    for r,l in enumerate(L):
        for i,ch in enumerate(l):
            if ch=='#':z=1.40-r*k;box((i-len(l)/2+.5)*k,-.03+(z-1.04)*.135,z,k*.95,.012,k*.95,mat(tuple(v//5 for v in tela),e=9),bev=0)
    cyl((-.15,-.3,.96),(-.15,-.3,1.06),.012,mat((150,150,156)),8);sph(-.15,-.3,1.07,.03,mat((200,36,36)),n=12,k=8)
    for i in range(3):cyl((.03+i*.09,-.3,.965),(.03+i*.09,-.3,.98),.026,mat([(230,190,50),(60,150,220),(210,50,60)][i]),12)
    for q in(-.1,.1):box(q,-.245,.55,.09,.02,.13,mat((120,110,70)));box(q,-.258,.57,.012,.01,.05,mat((255,90,60),e=3),bev=0)
    gira(n,x,y,ang);p=Matrix.Rotation(math.radians(ang),4,'Z')@Vector((0,-.55,0));light('POINT',(x+p.x,y+p.y,1.35),7,tela,.12,boneco=False)
def sala_jogos():
    """comprida e estreita; a câmera fica no canto oeste e o Robby espera lá no fundo"""
    cam((-4.45,-1.35,2.65),(1.6,.12,1.05),72,roll=-5);random.seed(3)
    X,Y=4.8,1.9;floor(-X,-Y,X,Y,.4,(96,58,118),(26,22,48));parede((-X,Y),(X,Y),3.1);parede((X,Y),(X,-Y),3.1,.4);parede((X,-Y),(-X,-Y),3.1,.2,vaos=((.45,2.0,2.35),));wallq((-X,-Y),(-X,Y),0,3.1);ceil(-X,-Y,X,Y,3.1)
    inv='..#..#../.######./##.##.##/########/#.####.#/..#..#..';cor='.##.##./#######/#######/.#####./..###../...#...';fan='.####./######/#.##.#/######/######/#.##.#'
    for i,(c,te,d) in enumerate((((150,34,48),(90,230,120),inv),((40,70,150),(240,90,170),cor),((190,140,40),(90,190,250),fan),((90,40,130),(250,200,80),inv),((30,110,100),(240,100,80),fan))):fliper(-2.75+i*1.02,1.42,-20+random.uniform(-3,3),c,te,d)
    # mesa de disco
    x,y=.15,-1.08;box(x,y,.72,2.1,1.0,.16,mat((36,40,120),.4));box(x,y,.805,1.94,.84,.02,mat((214,220,230),.3));box(x,y,.822,.03,.84,.004,mat((200,40,50)),bev=0);cyl((x,y,.816),(x,y,.82),.17,mat((200,40,50)),24);cyl((x,y,.818),(x,y,.824),.145,mat((214,220,230),.3),24)
    for q in(-1,1):box(x,y+q*.47,.85,2.12,.06,.09,mat((200,60,60),.4));box(x+q*1.03,y,.85,.06,1.0,.09,mat((200,60,60),.4));box(x+q*.75,y,.33,.14,.7,.62,mat((22,20,28),.5))
    cyl((x-.55,y+.12,.82),(x-.55,y+.12,.86),.06,mat((230,60,60)),16);cyl((x+.6,y-.15,.82),(x+.6,y-.15,.86),.06,mat((60,160,90)),16);cyl((x+.1,y+.2,.82),(x+.1,y+.2,.832),.045,mat((240,200,60)),16)
    # balcão de prêmios no fundo, com bichinhos e presentes
    box(4.3,.95,.5,.5,1.6,1.0,mat((112,46,120),.5));box(4.28,.95,1.02,.6,1.7,.05,mat((206,196,180),.5))
    bc=[(196,44,48),(46,90,170),(220,170,50),(50,150,90),(230,120,170)]
    for z in(1.55,2.1):box(4.66,.6,z,.28,2.3,.04,mat((110,72,44),.7))
    for z in(1.57,2.12):
        for i in range(7):
            yy=-.42+i*.34;c=mat(bc[(i+int(z*7))%5],.6);sph(4.6,yy,z+.09,.09,c,n=12,k=8);sph(4.58,yy,z+.22,.07,c,n=12,k=8)
            for q in(-.045,.045):sph(4.58,yy+q,z+.29,.025,c,n=8,k=6)
    gift(4.25,1.35,1.045,.26,(170,60,50),(230,190,80),.3);gift(4.3,.65,1.045,.2,(60,70,150),(220,220,230),-.2)
    letreiro('PRÊMIOS',(4.72,.6,2.66),1.35,-90,(255,206,90));letreiro('JOGOS',(-.9,Y-.07,2.55),1.5,0,(120,210,255))
    # máquina de pegar bichinho
    x,y=2.75,-1.42;box(x,y,.45,.8,.8,.9,mat((190,50,90),.4));box(x,y,1.98,.8,.8,.24,mat((190,50,90),.4));box(x,y+.41,1.98,.6,.01,.14,mat((62,50,24),e=9),bev=0)
    for a in(-.37,.37):
        for b in(-.37,.37):box(x+a,y+b,1.38,.05,.05,.98,mat((206,196,180),.4))
    for i in range(16):sph(x+random.uniform(-.26,.26),y+random.uniform(-.26,.26),.98+random.uniform(0,.16),.1,mat(bc[i%5],.6),n=12,k=8)
    cyl((x,y,1.86),(x,y,1.5),.012,mat((150,150,156)),8);cyl((x,y,1.52),(x,y,1.46),.06,mat((150,150,156)),10);light('POINT',(x,y,1.7),6,(255,220,170),.08,boneco=False)
    # tubos de neon
    box(0,Y-.03,2.86,9.3,.03,.035,mat((74,18,60),e=14),bev=0);box(0,-Y+.03,2.86,9.3,.03,.035,mat((16,54,78),e=14),bev=0)
    light('AREA',(0,1.5,2.8),22,(240,80,205),.3,(0,-.4,0),sizey=8);light('AREA',(0,-1.5,2.8),22,(80,180,255),.3,(0,.4,0),sizey=8);light('SPOT',(.2,-.9,2.95),190,(255,214,170),.12,(1.7,.35,1.0),58);light('POINT',(.2,-.9,2.5),16,(255,190,210),.2,boneco=False);light('POINT',(-4.0,-.9,2.4),12,(130,140,240),.3)
    for i in range(14):box(random.uniform(-3.5,3.2),random.uniform(-.4,.8),.006,.05,.09,.003,mat((226,176,60),.8),random.random()*3,0)
def playground():
    """a ventilação passa por cima, de um lado ao outro da sala"""
    cam((.75,-3.35,2.95),(.1,1.5,2.0),80,roll=-1);random.seed(9)
    X,Y,Z=4.3,3.7,4.3;floor(-X,-Y,X,Y,.62,(66,120,150),(150,56,60));parede((-X,Y),(X,Y),Z,vaos=((3.35,4.85,2.5),));wallq((X,Y),(X,-Y),0,Z,flipu=.3);wallq((-X,-Y),(-X,Y),0,Z,flipu=.1);ceil(-X,-Y,X,Y,Z)
    letreiro('PLAYGROUND',(-.2,Y-.07,2.82),1.7,0,(255,206,90));light('POINT',(-.2,Y+.8,1.7),9,(255,190,130),.2)
    # ventilação: caixa de metal com emendas, presa no teto
    me=mat((118,120,126),.36,.8);y=.55;box(0,y,3.62,2*X,.95,.72,me)
    for i in range(8):
        x=-X+.5+i*1.1;box(x,y,3.62,.06,1.0,.77,me)
        if i%2:
            for q in(-1,1):box(x,y+q*.44,4.12,.04,.04,.4,me)
    for i in range(6):box(-1.35+i*.09,y-.482,3.62,.045,.02,.42,mat((14,14,18)),bev=0)
    # piscina de bolinhas
    cs=[(210,48,52),(52,110,200),(236,186,56),(60,165,95),(226,120,50)];x,y=-2.75,1.7
    for i in range(8):
        a=(i+.5)*math.pi/4;o=box(x+1.12*math.cos(a),y+1.12*math.sin(a),.28,.24,.98,.56,mat(cs[i%4],.5),a,.05)
    cyl((x,y,.02),(x,y,.3),1.05,mat(cs[1]),24)
    for i in range(230):
        a=random.random()*6.283;r=1.0*math.sqrt(random.random());sph(x+r*math.cos(a),y+r*math.sin(a),.33+random.uniform(0,.12)*(1.2-r),.085,mat(cs[i%5],.4),n=10,k=6)
    for px,py in((-1.35,.1),(-1.75,-.5),(-2.7,-.35),(-.9,1.9),(.9,-.3)):sph(px,py,.085,.085,mat(cs[int(px*py*10)%5],.4),n=12,k=8)
    # torre com telhado e escorregador
    x,y=2.35,2.35;pl=mat((236,186,56),.5);vm=mat((210,48,52),.45);az=mat((52,110,200),.5)
    for a in(-.62,.62):
        for b in(-.62,.62):box(x+a,y+b,1.35,.11,.11,2.7,pl)
    box(x,y,1.3,1.36,1.36,.1,az)
    for q in(-1,1):o=box(x+q*.4,y,2.86,1.0,1.5,.07,vm);o.rotation_euler.y=q*.62
    for z in(1.62,1.95):box(x+.62,y,z,.06,1.2,.07,vm);box(x,y+.62,z,1.2,.06,.07,vm)
    for i in range(5):box(x-.66,y,.22+i*.25,.05,.9,.05,vm)
    for q in(-1,1):box(x-.66,y+q*.45,.65,.06,.06,1.3,vm)
    n=16;P=[]
    for i in range(n+1):
        k=i/n;P.append((y-.68-2.35*k,.16+1.18*(1-k)**1.25))
    for i in range(n):
        (y0,z0),(y1,z1)=P[i],P[i+1]
        quad((x-.32,y0,z0),(x+.32,y0,z0),(x+.32,y1,z1),(x-.32,y1,z1),vm)
        for q in(-.32,.32):quad((x+q,y0,z0),(x+q,y1,z1),(x+q,y1,z1+.2),(x+q,y0,z0+.2),pl)
    for q in(-.3,.3):box(x+q,y-1.7,.3,.05,.05,.6,az)
    # cavalinho de mola e blocos de espuma
    hx,hy=.95,.75;cyl((hx,hy,0),(hx,hy,.03),.2,mat((90,90,96)),18)
    for i in range(5):cyl((hx,hy,.05+i*.07),(hx,hy,.085+i*.07),.1,mat((120,120,126)),14)
    o=sph(0,0,0,.24,mat((60,165,95),.5),.8);o.location=(hx,hy,.6);o.scale=(.8,1.5,1);cyl((hx,hy-.25,.62),(hx,hy-.42,.98),.09,mat((60,165,95),.5));o=sph(0,0,0,.14,mat((60,165,95),.5));o.location=(hx,hy-.5,1.02);o.scale=(.8,1.3,.9);cyl((hx-.2,hy-.36,.86),(hx+.2,hy-.36,.86),.02,vm,8)
    for bx,by,bz,l,c,r in((-3.75,-.55,0,.5,0,.3),(-3.7,-.5,.5,.4,2,-.2),(-3.15,-.95,0,.42,3,.7),(3.6,.0,0,.5,1,.2)):box(bx,by,bz+l/2,l,l,l,mat(cs[c],.5),r,.05)
    post('p2.png',(-3.0,Y-.05,2.1),1.0,0,roll=-4);post('p0.png',(.95,Y-.05,2.2),.95,0,roll=5);balloons(-1.65,3.2,0,4)
    bulb(-1.9,-.6,Z,1.0,90);bulb(2.4,-.2,Z,1.0,55,(255,186,120));light('SPOT',(-.6,-.4,3.1),130,(255,214,165),.15,(-.2,2.6,1.3),52);light('POINT',(.6,-3.0,3.0),26,(135,145,240),.3)
def cozinha():
    cam((-3.55,-2.35,2.65),(1.0,.75,.82),78,roll=-1);random.seed(13)
    X,Y=4,2.75;t='wall2.png';floor(-X,-Y,X,Y,.4,(176,178,170),(96,102,102));parede((-X,Y),(X,Y),3,tex=t,vaos=((.5,1.9,2.35),));wallq((X,Y),(X,-Y),0,3,t,flipu=.3);wallq((-X,-Y),(-X,Y),0,3,t);ceil(-X,-Y,X,Y)
    ac=mat((150,154,160),.3,.9);es=mat((96,98,104),.35,.9);pr=mat((26,26,30),.5);md=mat((132,92,56),.7)
    # fogão com coifa, no meio da parede do fundo
    x,y=.35,2.35;box(x,y,.45,1.5,.75,.9,ac);box(x,y-.385,.45,1.2,.02,.5,pr);box(x,y-.42,.75,1.1,.03,.03,ac);box(x,y+.35,1.15,1.5,.05,.5,ac)
    for i in range(4):
        px=x-.5+(i%2)*1.0;py=y-.17+(i//2)*.32;cyl((px,py,.9),(px,py,.925),.13,pr,18)
        sph(x-.51+i*.34,y-.4,.84,.028,mat((190,40,40)),n=10,k=6)
    cyl((x-.5,y+.15,.93),(x-.5,y+.15,1.2),.17,ac,20);cyl((x+.5,y-.17,.93),(x+.5,y-.17,1.0),.17,pr,20);box(x+.5,y-.46,.985,.03,.32,.02,pr)
    v=[(x-.85,y-.5,1.95),(x+.85,y-.5,1.95),(x+.85,y+.38,1.95),(x-.85,y+.38,1.95),(x-.3,y+.0,2.55),(x+.3,y+.0,2.55),(x+.3,y+.38,2.55),(x-.3,y+.38,2.55)];mesh(v,[(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],ac);box(x,y+.19,2.8,.6,.38,.5,ac);box(x,y-.06,1.95,1.72,.9,.06,es)
    # bancadas com pia, caixas de pizza
    for bx,l in((-1.15,1.45),(2.35,2.4)):
        box(bx,2.4,.44,l,.66,.86,es);box(bx,2.38,.9,l+.03,.72,.05,ac)
        for i in range(int(l/.5)):box(bx-l/2+.27+i*.5,2.06,.45,.44,.02,.68,ac);box(bx-l/2+.4+i*.5,2.04,.62,.02,.02,.16,pr)
    box(-1.15,2.36,.926,.62,.44,.01,pr);cyl((-1.15,2.62,.92),(-1.15,2.62,1.2),.02,ac,10);cyl((-1.15,2.62,1.2),(-1.15,2.42,1.18),.017,ac,10)
    for i in range(7):box(1.75+random.uniform(-.02,.02),2.38,.95+i*.05,.46,.46,.044,mat((206,196,176) if i%2 else (186,60,50),.8),random.uniform(-.12,.12),.004)
    for i in range(3):cyl((2.45+i*.22,2.45,.925),(2.45+i*.22,2.45,1.12+.05*(i%2)),.075,mat([(190,40,40),(220,170,60),(80,130,70)][i],.5),16)
    for z in(1.55,1.95):
        box(2.45,2.6,z,2.1,.28,.035,ac)
        for i in range(8):cyl((1.62+i*.24,2.58,z+.02),(1.62+i*.24,2.58,z+random.uniform(.12,.26)),.085,mat(random.choice([(206,196,180),(150,60,50),(190,150,70),(110,116,124)]),.5),14)
    # forno de pizza e geladeira na parede da direita
    box(3.45,.55,.95,1.0,1.5,1.9,es);box(2.94,.55,1.22,.03,1.2,.34,mat((64,22,5),e=8),bev=0);box(2.92,.55,1.02,.06,1.34,.05,ac);box(2.92,.55,1.42,.06,1.34,.05,ac);box(2.93,.55,.5,.03,1.2,.5,ac);light('POINT',(2.6,.55,1.25),14,(255,130,50),.15)
    box(3.5,-1.05,1.02,.95,1.2,2.04,ac)
    for q in(-1,1):box(3.01,-1.05+q*.295,1.05,.03,.56,1.85,ac);box(2.98,-1.05+q*.06,1.15,.04,.03,.5,pr)
    # ilha de inox com massa, molho, faca e pizzas
    x,y=.55,-.1;box(x,y,.88,2.3,.95,.05,ac);box(x,y,.3,2.1,.8,.03,ac)
    for a in(-1.05,1.05):
        for b in(-.4,.4):cyl((x+a,y+b,0),(x+a,y+b,.86),.028,ac,10)
    for px,py,q in((-.05,.05,1),(.65,-.18,1),(1.3,.1,0)):
        cyl((px,py,.906),(px,py,.93),.21,mat((206,160,96),.8),24)
        if q:
            cyl((px,py,.93),(px,py,.934),.18,mat((186,60,40),.6),24)
            for i in range(7):a=i*2.4;r=.045+.017*i;cyl((px+r*math.cos(a),py+r*math.sin(a),.934),(px+r*math.cos(a),py+r*math.sin(a),.94),.026,mat((226,190,96) if i%2 else (130,30,30),.6),10)
    cyl((1.0,-.35,.93),(1.4,-.3,.93),.03,md,12);cyl((-.4,-.3,.906),(-.4,-.3,1.02),.12,ac,18,.15);box(.25,.22,.915,.3,.03,.008,ac,.4)
    for i in range(4):cyl((.1+i*.3,.0,.32),(.1+i*.3,.0,.46+.06*(i%2)),.13,ac,18)
    # panelas penduradas em cima da ilha
    for q in(-1,1):cyl((x+q*.95,y,3),(x+q*.95,y,2.32),.01,pr,6)
    cyl((x-1.0,y,2.32),(x+1.0,y,2.32),.018,ac,10)
    for i in range(5):px=x-.8+i*.4;l=random.uniform(.16,.28);cyl((px,y,2.3),(px,y,2.3-l),.01,ac,6);cyl((px,y-.02,2.3-l-.15),(px,y+.03,2.3-l-.15),.15,es if i%2 else pr,20)
    # sacos de farinha e lixeira
    for px,py,z,r in((-3.5,1.5,.13,.2),(-3.45,1.55,.36,-.2),(-3.55,.85,.13,1.3)):o=sph(0,0,0,.32,mat((196,186,160),.8),.42);o.location=(px,py,z);o.scale=(1.25,.8,1);o.rotation_euler.z=r
    cyl((-1.6,1.75,0),(-1.6,1.75,.62),.19,es,20,.23)
    post('note.png',(-1.6,2.7,1.75),.32,0,roll=4);post('note.png',(-.75,2.7,1.68),.28,0,roll=-6);post('p4.png',(-3.95,.6,1.8),.8,90,roll=3)
    letreiro('COZINHA',(-2.8,Y-.07,2.62),1.3,0,(250,214,140))
    for i in range(7):sph(random.uniform(-1.5,2.3),random.uniform(-1.9,-1.0),.02,random.uniform(.05,.14),mat((206,196,176),.9),.08,n=12,k=6)
    # calhas de lâmpada fria
    for lx,e in((-1.6,40),(1.9,32)):box(lx,.2,2.94,.22,1.5,.07,es);box(lx,.2,2.895,.09,1.4,.02,mat((90,98,92),e=9),bev=0);light('AREA',(lx,.2,2.86),e,(214,236,220),.2,(lx,.2,0),sizey=1.4)
    light('POINT',(-3.2,-2.0,2.4),16,(150,165,240),.3)
def oficina():
    """a casa da coruja: bancada de conserto e uma passagem alta arrombada, com um vão escuro atrás"""
    cam((3.0,-3.1,3.25),(-1.05,2.0,1.72),66,roll=-2);random.seed(11)
    L=-6.4;t='wall2.png';md=mat((92,62,42),.8);bk=mat((13,11,13),.95);me=mat((110,110,116),.35,.85);wd=mat((110,72,44),.7)
    floor(L,-4,4.5,5.2,.5,(104,92,88),(34,30,34));ceil(L,-4,4.5,5.2,4.1);wallq((L,-4),(L,1.6),0,4.1,t);wallq((4.5,1.6),(4.5,-4),0,4.1,t)
    for x0,x1,z0,z1 in((L,-1.75,0,4.1),(.05,4.5,0,4.1),(-1.75,.05,3.5,4.1)):wallq((x0,1.6),(x1,1.6),z0,z1,t,flipu=(x0+4.5)/6)
    # vão atrás da passagem
    quad((L,5.2,0),(4.5,5.2,0),(4.5,5.2,4.1),(L,5.2,4.1),bk);quad((L,1.82,0),(L,5.2,0),(L,5.2,4.1),(L,1.82,4.1),bk)
    for x in(-1.81,.11):box(x,1.7,1.79,.14,.34,3.58,md)
    box(-.85,1.7,3.56,2.06,.36,.14,md);box((L-1.88)/2,1.57,.1,-1.88-L,.05,.2,md);box(2.35,1.57,.1,4.3,.05,.2,md)
    # tábuas arrancadas
    for x,y,z,l,ry in((-1.55,1.47,3.05,.95,24),(-.15,1.47,.5,1.15,-16),(-1.75,1.46,1.3,.6,-38)):o=box(x,y,z,l,.05,.2,md);o.rotation_euler.y=math.radians(ry)
    for x,y,rz in((-.9,.5,.5),(.2,.1,-.9),(-2.1,-.3,1.3)):box(x,y,.03,1.3,.18,.04,md,rz)
    # bancada com cabeça sem capa, braço solto, furadeira e luminária
    x,y=-3.75,1.12;box(x,y,.9,2.9,.85,.07,wd);box(x,y+.1,.35,2.7,.6,.04,wd)
    for a in(-1.35,1.35):
        for b in(-.34,.34):box(x+a,y+b,.44,.09,.09,.88,wd)
    sph(x+.75,y,1.13,.2,mat((196,186,176),.45));cl=mat((196,186,176),.45)
    for q in(-1,1):sph(x+.75+q*.085,y-.17,1.17,.05,mat((230,226,216),.3),n=14,k=8);sph(x+.75+q*.085,y-.215,1.17,.022,mat((20,20,24),.2),n=10,k=6);cyl((x+.75+q*.13,y,1.27),(x+.75+q*.19,y,1.5),.035,me,10,.02)
    box(x+.75,y-.12,.98,.22,.16,.05,me);cyl((x-.35,y-.12,.98),(x+.1,y-.25,.98),.055,cl,14);sph(x+.13,y-.26,.98,.065,me,n=12,k=8);cyl((x+.13,y-.26,.98),(x+.42,y-.1,.98),.045,cl,14)
    box(x-.85,y+.05,1.03,.34,.24,.2,mat((160,40,40),.4,.4),.3);box(x-1.2,y-.1,.98,.2,.3,.1,mat((60,90,140),.5),-.2)
    for i in range(7):cyl((x-.2+i*.1,y+.28,.94),(x-.2+i*.1,y+.28,1.02+.03*(i%3)),.03,mat([(190,150,70),(90,100,120),(150,60,50)][i%3],.5),10)
    # ferramentas na parede
    box(x,1.57,1.95,2.5,.03,.95,mat((74,60,48),.8))
    for i in range(9):
        px=x-1.1+i*.275;l=random.uniform(.25,.5);cyl((px,1.53,2.25),(px,1.53,2.25-l),.018,me,8);box(px,1.53,2.29,.05,.05,.14,mat([(160,60,40),(190,150,60),(60,90,140)][i%3],.4))
        if i%3==1:box(px,1.53,2.25-l,.14,.03,.07,me)
    # guincho com um corpo pendurado
    gx,gy=-2.75,-.55;am=mat((196,150,44),.5);box(gx-.75,gy,1.2,.12,.12,2.4,am);o=box(gx-.3,gy,2.42,1.25,.1,.12,am);o=box(gx-.5,gy,1.95,.75,.07,.07,am);o.rotation_euler.y=-.85
    for q in(-1,1):box(gx-.3,gy+q*.35,.08,1.1,.09,.1,am);box(gx-.75,gy+q*.17,.08,.1,.45,.1,am)
    for i in range(7):cyl((gx+.2,gy,2.36-i*.09),(gx+.2,gy,2.30-i*.09),.02 if i%2 else .03,me,8)
    pe=mat((150,120,96),.8);o=sph(0,0,0,.3,pe,1.25);o.location=(gx+.2,gy,1.36);o.scale=(1,.75,1);cyl((gx+.2,gy,1.7),(gx+.2,gy,1.82),.06,me,12);sph(gx+.2,gy-.13,1.38,.2,mat((186,166,140),.8),1.2)
    for q in(-1,1):sph(gx+.2+q*.33,gy,1.6,.085,me,n=12,k=8);cyl((gx+.2+q*.34,gy,1.55),(gx+.2+q*.4,gy-.03,1.18),.07,pe,14);cyl((gx+.2+q*.4,gy-.03,1.12),(gx+.2+q*.39,gy-.12,.8),.035,me,10)
    for q in(-.1,.08,.0):cyl((gx+.2+q,gy,1.02),(gx+.2+q*2,gy-.05,.62+abs(q)),.009,mat((180,40,40) if q else (40,60,150)),6)
    # estante de peças e caixas do lado direito
    estante(2.35,1.33,2.1,(.45,1.1,1.75),[(150,60,50),(90,100,120),(190,150,70),(206,196,180)])
    for bx,by,z,l,a,r in((-5.7,.9,0,.95,.8,.14),(-5.75,.95,.8,.6,.45,-.2),(-5.0,-.4,0,.55,.44,.5),(.85,1.15,0,.6,.5,.2),(.88,1.18,.5,.42,.32,-.3)):caixa(bx,by,z,l,a,r,(104,74,48))
    post('p0.png',(2.2,1.55,2.75),.95,0,roll=9);post('note.png',(.62,1.58,1.9),.32,0,roll=-7);post('p4.png',(-5.7,1.55,2.4),.8,0,roll=-12)
    for i in range(12):box(random.uniform(-2.6,1.8),random.uniform(-1.2,1.3),.008+i*.001,.2,.28,.004,mat((176,166,146),.8),random.random()*3,0)
    # penas caídas perto da passagem
    for i in range(9):box(random.uniform(-1.9,.4),random.uniform(.5,2.4),.02+i*.001,.07,random.uniform(.25,.42),.006,mat((112,86,64),.8),random.random()*3,0)
    bulb(1.9,-.4,4.1,.9,40,(255,196,130));bulb(-3.75,.7,4.1,1.3,34,(255,200,130));light('POINT',(2.6,-2.6,3.3),16,(150,165,245),.3);light('SPOT',(1.0,-.9,2.9),95,(255,208,160),.15,(-.75,2.6,2.2),46)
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
    t='papel.webp';piso(-5,-3,5,5,'ladrilho_escritorio.webp');forro(-5,-3,5,5,2.95);frisos((-1.7,2.7),(1.7,2.7),2.95)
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
        P=e-u*3;Q=e+u*3; P,Q=(P,Q) if q>0 else (Q,P); wallq(tuple(P),tuple(Q),0,2.95,'reboco.webp',.2);frisos(tuple(P),tuple(Q),2.95,(104,32,34))
        post('p%d.png'%(3 if q<0 else 2),(*(e-n*.02+u*.25*(1)),1.7),.75,math.degrees(ang)+(0 if q>0 else 180),roll=3)
        DOOR[q]=(c,n,u,ang,b-a,Z)
        cc=p(b+.28);nn=-n;box(cc[0]+nn.x*.02,cc[1]+nn.y*.02,1.3,.22,.05,.4,mat((70,72,78),.4,.6),ang)
        for z,cl in((1.4,(200,40,30)),(1.21,(220,210,180))): sph(cc[0]+nn.x*.05,cc[1]+nn.y*.05,z,.045,mat(cl,.3,g=0,e=1.2))
    # duto na parede da frente
    box(0,2.68,2.025,1.25,.08,.09,st);box(0,2.68,2.815,1.25,.08,.09,st);box(-.57,2.68,2.42,.1,.08,.86,st);box(.57,2.68,2.42,.1,.08,.86,st)
    # mesa
    dk=mat((58,36,28),.45);la=mat((150,120,60),.35,.9);pr=mat((22,22,26),.45);cz=mat((58,56,60),.5);cr=mat((150,150,156),.3,.8)
    tbox(0,1.35,.8,3.0,.9,.07);box(0,.905,.8,3.0,.02,.05,dk);tbox(0,1.72,.42,2.9,.05,.75)
    for q in(-1,1):
        tbox(q*1.3,1.35,.4,.5,.8,.76)
        for z in(.2,.43,.65):tbox(q*1.3,.945,z,.42,.02,.19);cyl((q*1.3-.06,.92,z),(q*1.3+.06,.92,z),.01,la,8)
    # teclado, telefone, lanterna, lápis e o que ficou do lanche
    box(-.62,1.21,.85,.44,.15,.022,mat((150,144,128),.6),-.04)
    for i in range(4):
        for j in range(13):box(-.62-.19+j*.031,1.165+i*.031,.866,.025,.025,.014,mat((196,188,168),.6),0,.004)
    n=len(S.objects);box(0,0,.87,.2,.2,.07,pr,bev=.02);box(0,.02,.93,.24,.06,.045,pr,bev=.018);cyl((0,-.045,.905),(0,-.045,.915),.052,cr,20)
    for i in range(9):a=i*.6;cyl((.032*math.cos(a),-.045+.032*math.sin(a),.915),(.032*math.cos(a),-.045+.032*math.sin(a),.917),.007,pr,8)
    gira(n,1.18,1.24,-14);fio([(1.07,1.3,.87),(.98,1.4,.845),(1.02,1.62,.845)],.008)
    cyl((.12,1.02,.858),(.31,1.06,.858),.021,pr,14);cyl((.31,1.06,.858),(.37,1.073,.858),.023,pr,14,.036);cyl((-.05,1.05,.84),(.07,.99,.84),.004,mat((220,170,50),.5),6)
    cyl((-1.12,1.15,.835),(-1.12,1.15,.93),.038,mat((196,186,170),.35),18);cyl((-1.2,1.3,.835),(-1.2,1.3,.84),.1,mat((214,210,204),.3),24);box(-1.2,1.3,.86,.09,.06,.04,mat((150,104,60),.8),.5);cyl((-1.36,1.18,.835),(-1.36,1.18,.95),.033,mat((40,96,60),.25,.7),16);copo_caido(-1.33,1.03,.835,(206,60,50),1.9)
    # fios das telas até o teto, canaletas e um cano no canto
    for i,(x,z) in enumerate(((-.9,1.25),(-.62,1.6),(-.28,1.25))):fio([(x,1.8,z-.1),(x-.05,2.3,z-.22),(-1.56+i*.03,2.655,1.42),(-1.56+i*.03,2.665,2.2),(-1.56+i*.03,2.67,2.94)],.009,[(18,18,20),(34,34,44),(70,26,24)][i])
    for z in(1.55,2.05,2.6):box(-1.53,2.675,z,.13,.03,.03,cr)
    cano([(1.62,2.62,2.95),(1.62,2.62,0)],.04,mat((104,92,80),.5,.6),mat((86,88,94),.4,.7));box(.72,2.66,1.58,.13,.05,.17,mat((86,88,94),.4,.7));box(.72,2.63,1.6,.03,.02,.05,mat((190,40,34),.4));cano([(.72,2.67,1.66),(.72,2.67,2.95)],.012,st)
    for x in(-.57,.57):
        for z in(2.1,2.42,2.74):sph(x,2.638,z,.012,cr,n=8,k=5)
    for x,r,z,s in((-.86,.3,0,1),(-.3,.08,0,1),(-.62,.18,.44,.8)):
        box(x,1.6,1.04+z,.52*s,.4,.42*s,cz,r,.02);k0=len(S.objects)
        for a,b,c,d in((0,.185,.52,.05),(0,-.185,.52,.05),(-.235,0,.05,.34),(.235,0,.05,.34)):box(a*s,-.21,1.045+z+b*s,c*s,.03,d*s,cz,0,.008)
        for a in(.1,.14,.18):cyl((a*s,-.223,1.045+z-.187*s),(a*s,-.235,1.045+z-.187*s),.009,pr,10)
        box(-.2*s,-.227,1.045+z-.187*s,.012,.008,.012,mat((90,220,110),e=2.2),bev=0);gira(k0,x,1.6,math.degrees(r))
        n=Vector((math.sin(r),-math.cos(r)));k=TELA((-.21*s,0,-.16*s),(.21*s,0,-.16*s),(.21*s,0,.16*s),(-.21*s,0,.16*s),mat((70,120,150),.2,g=0,e=.9));k.location=(x+n.x*.206,1.6+n.y*.206,1.05+z);k.rotation_euler.z=r
    # ventilador
    fx,fy=.42,1.5;m2=mat((130,134,140),.3,.85);cyl((fx,fy,.835),(fx,fy,.87),.13,m2);cyl((fx,fy,.87),(fx,fy,1.12),.02,m2);cyl((fx,fy+.08,1.2),(fx,fy-.03,1.2),.05,m2)
    for r in(.08,.14,.19):
        for i in range(40): t0,t1=i*math.pi/20,(i+1)*math.pi/20;cyl((fx+r*math.cos(t0),fy-.11,1.2+r*math.sin(t0)),(fx+r*math.cos(t1),fy-.11,1.2+r*math.sin(t1)),.004,m2,5)
    for i in range(10): a=i*math.pi/5;cyl((fx,fy-.12,1.2),(fx+.19*math.cos(a),fy-.1,1.2+.19*math.sin(a)),.003,m2,5)
    cyl((.8,1.25,.835),(.8,1.25,.96),.045,mat((180,40,40),.3));box(.75,1.5,.85,.3,.4,.03,mat((190,180,160),.8),.4,0)
    for i in range(6): box(-.2+random.uniform(-.7,1.3),1.12+random.uniform(-.08,.15),.838+i*.001,.2,.28,.002,mat((206,196,172),.8),random.random()*3,0)
    for i,c in enumerate(((150,60,130),(230,170,50),(60,110,170))): sph(1.12+i*.17,1.5,.9,.07,mat(c,.4,g=.3));sph(1.12+i*.17,1.48,1.0,.05,mat(c,.4,g=.3))
    post('p4.png',(-1.12,2.69,1.75),.68,0,roll=-3);post('note.png',(1.02,2.69,1.8),.34,0,roll=5);post('p0.png',(1.38,2.69,1.62),.42,0,roll=-4);post('note.png',(-.55,2.69,1.75),.3,0,roll=4)
    bulb(0,1.2,2.95,.32,34);light('POINT',(-.6,1.15,1.3),3.2,(110,180,255),.2);light('POINT',(0,-1.9,2.4),7,(255,190,150),.4)
    SALA['portas']={('E' if q<0 else 'D'):dict(c=list(DOOR[q][0]),n=list(DOOR[q][1]),u=list(DOOR[q][2]),ang=DOOR[q][3],larg=DOOR[q][4],alt=DOOR[q][5]) for q in DOOR}
# ---- os fundos: o que tem atrás do vigia e o corredor de serviço
def cano(P,r,m,cinta=None):
    """cano que passa pelos pontos P, com joelho em cada curva e cinta de metal de tanto em tanto"""
    for a,b in zip(P,P[1:]):
        cyl(a,b,r,m,16)
        if cinta:
            A,B=Vector(a),Vector(b);d=(B-A).normalized();L=(B-A).length;s=.35
            while s<L:c=A+d*s;cyl(c-d*.025,c+d*.025,r*1.28,cinta,16);s+=1.15
    for p in P[1:-1]:sph(*p,r*1.22,m,n=16,k=10)
def registro(x,y,z,ang,r=.1):
    """volante vermelho de fechar a água, virado para -y"""
    n=len(S.objects);v=mat((150,30,26),.5);k=14
    for i in range(k):a,b=2*math.pi*i/k,2*math.pi*(i+1)/k;cyl((r*math.cos(a),-.1,z+r*math.sin(a)),(r*math.cos(b),-.1,z+r*math.sin(b)),.012,v,8)
    for i in range(3):a=i*math.pi/3;cyl((-r*math.cos(a),-.1,z-r*math.sin(a)),(r*math.cos(a),-.1,z+r*math.sin(a)),.008,v,6)
    cyl((0,0,z),(0,-.12,z),.018,mat((120,120,126)),10);gira(n,x,y,ang)
def quadro_luz(x,y,z,ang,lado=1):
    """quadro de energia na parede, virado para -y, com a porta aberta para um `lado` e fio solto"""
    n=len(S.objects);cx=mat((96,104,100),.5,.5);pr=mat((20,20,24));w,h=.62,.86;box(0,-.07,z,w,.14,h,cx)
    if lado:
        quad((-w/2+.03,-.142,z-h/2+.03),(w/2-.03,-.142,z-h/2+.03),(w/2-.03,-.142,z+h/2-.03),(-w/2+.03,-.142,z+h/2-.03),pr)
        for l in range(4):
            box(0,-.146,z+.29-l*.17,.5,.012,.03,mat((130,130,134)),bev=0)
            for i in range(6):box(-.2+i*.08,-.155,z+.23-l*.17,.055,.03,.085,mat((44,44,48) if (i*l+i)%5 else (150,44,36)),bev=.004);box(-.2+i*.08,-.175,z+(.245 if (i+l)%4 else .215)-l*.17,.022,.02,.028,mat((206,200,186)),bev=0)
        o=box(0,0,0,w,.02,h,cx);o.location=(lado*(w/2+.24),-.34,z);o.rotation_euler.z=-lado*.9
        for i,c in enumerate(((160,36,32),(190,160,40),(40,70,150))):cano([(-.12+i*.11,-.16,z-h/2+.05),(-.14+i*.13,-.24,z-h/2-.10),(-.1+i*.10,-.2,z-h/2-.26-.05*i)],.007,mat(c))
        sph(.24,-.165,z+.37,.016,mat((255,70,40),e=6),n=10,k=6)
    cyl((0,-.06,z+h/2),(0,-.06,z+h/2+.9),.022,mat((96,98,104)),10);gira(n,x,y,ang)
def balde(x,y,ang=0):
    """balde amarelo de rodinha com o esfregão dentro"""
    n=len(S.objects);am=mat((196,150,40),.5);pr=mat((26,26,30));box(0,0,.27,.34,.5,.36,am,bev=.05);box(0,0,.455,.28,.44,.012,mat((34,36,34)),bev=0);box(0,.12,.53,.33,.2,.16,am,bev=.03)
    for a in(-.14,.14):
        for b in(-.2,.2):cyl((a-.02,b,.05),(a+.02,b,.05),.05,pr,12)
    cyl((0,-.08,.3),(.1,.62,1.62),.016,mat((150,110,70)),8);cyl((0,-.09,.28),(.012,-.0,.5),.07,mat((150,142,124)),12,.03);gira(n,x,y,ang)
def cadeira(x,y,z,rz,m=None):
    """cadeira de festa do salão"""
    n=len(S.objects);v=mat((150,40,40),.45);f=mat((120,120,126),.3,.9);box(0,0,.42,.38,.36,.04,v);box(0,.17,.66,.38,.03,.46,v)
    for a in(-.15,.15):
        for b in(-.14,.14):cyl((a,b,0),(a,b,.4),.013,f,8)
    poe(n,Matrix.Translation((x,y,z))@Matrix.Rotation(rz,4,'Z')@(m or Matrix()))
def poe(n,m):
    """move, gira ou tomba tudo o que foi criado depois do objeto n"""
    for o in list(S.objects)[n:]:
        if o.type=='MESH':o.matrix_world=m@o.matrix_basis
def armario(x,y,ang,gav,aberta=-1,c=(82,92,84)):
    """arquivo de aço, com `gav` gavetas, virado para -y"""
    n=len(S.objects);m=mat(c,.5,.4);pr=mat((26,26,30));h=gav*.33+.04;box(0,0,h/2,.5,.6,h,m)
    for i in range(gav):
        z=.19+i*.33;d=.26 if i==aberta else 0;box(0,-.31-d/2,z,.46,.03+d,.3,m);box(0,-.335-d,z+.07,.14,.03,.02,mat((150,150,156)));box(0,-.329-d,z-.02,.13,.008,.06,mat((206,196,172)),bev=0)
        if d:
            for k in range(6):box(random.uniform(-.02,.02),-.34-d+.05+k*.04,z+.15,.4,.006,.1+random.uniform(0,.05),mat((190,164,110) if k%3 else (206,196,176)),bev=0)
    gira(n,x,y,ang);return h
def corneta(x,y,z,ang,tomba=.2):
    """alto-falante de corneta, virado para -y"""
    n=len(S.objects);m=mat((128,132,124),.5,.4);cyl((0,-.02,0),(0,-.16,0),.07,m,20);cyl((0,-.14,0),(0,-.4,0),.05,m,28,.2);cyl((0,-.40,0),(0,-.42,0),.2,m,28,.212);cyl((0,-.402,0),(0,-.425,0),.186,mat((14,14,16)),28);cyl((0,-.2,0),(0,-.41,0),.045,m,16,.03);poe(n,Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(ang),4,'Z')@Matrix.Rotation(tomba,4,'X'))
    box(x,y,z,.1,.12,.16,mat((60,62,66)),math.radians(ang))
def caixa_de_som(x,y,z,ang):
    """a caixa que toca música nas salas: grade, medidor aceso, botões e microfone"""
    n=len(S.objects);m=mat((104,108,92),.5,.4);pr=mat((18,18,20));cr=mat((150,150,156));box(0,-.09,z,.62,.18,.78,m,bev=.02);quad((-.25,-.182,z+.02),(.02,-.182,z+.02),(.02,-.182,z+.33),(-.25,-.182,z+.33),pr)
    for i in range(9):box(-.115,-.186,z+.045+i*.034,.27,.012,.012,m,bev=0)
    box(.17,-.185,z+.25,.2,.02,.14,pr);quad((.09,-.198,z+.20),(.25,-.198,z+.20),(.25,-.198,z+.30),(.09,-.198,z+.30),mat((255,176,80),e=1.6));o=box(.18,-.202,z+.24,.005,.004,.085,pr,bev=0);o.rotation_euler.y=.5
    for i in range(3):cyl((.10+i*.07,-.18,z+.10),(.10+i*.07,-.215,z+.10),.022,cr,14)
    for l in range(2):
        for i in range(6):c=(i*3+l*5)%7;box(-.23+i*.092,-.19,z-.09-l*.12,.05,.03,.05,mat([(190,180,150),(60,58,56)][c>1]));sph(-.23+i*.092,-.185,z-.045-l*.12,.010,mat((255,60,30),e=5) if c==2 else mat((60,16,14)),n=8,k=5)
    box(0,-.19,z-.31,.5,.012,.07,mat((206,196,172)),bev=0);cano([(.36,-.1,z-.36),(.39,-.26,z-.30),(.33,-.36,z-.06)],.009,cr);sph(.33,-.37,z-.03,.035,pr,1.3,14,8)
    for i in range(3):cano([(-.2+i*.13,-.06,z+.39),(-.2+i*.13,-.05,z+.62),(-.26+i*.16,-.05,2.95)],.011,pr)
    gira(n,x,y,ang)
def escr_tras():
    """o que o vigia vê quando se vira: a parede de trás, com uma vidraça que dá para o corredor dos fundos. A frente entra só para tapar e iluminar"""
    escr()
    for o in S.objects:
        if o.type=='MESH':o['fora']=1
    LUZ.clear();SALA.clear();random.seed(31);cam((0,-1.75,1.6),(0,-6.1,1.28),92,1920,900)
    t='papel.webp';Z=2.95;F=-4.2;C=3.1;P=(4.241,-.794);st=mat((86,88,94),.4,.7);cr=mat((150,150,156));pr=mat((20,20,24));md=mat((92,56,38),.45);L=math.dist(P,(C,F))
    piso(-5,F,5,-3,'ladrilho_escritorio.webp');forro(-5,F,5,-3,Z);wallq(P,(C,F),0,Z,t,.72);wallq((-C,F),(-P[0],P[1]),0,Z,t,.33-L/6);u0=.72+L/6
    J,z0,z1,E=1.3,.75,2.35,.16;U=lambda x:u0+(C-x)/6
    for a,b,q,w in((C,J,0,Z),(-J,-C,0,Z),(J,-J,0,z0),(J,-J,z1,Z)):wallq((a,F),(b,F),q,w,t,U(a));wallq((b,F-E),(a,F-E),q,w,'tijolo.png')
    # moldura de ferro com parafuso, e o peitoril de madeira
    for q in(-1,1):box(q*(J+.045),F+.0,(z0+z1)/2,.12,.12,z1-z0+.2,st);quad((q*J,F,z0),(q*J,F-E,z0),(q*J,F-E,z1),(q*J,F,z1),st)
    box(0,F,z1+.045,2*J+.2,.12,.12,st);quad((-J,F,z1),(J,F,z1),(J,F-E,z1),(-J,F-E,z1),st);box(0,F,z0-.02,2*J+.34,.34,.05,md);box(0,F+.03,z0-.09,2*J+.2,.05,.1,md)
    for q in(-1,1):
        for i in range(5):sph(q*(J+.055),F+.06,z0+.12+i*.34,.013,cr,n=8,k=5)
    for i in range(8):sph(-1.2+i*.343,F+.06,z1+.055,.013,cr,n=8,k=5)
    # no peitoril: caneca, lanterna, pilha e uma mosca de costas
    cyl((1.12,F+.09,z0+.006),(1.12,F+.09,z0+.105),.042,mat((196,186,170)),18);cyl((-1.17,F+.1,z0+.04),(-.98,F+.07,z0+.04),.026,pr,14);cyl((-.98,F+.07,z0+.04),(-.92,F+.06,z0+.04),.028,pr,14,.042)
    # arquivos de aço, rádio, papéis e o quadro de recados em cima
    h=armario(1.80,F+.31,180,4,2);h2=armario(2.36,F+.31,180,3,c=(92,84,72))
    box(1.72,F+.27,h+.09,.26,.16,.18,mat((58,44,36)));cyl((1.67,F+.355,h+.09),(1.67,F+.36,h+.09),.055,pr,16);box(1.80,F+.355,h+.12,.07,.01,.05,mat((255,150,70),e=1.2),bev=0);cyl((1.61,F+.27,h+.18),(1.5,F+.24,h+.46),.004,cr,6)
    for i in range(9):box(2.36+random.uniform(-.015,.015),F+.3,h2+.012+i*.018,.3,.22,.017,mat((206,196,172) if i%3 else (150,60,50)),random.uniform(-.08,.08),.002)
    cyl((2.2,F+.42,h2),(2.2,F+.42,h2+.1),.045,mat((180,40,40)),16)
    post('cortica.png',(2.1,F+.03,1.94),1.02,180)
    for a,b,c,d in((2.1,1.94+.385,1.1,.045),(2.1,1.94-.385,1.1,.045),(2.1-.53,1.94,.045,.8),(2.1+.53,1.94,.045,.8)):box(a,F+.03,b,c,.05,d,md)
    # a caixa de som, a corneta e o calendário
    caixa_de_som(-1.83,F,1.45,180);corneta(-1.76,F+.04,2.42,180-12);letreiro('SOM DAS SALAS',(-1.83,F+.10,2.02),.66,180,(250,214,140));post('calendario.png',(-2.52,F+.02,1.74),.42,180,roll=3)
    # canto direito: cabide com a farda, e o bebedouro. Canto esquerdo: cartaz, extintor e vassoura
    w=math.degrees(math.atan2(F-P[1],C-P[0]))
    n=len(S.objects);box(0,-.03,1.86,.7,.04,.1,md)
    for q in(-.24,0,.24):cyl((q,-.04,1.86),(q,-.13,1.9),.012,cr,8)
    fa=mat((44,52,78),.8);o=sph(0,0,0,.2,fa,1.0);o.location=(-.24,-.15,1.42);o.scale=(1.05,.5,2.0)
    for q in(-1,1):cyl((-.24+q*.17,-.15,1.68),(-.24+q*.25,-.13,1.02),.062,fa,14,.05)
    box(-.24,-.245,1.5,.012,.02,.5,mat((150,130,70)),bev=0);box(-.15,-.245,1.55,.07,.01,.08,mat((190,160,70)));o=sph(.24,-.14,1.90,.12,fa,.6);o=sph(0,0,0,.12,pr,.12);o.location=(.24,-.24,1.87);gira(n,-3.33,-3.52,-w)
    n=len(S.objects);br=mat((196,190,176));box(0,-.2,.5,.34,.34,1.0,br,bev=.03);cyl((0,-.2,1.0),(0,-.2,1.06),.09,br,18);cyl((0,-.2,1.05),(0,-.2,1.42),.145,mat((70,120,160)),24);box(0,-.375,.78,.2,.03,.16,pr);sph(-.05,-.4,.82,.02,mat((40,90,190)),n=8,k=6);sph(.05,-.4,.82,.02,mat((190,40,40)),n=8,k=6);gira(n,-3.63,-2.6,-w)
    post('p1.png',(3.37,-3.31,1.75),.72,w,roll=-4)
    n=len(S.objects);cyl((0,-.1,.62),(0,-.1,1.02),.075,mat((170,30,28)),20);cyl((0,-.1,1.02),(0,-.1,1.1),.03,pr,10);box(0,-.1,1.12,.1,.05,.03,pr);gira(n,3.73,-2.33,w)
    # a passagem do outro lado do vidro
    G=-7.0;K=3.8;tj='tijolo.png';co=mat(tex='concreto.png');fe=mat((104,92,80),.5,.6);ve=mat((64,78,70),.6);wallq((K,G),(-K,G),0,2.75,tj,.35);wallq((K,F-E),(K,G),0,2.75,tj);wallq((-K,G),(-K,F-E),0,2.75,tj)
    quad((-K,G,.001),(K,G,.001),(K,F-E,.001),(-K,F-E,.001),co,((0,0),(1.9,0),(1.9,.66),(0,.66)));ceil(-K,G,K,F-E,2.75)
    cano([(K,G+.16,2.42),(-K,G+.16,2.42)],.085,mat((150,142,126),.8),fe);cano([(K,G+.1,2.2),(-1.05,G+.1,2.2),(-1.05,G+.1,0)],.04,fe,st);cano([(K,G+.08,2.08),(-K,G+.08,2.08)],.022,mat((110,60,44)),st);cano([(1.95,G+.1,2.75),(1.95,G+.1,0)],.055,ve,st);registro(1.95,G+.06,1.25,180,.13)
    for x in(-2.4,-.8,.8,2.4):cano([(x,G,2.62),(x,F-E,2.62)],.03,fe)
    post('p5.png',(.98,G+.02,1.52),.82,180,roll=5);post('p3.png',(-.2,G+.02,1.35),.62,180,roll=-9);quadro_luz(-1.72,G,1.5,180);post('tensao.png',(-1.72,G+.02,2.28-.36+.12),.2,180)
    for x,y,z,l,a,r in((1.35,-6.55,0,.62,.52,.2),(1.42,-6.6,.52,.45,.36,-.3),(-.55,-6.7,0,.5,.4,.12),(2.2,-6.3,0,.6,.7,-.2)):caixa(x,y,z,l,a,r,(104,74,48))
    cadeira(-1.35,-6.2,.0,2.4);cadeira(.35,-6.35,.19,.6,Matrix.Rotation(1.5,4,'X'));balde(-2.05,-6.3,200)
    for i in range(16):box(random.uniform(-2.2,2.2),random.uniform(-6.9,-5.2),.01+i*.001,random.uniform(.06,.24),random.uniform(.05,.2),random.uniform(.004,.05),mat([(110,60,46),(150,142,124),(84,80,76)][i%3]),random.random()*3,.004)
    o=box(-.75,-6.86,1.0,.16,.03,2.1,md);o.rotation_euler=(-.05,.12,0)
    bulb(1.25,-5.9,2.75,.42,3.4,(255,176,96));light('POINT',(1.9,F+.55,1.95),3.2,(255,206,140),.12)
    # luminária de parede em cima do vidro, e um pouco de claro geral para se ver o papel de parede
    box(0,F+.12,2.63,.5,.2,.05,pr);box(0,F+.12,2.60,.42,.13,.03,mat((255,206,140),e=2.5),bev=0);light('AREA',(0,F+.14,2.57),5,(255,206,140),.12,(0,F+.02,1.0),sizey=.4,boneco=False);light('SPOT',(0,-1.6,2.75),52,(255,196,140),.3,(0,F,1.5),120,boneco=False)
    EXTRA['luzV']=((.1,-6.05,1.5),52,(196,214,190),.12)
def corredor_f():
    """corredor dos fundos: passa atrás do escritório, da oficina até a vidraça. Tijolo, canos e tudo que quebrou nas festas"""
    cam((.92,-3.95,2.36),(-.40,1.6,.74),66,roll=3);random.seed(23)
    X,A,B,H=1.45,-5.0,6.2,2.75;tj='tijolo.png';st=mat((86,88,94),.4,.7);fe=mat((104,92,80),.5,.6);ve=mat((64,78,70),.6);pr=mat((20,20,24));md=mat((92,62,42),.8);cr=mat((150,150,156))
    quad((-X,A,.001),(X,A,.001),(X,B,.001),(-X,B,.001),mat(tex='concreto.png'),((0,0),(X/2,0),(X/2,(B-A)/4),(0,(B-A)/4)));ceil(-X,A,X,B,H);wallq((X,B),(X,A),0,H,tj,.2);wallq((X,A),(-X,A),0,H,tj)
    parede((-X,B),(X,B),H,.1,tj,vaos=((.62,1.92,2.15),));letreiro('OFICINA',(-.18,B-.07,2.43),1.0,0,(250,214,140));light('POINT',(-.1,B+.75,1.5),24,(255,170,100),.15)
    # a porta da oficina, arrombada, pendurada numa dobradiça
    o=box(0,0,0,1.18,.05,2.05,mat((70,46,38)));o.location=(.84,B-.46,1.03);o.rotation_euler=(.05,.09,-1.15)
    # a vidraça do escritório vista de fora, com a luz lá dentro
    a,b,z0,z1=.25,2.85,.75,2.35
    for p,q,u,w in((A,a,0,H),(b,B,0,H),(a,b,0,z0),(a,b,z1,H)):wallq((-X,p),(-X,q),u,w,tj,.45+(p-A)/6)
    for y in(a-.05,b+.05):box(-X+.02,y,(z0+z1)/2,.1,.12,z1-z0+.22,st)
    for z in(z0-.05,z1+.05):box(-X+.02,(a+b)/2,z,.1,b-a+.2,.12,st)
    D=-4.6;f0,f1=-1.2,4.3;wallq((D,f0),(D,f1),0,2.95,'wall.png');wallq((D,f1),(-X-.16,f1),0,2.95,'wall.png');wallq((-X-.16,f0),(D,f0),0,2.95,'wall.png');quad((D,f0,0),(-X,f0,0),(-X,f1,0),(D,f1,0),mat((60,46,44)));ceil(D,f0,-X-.16,f1,2.95)
    for y in(a,b):quad((-X,y,z0),(-X-.16,y,z0),(-X-.16,y,z1),(-X,y,z1),st)
    for z in(z0,z1):quad((-X,a,z),(-X,b,z),(-X-.16,b,z),(-X-.16,a,z),st)
    post('p4.png',(D+.02,2.6,1.75),.7,90);post('note.png',(D+.02,1.2,1.8),.34,90,roll=5);cyl((-3.1,1.55,2.95),(-3.1,1.55,2.62),.008,pr,6);cyl((-3.1,1.55,2.64),(-3.1,1.55,2.5),.05,mat((60,66,60)),20,.22);sph(-3.1,1.55,2.5,.05,mat((255,206,140),e=9));light('POINT',(-3.0,1.55,2.35),150,(255,200,130),.1);light('POINT',(-4.1,1.6,1.2),16,(110,180,255),.2,boneco=False)
    # a cadeira do vigia, de costas para o vidro
    box(-2.35,1.55,.98,.09,.5,.62,pr,.12,.04);cyl((-2.4,1.55,.4),(-2.4,1.55,.8),.03,cr,10);box(-2.6,1.55,.5,.5,.5,.09,pr,.12,.03)
    # canos no teto e nas paredes
    cano([(-X+.16,A,H-.16),(-X+.16,B,H-.16)],.09,mat((150,142,126),.8),fe);cano([(-X+.36,A,H-.1),(-X+.36,3.6,H-.1),(X,3.6,H-.1)],.045,fe,st);cano([(X,-1.7,2.1),(X-.12,-1.7,2.1),(X-.12,B,2.1)],.05,ve,st);cano([(X,-1.2,1.96),(X-.07,-1.2,1.96),(X-.07,B,1.96)],.024,mat((110,60,44)),st)
    cano([(-X+.1,3.35,H-.16),(-X+.1,3.35,0)],.06,ve,st);registro(-X+.05,3.35,1.2,90,.12);cano([(-X+.08,-.02,0),(-X+.08,-.02,H)],.03,fe,st)
    for y in(-2.2,.4,3.0,5.4):box(0,y,H-.05,2*X,.1,.1,mat((58,54,56)))
    quadro_luz(-X,-.75,1.55,90,-1);post('tensao.png',(-X+.02,-1.32,1.62),.24,90,roll=4);post('note.png',(-X+.02,-1.85,1.6),.3,90,roll=-5);post('p5.png',(X-.02,1.35,1.42),.8,-90,roll=5)
    # o que quebrou nas festas, encostado na parede da direita
    n=len(S.objects);k=len(LUZ);fliper(0,0,0,(40,70,150),(0,0,0),'.##./####/#..#');poe(n,Matrix.Translation((.98,3.95,.0))@Matrix.Rotation(math.radians(-72),4,'Z')@Matrix.Rotation(.10,4,'Y'))
    n=len(S.objects);fliper(0,0,0,(150,34,48),(0,0,0),'#..#/.##./.##./#..#');poe(n,Matrix.Translation((.86,2.62,.36))@Matrix.Rotation(math.radians(-100),4,'Z')@Matrix.Rotation(-1.22,4,'X'))
    for x,y,z,l,a_,r in((1.08,.55,0,.6,.5,.15),(1.12,.6,.5,.44,.36,-.25),(1.12,5.2,0,.6,.55,.1),(1.1,5.15,.55,.5,.4,.4),(-1.1,4.6,0,.55,.5,-.2),(-1.05,5.4,0,.62,.6,.1),(-1.1,5.35,.6,.42,.34,.3)):caixa(x,y,z,l,a_,r,(112,80,52))
    for i in range(3):cadeira(1.12,-.42,i*.13,1.5+.1*i)
    n=len(S.objects);am=mat((206,160,60),.6);v=[]
    for i in range(10):a_=math.pi/2+i*math.pi/5;r=.46 if i%2==0 else .2;v.append((r*math.cos(a_),r*math.sin(a_)))
    mesh([(x,-.03,y) for x,y in v]+[(x,.03,y) for x,y in v],[tuple(range(10)),tuple(range(10,20))[::-1]]+[(i,(i+1)%10,10+(i+1)%10,10+i) for i in range(10)],am);poe(n,Matrix.Translation((-1.22,4.05,.44))@Matrix.Rotation(math.radians(82),4,'Z')@Matrix.Rotation(.18,4,'X'))
    letreiro('PLAYGROUND',(1.36,-1.55,.42),1.3,-96,(255,206,90))
    # uma casca de cabeça e um braço, em cima e em volta das caixas
    cl=mat((196,186,176),.45);sph(1.1,.6,1.06,.2,cl)
    for q in(-1,1):sph(.925,.6+q*.08,1.10,.045,pr,n=12,k=8);cyl((1.1,.6+q*.12,1.2),(1.1,.6+q*.2,1.46),.045,cl,12,.02)
    cyl((.55,3.35,.06),(.42,2.95,.06),.055,cl,14);sph(.4,2.92,.06,.065,cr,n=12,k=8);cyl((.4,2.9,.06),(.62,2.68,.06),.045,cl,14)
    balde(-1.02,-1.45,24)
    # ralo no meio, poça e os riscos de garra de quem se arrasta por aqui
    for i in range(22):box(-.05,A+.6+i*.5,.004,.16,.4,.004,mat((14,14,16)),bev=0)
    for j in range(5):
        P=[(-.42+j*.085+.16*math.sin(i*.55+j*.12),5.9-i*.42) for i in range(14)]
        for i in range(13):
            if (i*7+j*3)%5:(xa,ya),(xb,yb)=P[i],P[i+1];g=.011;quad((xa-g,ya,.006),(xa+g,ya,.006),(xb+g*.6,yb,.006),(xb-g*.6,yb,.006),mat((190,184,172) if j%2 else (22,20,20)))
    for i in range(11):box(random.uniform(-1.0,.6),random.uniform(-1.2,5.4),.02+i*.001,.06,random.uniform(.22,.38),.006,mat((112,86,64),.8),random.random()*3,0)
    for i in range(12):box(random.uniform(-1.2,1.2),random.uniform(-2.2,5.6),.008+i*.001,random.uniform(.05,.2),random.uniform(.05,.26),.004+.03*(i%3==0),mat((176,166,146) if i%3 else (110,60,46),.8),random.random()*3,.002)
    bulb(.12,4.5,H-.1,.34,115,(255,190,116));light('POINT',(.25,-3.3,2.5),34,(150,165,240),.3)
    # luz de emergência em cima do quadro
    box(-X+.06,-1.32,2.16,.12,.16,.1,mat((60,62,66)));sph(-X+.14,-1.32,2.16,.055,mat((120,10,6),e=9),n=14,k=8);light('POINT',(-X+.3,-1.32,2.1),15,(255,64,40),.05)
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
def pelucia(x,y,z,ang,c,orelha=0):
    """bicho de pelúcia sentado, com a cabeça caída"""
    n=len(S.objects);m=mat(c,.95);e=mat((16,14,18),.3);cl=mat(tuple(min(255,int(v*1.3+18)) for v in c),.95)
    sph(0,0,.17,.15,m,1.15);sph(0,-.11,.17,.09,cl,1.2);sph(.03,-.03,.42,.13,m,.95);sph(.03,-.14,.39,.055,cl,.8)
    for q in(-1,1):
        sph(.03+q*.05,-.145,.45,.018,e);cyl((q*.13,-.02,.26),(q*.2,-.12,.1),.045,m,12);cyl((q*.07,-.08,.06),(q*.1,-.26,.05),.055,m,12)
        if orelha:cyl((.03+q*.05,0,.52),(.03+q*.09,.02,.74),.035,m,12)
        else:sph(.03+q*.1,0,.53,.045,m)
    gira(n,x,y,ang)
    for o in list(S.objects)[n:]:o.location.z+=z
def festas():
    """sala de aniversário: mesa posta para uma festa que ninguém veio buscar"""
    cam((-3.15,-2.35,2.5),(.75,.75,.72),76,roll=2)
    X,Y,Z=3.7,2.9,3.0;floor(-X,-2.8,X,Y,.42,(168,150,140),(52,26,40));wallq((-X,-2.8),(-X,Y),0,Z);ceil(-X,-2.8,X,Y,Z);wallq((X,-2.8),(-X,-2.8),0,Z,flipu=.4)
    parede((-X,Y),(X,Y),Z,vaos=((.7,2.0,2.3),));parede((X,Y),(X,-2.8),Z,.3,vaos=((3.4,4.8,2.3),))
    letreiro('FELIZ ANIVERSÁRIO',(.55,Y-.07,2.08),2.7,0,(250,206,90));post('p1.png',(2.95,Y-.05,1.5),.8,0,roll=4);post('p3.png',(X-.06,.9,1.65),.85,-90,roll=-3)
    cs=[(196,44,48),(46,90,170),(220,170,50),(120,60,160),(60,150,90)]
    # mesa comprida, com bolo, pratos e chapéus
    to=mat((206,190,176),.6);pn=mat((132,40,58),.75);box(.7,.55,.75,3.4,.95,.05,to);box(.7,.55,.58,3.42,.97,.3,pn)
    for x in(-.7,2.1):
        for y in(.2,.9):cyl((x,y,0),(x,y,.6),.04,mat((90,90,96),.3,.8),10)
    cr=mat((226,206,196),.6);ro=mat((186,84,110),.6);cyl((.7,.55,.775),(.7,.55,.79),.36,mat((150,150,156),.3),28);cyl((.7,.55,.79),(.7,.55,1.0),.29,cr,32);cyl((.7,.55,1.0),(.7,.55,1.17),.19,ro,32)
    for i in range(16):a=i*math.pi/8;sph(.7+.27*math.cos(a),.55+.27*math.sin(a),1.0,.035,ro,.8,10,6)
    for i in range(6):
        a=i*math.pi/3;p=(.7+.12*math.cos(a),.55+.12*math.sin(a));cyl((*p,1.17),(*p,1.28),.011,mat(cs[i%5]),8)
        if i in(1,4):sph(*p,1.31,.016,mat((255,190,90),e=26),1.9,10,6)
    light('POINT',(.7,.5,1.42),16,(255,170,80),.05)
    cd=mat((150,40,40),.45);pr=mat((214,210,204),.4);pe=mat((110,110,116),.3,.9);ti=0
    for q in(-1,1):
        for i in range(4):
            x=-.6+i*.87;y=.55+q*.3;cyl((x,y,.775),(x,y,.787),.105,pr,20)
            if (i+q)%3:cyl((x+.16,y,.775),(x+.16,y,1.02),.08,mat(cs[ti%5],.5),20,.004)
            ti+=1;r=random.uniform(-.2,.2);y=.55+q*.82;cai=q<0 and i==1
            if cai:box(x-.1,-.75,.2,.4,.42,.04,cd,.7);o=box(x-.35,-.9,.22,.38,.03,.46,cd,.7);o.rotation_euler.x=1.2;continue
            box(x,y,.42,.38,.36,.04,cd,r);box(x,y+q*.17,.66,.38,.03,.46,cd,r)
            for a in(-.15,.15):
                for b in(-.13,.13):cyl((x+a,y+b,0),(x+a,y+b,.4),.012,pe,8)
    # os convidados que ficaram
    pelucia(-.6,1.35,.44,0,(120,92,70));pelucia(1.14,1.35,.44,8,(150,120,140),1);pelucia(2.01,1.35,.44,-14,(84,96,120));pelucia(2.75,-1.6,0,-60,(140,108,64),1)
    # pinhata de estrela, aberta, balançando em cima da mesa
    px,py,pz=2.2,-.55,2.05;cyl((px,py,Z),(px,py,pz+.3),.007,mat((160,150,130)),6);sph(px,py,pz,.2,mat((190,70,120),.8))
    for i in range(6):
        a=i*math.pi/3+.3;c=mat(cs[i%5],.8);cyl((px+.15*math.cos(a),py,pz+.15*math.sin(a)),(px+.45*math.cos(a),py,pz+.45*math.sin(a)),.12,c,16,.01)
    for i in range(16):box(px+random.uniform(-.6,.6),py+random.uniform(-.5,.5),.015,.05,.035,.025,mat(cs[i%5],.6),random.random()*3,0)
    # bandeirinhas de um canto ao outro
    for k,(a,b) in enumerate((((-X,.6),(X,1.9)),((-1.6,Y),(X,-1.2)))):
        for i in range(17):
            t=(i+.5)/17;x=a[0]+(b[0]-a[0])*t;y=a[1]+(b[1]-a[1])*t;z=2.93-.3*4*t*(1-t);h=math.atan2(b[1]-a[1],b[0]-a[0]);u=(math.cos(h)*.1,math.sin(h)*.1);mesh([(x-u[0],y-u[1],z),(x+u[0],y+u[1],z),(x,y,z-.24)],[(0,1,2)],mat(cs[(i+k)%5],.8))
    # presentes no canto, balões e papel picado
    for g in((3.1,2.3,0,.6,(170,60,50),(230,190,80),.3),(2.45,2.45,0,.42,(60,70,150),(220,220,230),-.2),(3.05,2.25,.6,.36,(60,140,90),(230,210,120),.7),(3.2,1.6,0,.34,(120,40,130),(220,190,90),.1)):gift(*g)
    balloons(-2.9,2.3,0,5);balloons(3.2,-2.2,0,4)
    for i in range(3):sph(-1.6+i*1.5,-1.4+.5*(i%2),.13,.14,mat(cs[i],.3),1.1)
    for i in range(70):box(random.uniform(-3,3.2),random.uniform(-2.2,2.6),.004,.045,.03,.003,mat(cs[i%5],.8),random.random()*3,0)
    bulb(.7,.6,Z,.55,48,(255,196,130));light('POINT',(-2.4,1.5,2.6),26,(150,150,240),.3);light('POINT',(2.7,-1.5,2.7),24,(230,110,170),.25)
ROOMS=dict(palco=palco,salao=salao,corredor_e=corredor(-1),corredor_d=corredor(1),festas=festas,oficina=oficina,duto=duto,estoque=estoque,sala_jogos=sala_jogos,playground=playground,cozinha=cozinha,escritorio=escr,escritorio_tras=escr_tras,corredor_f=corredor_f)
def limpa(obs):
    """aplica modificadores, acerta normais (planos olham para a câmera) e põe a cor nos vértices"""
    dg=bpy.context.evaluated_depsgraph_get();cam_=Vector(CAM['pos'])
    for o in obs: # no A da cor vai o quanto a peça brilha
        me=bpy.data.meshes.new_from_object(o.evaluated_get(dg));mt=o.data.materials[0];mw=o.matrix_world.copy();me.transform(mw);o.modifiers.clear();o.matrix_world=Matrix();o.data=me
        bm=bmesh.new();bm.from_mesh(me);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6)
        if 'certo' in o:pass
        elif all(e.is_manifold for e in bm.edges):bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        else:
            bm.normal_update()
            v=sum(((cam_-f.calc_center_median()).dot(f.normal)*f.calc_area() for f in bm.faces),0)
            if v<0:bmesh.ops.reverse_faces(bm,faces=bm.faces)
        bm.to_mesh(me);bm.free()
        if not me.uv_layers:me.uv_layers.new(name='UVMap')
        me.uv_layers[0].name='UVMap';a=me.color_attributes.new('Col','FLOAT_COLOR','CORNER');n=len(me.loops);c=np.ones((n,4),np.float32);c[:,:3]=mt['cor'];c[:,3]=mt['liso'];a.data.foreach_set('color',c.ravel())
        ty='tex_'+mt['tex'] if mt['tex'] else('emis' if mt['e'] else 'cor');o['mt']=ty
def sel(obs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]
if __name__=='__main__':
    a=sys.argv[1:];SPP=int(a[0]) if a else 160;TAM=int(a[1]) if len(a)>1 else 1024;W=a[2].split(',') if len(a)>2 else list(ROOMS)
    os.makedirs(os.path.join(AQUI,'saida'),exist_ok=True);jf=os.path.join(AQUI,'saida','salas.json');J=json.load(open(jf)) if os.path.exists(jf) else {}
    for rn in W:
        T0=time.time();reset();pinturas.faltam();ROOMS[rn]();base=[dict(l) for l in LUZ]
        if rn=='escritorio':pecas_escr()
        bpy.context.view_layer.update();obs=[o for o in S.objects if o.type=='MESH' and 'fora' not in o];limpa(obs)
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
        if rn=='escritorio' or EXTRA:
            for o in S.objects:
                if o.type=='LIGHT':o.data.energy=0
            S.world.node_tree.nodes['Background'].inputs[1].default_value=0
            for m in bpy.data.materials:
                if m.use_nodes:
                    b=next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
                    if b:b.inputs['Emission Strength'].default_value=0
            for n,(p,e,c,r) in EXTRA.items():k=light('POINT',p,e,c,r,boneco=False);assa(n);k.data.energy=0
            for q,n in((-1,'luzE'),(1,'luzD')) if rn=='escritorio' else():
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
            if o.type=='LIGHT' or 'fora' in o:bpy.data.objects.remove(o)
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
        if os.path.exists(jf):J=json.load(open(jf)) # outra sala pode ter terminado ao mesmo tempo
        J[rn]=dict(cam=dict(CAM),luzes=base,**SALA);json.dump(J,open(jf,'w'),indent=1)
        import shutil,glob;[shutil.copy(f,os.path.join(AQUI,'..','jogo','salas','texturas')) for f in glob.glob(TEX+'*.png')+glob.glob(TEX+'*.webp')]
        print('OK',rn,len(G.data.polygons),'faces',round(time.time()-T0),'s',flush=True)
