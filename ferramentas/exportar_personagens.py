"""Malha leve + texturas (cor, relevo, ORM) a partir da malha detalhada. Saída: jogo/personagens/modelos/<nome>.glb
uso: python exportar_personagens.py [nome,nome]   (lily, lola, cao, kiki, ed; coruja_a, coruja_b e coruja_c vêm de modelar_coruja.py)
     SAIDA=../arte/modelos python exportar_personagens.py coruja_b   (para guardar fora do jogo)"""
import bpy,sys,os,math,pickle,time,numpy as np;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from scipy.spatial import cKDTree
from materiais import MAT,material
from mathutils import Matrix,Euler,Vector
AQUI=os.path.dirname(os.path.abspath(__file__));OUT=os.environ.get('SAIDA') or os.path.join(AQUI,'..','jogo','personagens','modelos');os.makedirs(OUT,exist_ok=True)
ARQ=lambda n:os.path.join(AQUI,'saida',n+'.pkl');PX=.00252
TODOS=['lily','lola','cao','kiki','ed','coruja_a']
PAI=dict(quadril=None,tronco='quadril',pescoco='tronco',cabeca='pescoco',boca='cabeca')
for n in 'ED':PAI.update({'olho'+n:'cabeca','palp'+n:'cabeca','orelha'+n:'cabeca','orelha'+n+'2':'orelha'+n,'ombro'+n:'tronco','braco'+n:'tronco','antebraco'+n:'braco'+n,'mao'+n:'antebraco'+n,'coxa'+n:'quadril','canela'+n:'coxa'+n,'pe'+n:'canela'+n})
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
for n in 'ED':PAI.update({'sobr'+n:'cabeca','palp2'+n:'cabeca','boch'+n:'cabeca'})
PAI.update({f'olho{i}':'cabeca' for i in range(1,9)})
def piv(I,w):
    W=I['w'];ez=I['eye'];d=dict(quadril=(0,0,300),tronco=(0,0,340),pescoco=(0,2,535),cabeca=(0,6,ez-62));h={'boca':(0,18,-50)}
    for n,s in(('E',-1),('D',1)):
        h['olho'+n]=(s*25,I['oy'],0);h['palp'+n]=(s*25,I['oy'],0);h['orelha'+n]=(s*45,10,48);h['orelha'+n+'2']=(-60,10,113) if s<0 else (32,10,118)
        dob=w=='ed' and n=='D';sx=s*82*W+(s*4 if w=='ed' else 0)
        d['ombro'+n]=(sx-s*20,0,510);d['braco'+n]=(sx,0,510);d['antebraco'+n]=(sx+(30 if dob else s*20),0,398 if dob else 404);d['mao'+n]=(sx+(58 if dob else s*33),-4,304)
        x=s*51*W;d['coxa'+n]=(x,0,290);d['canela'+n]=(x,0,154);d['pe'+n]=(x,0,46)
    h.update(I.get('juntas',{}))
    return d,h,Matrix.Translation((0,0,ez))@Euler((0,math.radians(I['roll']),0)).to_matrix().to_4x4()@Matrix.Diagonal((I['hx'],1,1,1))
def sel(obs,at):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:o.select_set(True)
    bpy.context.view_layer.objects.active=at
def alisar(me,n=40):
    """tira o relevo sem encolher (Taubin); serve só para o recorte da textura sair em pedaços grandes"""
    nv=len(me.vertices);co=np.empty(nv*3,np.float32);me.vertices.foreach_get('co',co);co=co.reshape(-1,3);e=np.empty(len(me.edges)*2,np.int32);me.edges.foreach_get('vertices',e);e=e.reshape(-1,2)
    g=np.maximum(np.bincount(e.ravel(),minlength=nv),1)[:,None];x=co.astype(np.float64)
    for i in range(n*2):
        m=np.zeros_like(x);np.add.at(m,e[:,0],x[e[:,1]]);np.add.at(m,e[:,1],x[e[:,0]]);x+=(.55 if i%2==0 else -.57)*(m/g-x)
    me.vertices.foreach_set('co',x.astype(np.float32).ravel());me.update();nr=np.empty(nv*3,np.float32);me.vertices.foreach_get('normal',nr);return co,nr.reshape(-1,3)
