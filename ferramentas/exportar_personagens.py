"""Malha leve + texturas (cor, relevo, ORM) a partir da malha detalhada. Saída: jogo/personagens/modelos/<nome>.glb
uso: python exportar_personagens.py [nome,nome]   (coruja_a, coruja_b e coruja_c vêm de modelar_coruja.py)
     SAIDA=../arte/modelos python exportar_personagens.py coruja_b   (para guardar fora do jogo)"""
import bpy,sys,os,math,pickle,time,numpy as np
from mathutils import Matrix,Euler,Vector
AQUI=os.path.dirname(os.path.abspath(__file__));OUT=os.environ.get('SAIDA') or os.path.join(AQUI,'..','jogo','personagens','modelos');os.makedirs(OUT,exist_ok=True)
ARQ=lambda n:os.path.join(AQUI,'saida',n+'.pkl');PX=.00252
PARTS,INFO=pickle.load(open(ARQ('partes'),'rb')) if os.path.exists(ARQ('partes')) else([],{})
PAI=dict(quadril=None,tronco='quadril',pescoco='tronco',cabeca='pescoco',boca='cabeca')
for n in 'ED':PAI.update({'olho'+n:'cabeca','palp'+n:'cabeca','orelha'+n:'cabeca','orelha'+n+'2':'orelha'+n,'ombro'+n:'tronco','braco'+n:'tronco','antebraco'+n:'braco'+n,'mao'+n:'antebraco'+n,'coxa'+n:'quadril','canela'+n:'coxa'+n,'pe'+n:'canela'+n})
RM=dict(plastico=(.47,0),fosco=(.75,0),brilho=(.2,0),metal=(.36,.9),preto=(.85,0),dente=(.28,0),lingua=(.3,0),pano=(.66,0))
SUJ=dict(plastico=.62,fosco=.2,brilho=.25,metal=.6,preto=0,dente=.5,lingua=.3,pano=.4)
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
PAI.update({f'olho{i}':'cabeca' for i in range(1,9)})
def piv(w):
    I=INFO[w];W=I['w'];ez=I['eye'];d=dict(quadril=(0,0,300),tronco=(0,0,340),pescoco=(0,2,535),cabeca=(0,6,ez-62));h={'boca':(0,18,-50)}
    for n,s in(('E',-1),('D',1)):
        h['olho'+n]=(s*25,-29.5,0);h['palp'+n]=(s*25,-29.5,0);h['orelha'+n]=(s*45,10,48);h['orelha'+n+'2']=(-60,10,113) if s<0 else (32,10,118)
        dob=w=='ed' and n=='D';sx=s*82*W+(s*4 if w=='ed' else 0)
        d['ombro'+n]=(sx-s*20,0,510);d['braco'+n]=(sx,0,510);d['antebraco'+n]=(sx+(30 if dob else s*20),0,398 if dob else 404);d['mao'+n]=(sx+(58 if dob else s*33),-4,304)
        x=s*51*W;d['coxa'+n]=(x,0,290);d['canela'+n]=(x,0,154);d['pe'+n]=(x,0,46)
    return d,h,Matrix.Translation((0,0,ez))@Euler((0,math.radians(I['roll']),0)).to_matrix().to_4x4()@Matrix.Diagonal((I['hx'],1,1,1))
def sel(obs,at):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:o.select_set(True)
    bpy.context.view_layer.objects.active=at
def emit(k,modo):
    m=bpy.data.materials.new(modo.ljust(3,'_')+k);m.use_nodes=True;t=m.node_tree;t.nodes.clear();o=t.nodes.new('ShaderNodeOutputMaterial');e=t.nodes.new('ShaderNodeEmission');L=t.links.new;L(e.outputs[0],o.inputs[0]);N=t.nodes.new
    g=N('ShaderNodeTexCoord');n1=N('ShaderNodeTexNoise');n1.inputs['Scale'].default_value=.022;n1.inputs['Detail'].default_value=9;n1.inputs['Roughness'].default_value=.68;L(g.outputs['Object'],n1.inputs['Vector'])
    if modo=='cor':
        d=SUJ[k];a=N('ShaderNodeAttribute');a.attribute_name='Col';n2=N('ShaderNodeTexNoise');n2.inputs['Scale'].default_value=.21;n2.inputs['Detail'].default_value=4;L(g.outputs['Object'],n2.inputs['Vector'])
        r1=N('ShaderNodeMapRange');r2=N('ShaderNodeMapRange')
        for r,v in((r1,(.36,.6,1-d*.62,1)),(r2,(.27,.35,1-d*.9,1))):
            for i,q in enumerate(v):r.inputs[i+1].default_value=q
        L(n1.outputs[0],r1.inputs[0]);L(n2.outputs[0],r2.inputs[0]);p=N('ShaderNodeMath');p.operation='MULTIPLY';L(r1.outputs[0],p.inputs[0]);L(r2.outputs[0],p.inputs[1])
        s=N('ShaderNodeVectorMath');s.operation='SCALE';L(a.outputs['Color'],s.inputs[0]);L(p.outputs[0],s.inputs['Scale']);L(s.outputs[0],e.inputs[0])
    else:
        ro,me=RM[k];r=N('ShaderNodeMapRange');c=N('ShaderNodeCombineColor')
        for i,q in enumerate((.3,.7,min(1,ro+.2),max(.05,ro-.12))):r.inputs[i+1].default_value=q
        L(n1.outputs[0],r.inputs[0]);c.inputs[0].default_value=1;L(r.outputs[0],c.inputs[1]);c.inputs[2].default_value=me;L(c.outputs[0],e.inputs[0])
    return m