def area(v,f):a,b,c=v[f[:,0]],v[f[:,1]],v[f[:,2]];return float(np.linalg.norm(np.cross(b-a,c-a),axis=1).sum()/2)
def carregar(w):
    """peças em volta de cada junta: [(junta, material, vértices, faces, cor+curvatura)] e a posição das juntas"""
    if w.startswith('coruja'):FT=pickle.load(open(ARQ(w),'rb'));return FT['partes'],{j:Vector(p) for j,p in FT['juntas'].items()},None
    P,I=pickle.load(open(ARQ(w),'rb'));d,h,H=piv(I,w);pos={j:Vector(p) for j,p in d.items()}|{j:H@Vector(p) for j,p in h.items()};S=[]
    for _,j,mt,v,f,c in P:
        if mt=='olho':S.append((j,mt,v,f,c));continue
        if j in h or j=='cabeca':v=(np.array(H)@np.c_[v,np.ones(len(v))].T).T[:,:3].astype(np.float32)
        S.append((j,mt,v-np.array(pos[j],np.float32),f,c))
    return S,pos,(H if 'juntas' in I and I['juntas'] else None)
def malha(v,f,c):
    me=bpy.data.meshes.new('a');me.vertices.add(len(v));me.vertices.foreach_set('co',v.ravel());me.loops.add(len(f)*3);me.loops.foreach_set('vertex_index',f[:,::-1].ravel());me.polygons.add(len(f));me.polygons.foreach_set('loop_start',np.arange(0,len(f)*3,3));me.polygons.foreach_set('use_smooth',np.ones(len(f),bool));me.update(calc_edges=True)
    a=me.color_attributes.new('Col','FLOAT_COLOR','POINT');a.data.foreach_set('color',np.c_[lin(c[:,:3]),c[:,3]].astype(np.float32).ravel());return me
def leve(j,mt,v,f,COR):
    """quantos triângulos a peça merece no jogo: pela área, com mais capricho no rosto"""
    a=area(v,f)
    if COR and mt=='pano' and len(f)>60000:return dict(cabeca=13000,tronco=13000,braco=3200,antebraco=2600,coxa=3200).get(j.rstrip('ED'),3000)
    if COR and mt=='pelo':return 3200
    if COR:return max(260,min(1900,len(f)*.012))
    if mt=='dente':return 1700
    if j in('cabeca','boca') or j.startswith(('palp','orelha','sobr','boch')):return max(520,min(12000,a/8))
    return max(200,min(6500,a/(21 if mt!='metal' else 16)))
def emite(attr):
    m=bpy.data.materials.new(attr);m.use_nodes=True;t=m.node_tree;t.nodes.clear();a=t.nodes.new('ShaderNodeAttribute');a.attribute_name=attr;e=t.nodes.new('ShaderNodeEmission');o=t.nodes.new('ShaderNodeOutputMaterial');t.links.new(a.outputs['Color'],e.inputs[0]);t.links.new(e.outputs[0],o.inputs[0]);return m
def imagem(nome,tam,fl=False,cor=False):
    I=bpy.data.images.new(nome,tam,tam,alpha=False,float_buffer=fl);I.colorspace_settings.name='sRGB' if cor else 'Non-Color';return I
def px(I):
    a=np.empty(I.size[0]*I.size[1]*4,np.float32);I.pixels.foreach_get(a);return a.reshape(I.size[1],I.size[0],4)
def transferir(P,N,ID,altas,tam):
    """para cada ponto da textura, a média dos vértices detalhados mais próximos que olham para o mesmo lado.
    Sem raios: parede fina, dobra ou dente encostado não deixam manchas"""
    cor=np.zeros((tam*tam,4),np.float32);nor=np.zeros((tam*tam,3),np.float32);cor[:]=(.5,.5,.5,.5);ID=np.rint(ID.ravel()).astype(int);P=P.reshape(-1,3);N=N.reshape(-1,3)*2-1
    ordem=np.argsort(ID,kind='stable');lim=np.searchsorted(ID[ordem],np.arange(len(altas)+2))
    for i,(v,n,c) in enumerate(altas):
        q=ordem[lim[i+1]:lim[i+2]]
        if not len(q):continue
        d,k=cKDTree(v).query(P[q],k=min(8,len(v)),workers=-1);nn=n[k];al=np.clip((nn*N[q][:,None]).sum(2),0,1);h=np.maximum(d[:,:1],.35);p=(al**2+1e-5)*np.exp(-(d/h)**2*.7)+1e-9;p/=p.sum(1,keepdims=True)
        cor[q]=(c[k]*p[...,None]).sum(1);m=(nn*p[...,None]).sum(1);nor[q]=m/np.maximum(np.linalg.norm(m,axis=1,keepdims=True),1e-6)
    return cor,nor