def alto_normal(k):
    m=bpy.data.materials.new('nm_'+k);m.use_nodes=True;t=m.node_tree;b=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED');f=dict(plastico=.35,fosco=.1,brilho=.05,metal=.3,dente=.1,lingua=.3,pano=.35).get(k,0)
    if f:
        g=t.nodes.new('ShaderNodeTexCoord');n=t.nodes.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=.12;n.inputs['Detail'].default_value=8;bp=t.nodes.new('ShaderNodeBump');bp.inputs['Strength'].default_value=f;bp.inputs['Distance'].default_value=.004
        t.links.new(g.outputs['Object'],n.inputs['Vector']);t.links.new(n.outputs[0],bp.inputs['Height']);t.links.new(bp.outputs[0],b.inputs['Normal'])
    return m
def alisar(me,n=40):
    """tira o relevo sem encolher (Taubin); serve só para o recorte da textura sair em pedaços grandes"""
    nv=len(me.vertices);co=np.empty(nv*3,np.float32);me.vertices.foreach_get('co',co);co=co.reshape(-1,3);e=np.empty(len(me.edges)*2,np.int32);me.edges.foreach_get('vertices',e);e=e.reshape(-1,2)
    g=np.maximum(np.bincount(e.ravel(),minlength=nv),1)[:,None];x=co.astype(np.float64)
    for i in range(n*2):
        m=np.zeros_like(x);np.add.at(m,e[:,0],x[e[:,1]]);np.add.at(m,e[:,1],x[e[:,0]]);x+=(.55 if i%2==0 else -.57)*(m/g-x)
    me.vertices.foreach_set('co',x.astype(np.float32).ravel());me.update();nr=np.empty(nv*3,np.float32);me.vertices.foreach_get('normal',nr);return co,nr.reshape(-1,3)