def passo(a,b,x):q=np.clip((x-a)/(b-a),0,1);return q*q*(3-2*q)
def caretas(o,j,H,pj,w):
    """formas do focinho e da boca (blend shapes). sorriso: puxa os cantos para cima e para fora. rosnado: levanta o beiço e mostra a gengiva"""
    me=o.data;n=len(me.vertices);v=np.empty(n*3,np.float32);me.vertices.foreach_get('co',v);v=v.reshape(-1,3);g=np.empty(n,np.float32);me.attributes['gengiva'].data.foreach_get('value',g)
    q=(np.linalg.inv(H)@np.c_[v/PX+pj,np.ones(n)].T).T;x,y,z=q[:,0],q[:,1],q[:,2];a=np.abs(x);s=np.sign(x);nada=np.zeros(n);G=w=='kiki' # o focinho dela é um só e a boca fica mais baixa
    if G:z=z+7
    if j=='cabeca':
        w=passo(12,40,a)*(1-passo(-46,-12,z))*(1-passo(-12,12,y));sor=(s*3.5*w,2.5*w,11*w)
        w=(1. if G else passo(5,17,a))*(1-.45*passo(26,46,a))*(1-passo(-44,-14,z))*(1-passo(-44,-22,y))*(1-g);nz=(1-passo(8,20,a))*passo(-60,-70,y)*(1-passo(-6,6,z));ros=(s*1.5*w,2.*w,9.5*w+2.5*nz)
    else:
        w=passo(10,36,a)*(1-passo(-14,10,y))*passo(-96,-74,z);sor=(s*2.5*w,1.5*w,9*w)
        w=passo(12,34,a)*(1-passo(-30,0,y))*(1-g);ros=(s*2.*w,nada,-4*w)
    o.shape_key_add(name='Basis',from_mix=False)
    for nome,d in(('sorriso',sor),('rosnado',ros)):
        k=o.shape_key_add(name=nome,from_mix=False);k.data.foreach_set('co',(v+(np.stack(d,1)@H[:3,:3].T)*PX).astype(np.float32).ravel())