for w in(sys.argv[1].split(',') if len(sys.argv)>1 else list(INFO)):
    T0=time.time();bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.device='CPU';TAM=2048;COR=w.startswith('coruja')
    if COR:  # a coruja já vem com as peças em volta de cada junta
        FT=pickle.load(open(ARQ(w),'rb'));LISTA=[(w,*p) for p in FT['partes']];pos=lambda j:Vector(FT['juntas'][j])
    else:
        d,h,H=piv(w);LISTA=PARTS;pos=lambda j:(H@Vector(h[j])) if j in h else Vector(d[j])
    mats={m:{k:(alto_normal(k) if m=='nm' else emit(k,m)) for k in RM} for m in('cor','orm','nm')}
    altos=[];baixos=[];olhos=[]
    for i,(ww,j,mt,v,f,c) in enumerate(LISTA):
        if ww!=w:continue
        if mt=='olho':olhos.append((j,f));continue
        if not COR and(j in h or j=='cabeca'):v=(np.array(H)@np.c_[v,np.ones(len(v))].T).T[:,:3].astype(np.float32)
        if not COR:v=v-np.array(pos(j),np.float32)
        me=bpy.data.meshes.new('a');me.vertices.add(len(v));me.vertices.foreach_set('co',v.ravel());me.loops.add(len(f)*3);me.loops.foreach_set('vertex_index',f[:,::-1].ravel());me.polygons.add(len(f));me.polygons.foreach_set('loop_start',np.arange(0,len(f)*3,3));me.polygons.foreach_set('use_smooth',np.ones(len(f),bool));me.update(calc_edges=True)
        a=me.color_attributes.new('Col','FLOAT_COLOR','POINT');a.data.foreach_set('color',np.c_[lin(c),np.ones(len(c))].astype(np.float32).ravel())
        A=bpy.data.objects.new('a%d'%i,me);sc.collection.objects.link(A);A['k']=mt
        md=A.modifiers.new('d','DECIMATE');alvo=max(220,min(3200,len(f)*.03));alvo=9000 if j=='cabeca' and mt=='plastico' and len(f)>120000 else alvo;alvo=max(alvo,7500) if j in('quadril','tronco') and mt=='plastico' else alvo;alvo=dict(cabeca=13000,tronco=13000,braco=3200,antebraco=2600,coxa=3200).get(j.rstrip('ED'),alvo) if COR and mt=='pano' and len(f)>60000 else max(260,min(1900,len(f)*.012)) if COR else alvo;md.ratio=min(1,alvo/len(f))
        bm=bpy.data.meshes.new_from_object(A.evaluated_get(bpy.context.evaluated_depsgraph_get()));A.modifiers.clear();bm.color_attributes.remove(bm.color_attributes[0]);bm.materials.clear()
        B=bpy.data.objects.new(f'{j}__{i}',bm);sc.collection.objects.link(B);B['j']=j
        for o in(A,B):o.scale=(PX,)*3
        A.location=B.location=((len(altos)%8)*2.,(len(altos)//8)*2.,0);altos.append(A);baixos.append(B)
    lm=bpy.data.materials.new(w);lm.use_nodes=True;t=lm.node_tree;no=t.nodes.new('ShaderNodeTexImage');t.nodes.active=no
    for B in baixos:B.data.materials.append(lm)
    orig=[alisar(B.data) for B in baixos] if COR else []
    sel(baixos,baixos[0]);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(74 if COR else 62),island_margin=.0015,area_weight=.4);bpy.ops.object.mode_set(mode='OBJECT')
    for B,(co,nr) in zip(baixos,orig):B.data.vertices.foreach_set('co',co.ravel());B.data.update()
    im={};bk=sc.render.bake;bk.use_selected_to_active=True;bk.cage_extrusion=.022;bk.max_ray_distance=.055;bk.margin=8;sc.cycles.samples=6;sc.cycles.use_denoising=False
    for A in altos:A.data.materials.append(mats['cor'][A['k']])
    sel(altos,altos[0]);bpy.ops.object.join();ALTO=altos[0];slots=[m.name[3:].split('.')[0] for m in ALTO.data.materials]
    def copia():
        cs=[]
        for B in baixos:
            c=B.copy();c.data=B.data.copy();sc.collection.objects.link(c);cs.append(c)
        sel(cs,cs[0]);bpy.ops.object.join();return cs[0]
    BX=copia()
    if COR:  # os raios saem da superfície alisada; pela normal das escamas eles entram de lado e pegam o avesso
        for B,(co,nr) in zip(baixos,orig):B.data.vertices.foreach_set('co',(co+nr*(.017/PX)).ravel())
        GA=copia();GA.hide_render=True;bk.use_cage=True;bk.cage_object=GA;bk.max_ray_distance=.045
        for B,(co,nr) in zip(baixos,orig):B.data.vertices.foreach_set('co',co.ravel());B.data.update()
    for B in baixos:B.hide_render=True
    for nome,tipo in(('cor','EMIT'),('orm','EMIT'),('nm','NORMAL')):
        I=bpy.data.images.new(w+'_'+nome,TAM,TAM,alpha=False,float_buffer=False);I.colorspace_settings.name='sRGB' if nome=='cor' else 'Non-Color';no.image=I;im[nome]=I
        for q,k in enumerate(slots):ALTO.data.materials[q]=mats[nome][k]
        sel([ALTO,BX],BX);bpy.ops.object.bake(type=tipo);print(w,nome,round(time.time()-T0),flush=True)
    bpy.data.objects.remove(ALTO);bpy.data.objects.remove(BX)
    if COR:bk.use_cage=False;bpy.data.objects.remove(GA)
    # oclusão com o boneco montado
    for B in baixos:B.location=pos(B['j'])*PX
    bpy.context.view_layer.update();BX=copia();BX.hide_render=False;ao=bpy.data.images.new(w+'_ao',1024,1024,alpha=False);ao.colorspace_settings.name='Non-Color';no.image=ao;bk.use_selected_to_active=False;sc.cycles.samples=32;sc.world=bpy.data.worlds.new('w');sc.world.light_settings.distance=.22
    sel([BX],BX);bpy.ops.object.bake(type='AO');bpy.data.objects.remove(BX);print(w,'ao',round(time.time()-T0),flush=True)
    def px(I):
        a=np.empty(I.size[0]*I.size[1]*4,np.float32);I.pixels.foreach_get(a);return a.reshape(I.size[1],I.size[0],4)
    a=px(ao)[...,0];a=np.repeat(np.repeat(a,TAM//1024,0),TAM//1024,1);import cv2;a=cv2.GaussianBlur(a,(0,0),2.2)
    o=px(im['orm']);c=px(im['cor']);esc=np.clip((.09-c[...,:3].max(-1))/.05,0,1)*(o[...,2]<.4);o[...,0]=a*(1-.9*esc);o[...,1]=o[...,1]*(1-esc)+esc;o[...,2]=np.maximum(o[...,2],np.clip((.055-c[...,:3].max(-1))/.015,0,1));im['orm'].pixels.foreach_set(o.ravel());  # preto = fosco, sem reflexo
    c[...,:3]*=(.45+.55*a)[...,None];im['cor'].pixels.foreach_set(c.ravel())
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
    for B in baixos:GR.setdefault(B['j'],[]).append(B)
    for j in E:
        G=GR.get(j,[])
        if not G:continue
        sel(G,G[0]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        if len(G)>1:bpy.ops.object.join()
        o=G[0];o.name='m_'+j;o.data.name='m_'+j;o.parent=E[j];o.location=(0,0,0);o.data.calc_loop_triangles();tris+=len(o.data.loop_triangles);o.data.polygons.foreach_set('use_smooth',np.ones(len(o.data.polygons),bool))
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