def exportar(w):
    T0=time.time();bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.device='CPU';TAM=2048;COR=w.startswith('coruja')
    LISTA,POS,HC=carregar(w);pos=lambda j:POS[j]
    KS=sorted({q[1] for q in LISTA if q[1]!='olho'});altas=[];baixos=[];olhos=[]
    for i,(j,mt,v,f,c) in enumerate(LISTA):
        if mt=='olho':olhos.append((j,f));continue
        me=malha(v,f,c);A=bpy.data.objects.new('a%d'%i,me);sc.collection.objects.link(A);n=np.empty(len(v)*3,np.float32);me.vertices.foreach_get('normal',n);altas.append((v,n.reshape(-1,3),np.c_[lin(c[:,:3]),c[:,3]].astype(np.float32)))
        md=A.modifiers.new('d','DECIMATE');md.ratio=min(1,leve(j,mt,v,f,COR)/len(f))
        bm=bpy.data.meshes.new_from_object(A.evaluated_get(bpy.context.evaluated_depsgraph_get()));A.modifiers.clear();bm.color_attributes.remove(bm.color_attributes[0]);bm.materials.clear()
        B=bpy.data.objects.new(f'{j}__{i}',bm);sc.collection.objects.link(B);B['j']=j;B['k']=KS.index(mt);B.scale=(PX,)*3;B.location=((len(baixos)%8)*2.,(len(baixos)//8)*2.,0);baixos.append(B);bpy.data.objects.remove(A);bpy.data.meshes.remove(me)
    lm=bpy.data.materials.new(w);lm.use_nodes=True;t=lm.node_tree;no=t.nodes.new('ShaderNodeTexImage');t.nodes.active=no
    for B in baixos:B.data.materials.append(lm)
    orig=[alisar(B.data) for B in baixos] if COR else []
    sel(baixos,baixos[0]);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(74 if COR else 62),island_margin=.0015,area_weight=.4);bpy.ops.object.mode_set(mode='OBJECT')
    for B in baixos: # o rosto enche a tela no susto: ganha mais espaço na textura; o avesso escuro das peças não precisa
        k=1.55 if B['j'] in('cabeca','boca') or B['j'].startswith('palp') or not COR and B['j'].startswith('sobr') else 1.;u=B.data.uv_layers[0].data;q=np.empty(len(u)*2,np.float32);u.foreach_get('uv',q);u.foreach_set('uv',q*k)
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.select_all(action='SELECT');bpy.ops.uv.pack_islands(rotate=True,scale=True,margin_method='FRACTION',margin=.0012,merge_overlap=False,shape_method='AABB');bpy.ops.object.mode_set(mode='OBJECT')
    for B,(co,nr) in zip(baixos,orig):B.data.vertices.foreach_set('co',co.ravel());B.data.update()
    # posição, direção e número da peça em cada ponto da textura
    def attr(me,n,v):a=me.color_attributes.new(n,'FLOAT_COLOR','POINT');a.data.foreach_set('color',np.c_[v,np.ones(len(v))].astype(np.float32).ravel())
    solta=lambda B:B['j'].startswith('palp') or not COR and B['j'].startswith('sobr') # peças que saem do lugar não podem deixar sombra gravada
    def copia(extra=False):
        cs=[]
        for i,B in enumerate(baixos):
            if not extra and solta(B):continue
            c=B.copy();c.data=B.data.copy();sc.collection.objects.link(c);cs.append(c)
            if extra:
                me=c.data;n=len(me.vertices);p=np.empty(n*3,np.float32);me.vertices.foreach_get('co',p);q=np.empty(n*3,np.float32);me.vertices.foreach_get('normal',q);attr(me,'xP',p.reshape(-1,3));attr(me,'xN',q.reshape(-1,3)*.5+.5);attr(me,'xI',np.full((n,3),i+1,np.float32))
                me.materials.clear();[me.materials.append(m) for m in vazios];me.polygons.foreach_set('material_index',np.full(len(me.polygons),B['k'],np.int32))
        sel(cs,cs[0]);bpy.ops.object.join();return cs[0]
    vazios=[bpy.data.materials.new('v_'+k) for k in KS];BX=copia(True);bk=sc.render.bake;bk.use_selected_to_active=False;bk.margin=8;sc.cycles.use_denoising=False
    for B in baixos:B.hide_render=True
    def gravar(I,ms,tipo,am):
        for q,m in enumerate(ms):
            t=m.node_tree;a=t.nodes.new('ShaderNodeTexImage');a.image=I;t.nodes.active=a;BX.data.materials[q]=m
        sc.cycles.samples=am;sel([BX],BX);bpy.ops.object.bake(type=tipo)
    G={}
    for k in 'PNI':G[k]=imagem(k,TAM,True);gravar(G[k],[emite('x'+k) for _ in KS],'EMIT',1)
    c,n=transferir(px(G['P'])[...,:3],px(G['N'])[...,:3],px(G['I'])[...,0],altas,TAM);um=np.ones((len(c),1),np.float32);D={}
    for k,v in(('base',c[:,:3]),('curv',np.repeat(c[:,3:],3,1)),('dir',n*.5+.5)):D[k]=imagem(k,TAM,True);D[k].pixels.foreach_set(np.c_[v,um].astype(np.float32).ravel())
    print(w,'transferido',round(time.time()-T0),flush=True);im={}
    for nome,tipo in(('cor','EMIT'),('orm','EMIT'),('nm','NORMAL')):
        im[nome]=imagem(w+'_'+nome,TAM,cor=nome=='cor');gravar(im[nome],[material(k,nome,D) for k in KS],tipo,3);print(w,nome,round(time.time()-T0),flush=True)
    bpy.data.objects.remove(BX)
    # oclusão com o boneco montado
    for B in baixos:B.location=pos(B['j'])*PX
    bpy.context.view_layer.update();BX=copia();BX.hide_render=False;ao=bpy.data.images.new(w+'_ao',1024,1024,alpha=False);ao.colorspace_settings.name='Non-Color';no.image=ao;sc.cycles.samples=48;no.image=ao;sc.world=bpy.data.worlds.new('w');sc.world.light_settings.distance=.22
    sel([BX],BX);bpy.ops.object.bake(type='AO');bpy.data.objects.remove(BX);print(w,'ao',round(time.time()-T0),flush=True)
    a=px(ao)[...,0];a=np.repeat(np.repeat(a,TAM//1024,0),TAM//1024,1);a[np.isin(np.rint(px(G['I'])[...,0]),[i+1 for i,B in enumerate(baixos) if solta(B)])]=.93;import cv2;a=cv2.GaussianBlur(a,(0,0),2.2)
    o=px(im['orm']);c=px(im['cor']);esc=np.clip((.09-c[...,:3].max(-1))/.05,0,1)*(o[...,2]<.4);o[...,0]=a*(1-.9*esc);o[...,1]=o[...,1]*(1-esc)+esc;o[...,2]=np.maximum(o[...,2],np.clip((.055-c[...,:3].max(-1))/.015,0,1));im['orm'].pixels.foreach_set(o.ravel());  # preto = fosco, sem reflexo
    q=a[...,None];c[...,:3]*=(.45+.55*q)*(1-(1-q)*np.array((.10,.22,.28),np.float32));im['cor'].pixels.foreach_set(c.ravel())
    for q in im.values():q.pack()
    # material final
    b=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED');t.nodes.remove(no);L=t.links.new
    tc=t.nodes.new('ShaderNodeTexImage');tc.image=im['cor'];L(tc.outputs[0],b.inputs['Base Color']);to=t.nodes.new('ShaderNodeTexImage');to.image=im['orm'];s=t.nodes.new('ShaderNodeSeparateColor');L(to.outputs[0],s.inputs[0]);L(s.outputs[1],b.inputs['Roughness']);L(s.outputs[2],b.inputs['Metallic'])
    tn=t.nodes.new('ShaderNodeTexImage');tn.image=im['nm'];nm=t.nodes.new('ShaderNodeNormalMap');L(tn.outputs[0],nm.inputs['Color']);L(nm.outputs[0],b.inputs['Normal'])
    # hierarquia de juntas
    raiz=bpy.data.objects.new(w,None);sc.collection.objects.link(raiz);E={};need=set(B['j'] for B in baixos)|{j for j,_ in olhos}
    for j in list(need):
        while PAI[j]:j=PAI[j];need.add(j)
    for j in PAI:
        if j in need:
            e=bpy.data.objects.new(j,None);sc.collection.objects.link(e);p=PAI[j];e.parent=E[p] if p else raiz;e.location=(pos(j)-(pos(p) if p else Vector()))*PX;E[j]=e
    tris=0;GR={}
    for B in baixos:B.data.attributes.new('gengiva','FLOAT','POINT').data.foreach_set('value',np.full(len(B.data.vertices),float(KS[B['k']] in('lingua','dente')),np.float32))
    for B in baixos:GR.setdefault(B['j'],[]).append(B)
    for j in E:
        G=GR.get(j,[])
        if not G:continue
        sel(G,G[0]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        if len(G)>1:bpy.ops.object.join()
        o=G[0];o.name='m_'+j;o.data.name='m_'+j;o.parent=E[j];o.location=(0,0,0);o.data.calc_loop_triangles();tris+=len(o.data.loop_triangles);o.data.polygons.foreach_set('use_smooth',np.ones(len(o.data.polygons),bool))
        if HC is not None and j in('cabeca','boca'):caretas(o,j,np.array(HC),np.array(pos(j)),w)
        o.data.attributes.remove(o.data.attributes['gengiva'])
    mo=bpy.data.materials.new('olho')
    for j,r in olhos:
        n,k=36,24;V=[];F=[]
        for a_ in range(k+1):
            for q in range(n):A=math.pi*a_/k;Q=2*math.pi*q/n;V.append((r*PX*math.sin(A)*math.cos(Q),-r*PX*math.cos(A),r*PX*math.sin(A)*math.sin(Q)))
        for a_ in range(k):
            for q in range(n):F.append(((a_+1)*n+q,(a_+1)*n+(q+1)%n,a_*n+(q+1)%n,a_*n+q))
        me=bpy.data.meshes.new('m_'+j);me.from_pydata(V,[],F);me.polygons.foreach_set('use_smooth',np.ones(len(F),bool));me.materials.append(mo);o=bpy.data.objects.new('m_'+j,me);sc.collection.objects.link(o);o.parent=E[j]
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,w+'.glb'),export_format='GLB',export_yup=True,export_tangents=True,export_image_format='WEBP',export_image_quality=90)
    print('OK',w,tris,'tris',round(time.time()-T0),'s',flush=True)
if __name__=='__main__':
    for w in(sys.argv[1].split(',') if len(sys.argv)>1 else TODOS):exportar(w)
